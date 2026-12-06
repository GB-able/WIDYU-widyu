package com.widucorp.widu.data.util

import com.widucorp.widu.data.model.AxisSeries
import com.widucorp.widu.data.model.ImuSample

/**
 * 샘플을 [batchNs] 길이로 묶는다. Android 의존성 없음.
 *
 * SM-R860 센서 허브는 화면이 꺼진 동안 전달마다 지난 샘플(중복 또는 처음 보는 이른 시각)을 끼워 보낸다(#173).
 * 서버는 묶음 안 간격이 0 이하면 묶음을 통째로 거절하므로 다음 규칙으로 거른다(서버 규격, #175).
 * - 앞서 닫은 묶음의 마지막 시각보다 같거나 이른 샘플은 버린다(stale). 묶음 사이 겹침·역행을 막는다.
 * - 열린 묶음에 이미 있는 시각의 샘플은 버린다(dup). 먼저 온 값을 남긴다.
 * - 열린 묶음 범위 안에 늦게 온 샘플은 받아 두고, 닫을 때 시각순으로 정렬한다(reordered).
 *   다만 열린 묶음 최소 시각보다 [MAX_GAP_NS] 넘게 이르면 묶음 안 간격이 한도를 넘으므로 stale 로 버린다.
 * - 묶음은 길이([batchNs])와 큰 간격([MAX_GAP_NS])으로만 닫는다. 닫는 샘플이 다음 묶음의 첫 샘플이 된다.
 *   닫는 판정은 열린 묶음의 최대 시각보다 늦은 샘플에만 한다. 그래야 다음 묶음이 닫은 묶음보다 늘 뒤에 온다.
 *   그래서 늦게 온 샘플이 최소 시각을 당기면 묶음이 [batchNs] 를 조금 넘을 수 있다.
 * 센서 시각은 부팅 기준이라 같은 부팅(같은 프로세스) 안에서 리셋되지 않으므로 리셋으로 보는 경우는 두지 않는다.
 */
class ImuBatcher(
    private val batchNs: Long,
    private val fsHzRequested: Int,
) {
    /** 열린 묶음. 도착 순서대로 둔다. */
    private val samples = ArrayList<Pair<Long, IntArray>>()
    private val timestamps = HashSet<Long>()
    private var minTs = Long.MAX_VALUE
    private var maxTs = Long.MIN_VALUE

    private var dupDropped = 0
    private var reordered = 0
    private var staleDropped = 0

    /** 마지막으로 닫은 묶음의 최대 시각. 종료 시 FIFO 에서 비운 샘플도 같은 기준으로 거른다. */
    private var lastClosedTs: Long? = null

    fun add(sample: ImuSample): AxisSeries? {
        val ts = sample.timestampNs
        lastClosedTs?.let {
            if (ts <= it) {
                staleDropped++
                return null
            }
        }
        if (ts in timestamps) {
            dupDropped++
            return null
        }
        // 열린 묶음 앞쪽에 늦게 온 샘플이 최소 시각과 너무 벌어지면 묶음 안 간격이 한도를 넘는다. 지난 샘플로 본다.
        // 묶음 안쪽에 끼는 샘플은 간격을 줄이기만 하므로 이 경우만 막으면 된다.
        if (samples.isNotEmpty() && ts < minTs && minTs - ts > MAX_GAP_NS) {
            staleDropped++
            return null
        }
        val closed =
            if (samples.isNotEmpty() && ts > maxTs && (ts - maxTs > MAX_GAP_NS || ts - minTs >= batchNs)) close() else null
        if (samples.isNotEmpty() && ts < samples.last().first) reordered++
        samples += ts to sample.toInts()
        timestamps += ts
        minTs = minOf(minTs, ts)
        maxTs = maxOf(maxTs, ts)
        return closed
    }

    /** 서비스 종료 시 남은 샘플을 강제로 내보낸다. */
    fun flush(): AxisSeries? = close()

    private fun close(): AxisSeries? {
        if (samples.isEmpty()) return null
        val sorted = samples.sortedBy { it.first }
        val series =
            AxisSeries(
                fsHzRequested = fsHzRequested,
                t0ElapsedNs = sorted.first().first,
                dtNs = LongArray(sorted.size - 1) { sorted[it + 1].first - sorted[it].first },
                values = sorted.map { it.second },
                dupDropped = dupDropped,
                reordered = reordered,
                staleDropped = staleDropped,
            )
        lastClosedTs = maxTs
        samples.clear()
        timestamps.clear()
        minTs = Long.MAX_VALUE
        maxTs = Long.MIN_VALUE
        dupDropped = 0
        reordered = 0
        staleDropped = 0
        return series
    }

    companion object {
        /** SensorEvent 배칭이 허용하는 최대 간격(uint32 ns). 이보다 벌어지면 시간축이 끊긴 것으로 본다. */
        const val MAX_GAP_NS = 4_294_967_295L
    }
}

/** 가속도 m/s² → mg 정수. */
private fun ImuSample.toInts(): IntArray = intArrayOf(toMilliG(x), toMilliG(y), toMilliG(z))

private const val STANDARD_GRAVITY = 9.80665f

private fun toMilliG(value: Float): Int = Math.round(value / STANDARD_GRAVITY * 1000f)
