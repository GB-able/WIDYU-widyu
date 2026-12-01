package com.widucorp.widu.data.util

import com.widucorp.widu.data.model.AxisSeries
import com.widucorp.widu.data.model.ImuSample

/**
 * 샘플을 [batchNs] 길이로 묶는다. Android 의존성 없음.
 *
 * - 첫 샘플 시각이 t0. `ts - t0 >= batchNs` 인 샘플이 오면 현재 배치를 닫고 그 샘플이 다음 배치의 첫 샘플이 된다.
 * - 인접 간격이 [MAX_GAP_NS] 를 넘으면 그 자리에서 배치를 닫는다.
 * - 이미 받은 시각보다 같거나 이른 샘플은 버린다. SM-R860 센서 허브는 화면이 꺼진 동안 전달마다 지난 샘플을
 *   하나씩 다시 끼워 보낸다(#173). 받아 들이면 묶음 사이 t0 역행·이벤트 중복이 생긴다(계약검사기 A10·C4).
 *   센서 시각은 부팅 기준이라 같은 부팅(같은 프로세스) 안에서 리셋되지 않으므로 리셋으로 보는 경우는 두지 않는다.
 */
class ImuBatcher(
    private val batchNs: Long,
    private val fsHzRequested: Int,
) {
    private val timestamps = ArrayList<Long>()
    private val values = ArrayList<IntArray>()

    /** 배치를 닫아도 유지한다. 종료 시 FIFO 에서 비운 샘플도 같은 기준으로 거른다. */
    private var lastTs: Long? = null

    fun add(sample: ImuSample): AxisSeries? {
        lastTs?.let { if (sample.timestampNs <= it) return null }
        val closed =
            when {
                timestamps.isEmpty() -> null
                sample.timestampNs - timestamps.last() > MAX_GAP_NS -> close()
                sample.timestampNs - timestamps.first() >= batchNs -> close()
                else -> null
            }
        lastTs = sample.timestampNs
        timestamps += sample.timestampNs
        values += sample.toInts()
        return closed
    }

    /** 서비스 종료 시 남은 샘플을 강제로 내보낸다. */
    fun flush(): AxisSeries? = close()

    private fun close(): AxisSeries? {
        if (timestamps.isEmpty()) return null
        val series =
            AxisSeries(
                fsHzRequested = fsHzRequested,
                t0ElapsedNs = timestamps.first(),
                dtNs = LongArray(timestamps.size - 1) { timestamps[it + 1] - timestamps[it] },
                values = ArrayList(values),
            )
        timestamps.clear()
        values.clear()
        return series
    }

    companion object {
        /** SensorEvent 배칭이 허용하는 최대 간격(uint32 ns). 이보다 벌어지면 시간축이 끊긴 것으로 본다. */
        const val MAX_GAP_NS = 4_294_967_295L    }
}

/** 가속도 m/s² → mg 정수. */
private fun ImuSample.toInts(): IntArray = intArrayOf(toMilliG(x), toMilliG(y), toMilliG(z))

private const val STANDARD_GRAVITY = 9.80665f

private fun toMilliG(value: Float): Int = Math.round(value / STANDARD_GRAVITY * 1000f)
