package com.widucorp.widu.data.util

import com.widucorp.widu.data.model.BaroSample
import com.widucorp.widu.data.model.BaroSeries

/**
 * 기압 표본을 모았다가 가속도 묶음이 닫힐 때 [take] 로 꺼낸다. Android 의존성 없음.
 *
 * 기압은 가속도 묶음에 실려 가므로, 기압 쪽 결함으로 서버가 묶음을 거절하면 가속도까지 잃는다. 그래서 다음을 거른다.
 * - 이미 내보낸 마지막 시각 이하·열린 버퍼에 있는 시각은 버린다. 정렬해서 내보내므로 `dt_ns` 는 늘 0보다 크다.
 * - NaN·무한대는 JSON 에 실을 수 없어 버린다.
 * - 간격이 [ImuBatcher.MAX_GAP_NS] 를 넘으면 앞쪽만 내보내고 나머지는 다음 묶음으로 남긴다.
 */
class BaroBuffer(
    private val fsHzRequested: Int,
) {
    private val samples = sortedMapOf<Long, Float>()
    private var lastTakenTs = Long.MIN_VALUE

    fun add(sample: BaroSample) {
        if (sample.timestampNs <= lastTakenTs || !sample.hpa.isFinite()) return
        samples.putIfAbsent(sample.timestampNs, sample.hpa)
    }

    fun take(): BaroSeries? {
        if (samples.isEmpty()) return null
        val timestamps = ArrayList<Long>()
        for (ts in samples.keys) {
            if (timestamps.isNotEmpty() && ts - timestamps.last() > ImuBatcher.MAX_GAP_NS) break
            timestamps += ts
        }
        val hpa = FloatArray(timestamps.size) { samples.getValue(timestamps[it]) }
        timestamps.forEach { samples.remove(it) }
        lastTakenTs = timestamps.last()
        return BaroSeries(
            fsHzRequested = fsHzRequested,
            t0ElapsedNs = timestamps.first(),
            dtNs = LongArray(timestamps.size - 1) { timestamps[it + 1] - timestamps[it] },
            hpa = hpa,
        )
    }
}
