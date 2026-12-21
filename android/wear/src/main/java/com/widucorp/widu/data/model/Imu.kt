package com.widucorp.widu.data.model

/**
 * 앞쪽 2개 필드와 기압 설정만 서버 `GET /api/v1/sensor/config` 값(폰이 `/imu/config` 로 전달)을 따른다.
 * 측정 주기·배치 길이는 배터리 시험으로 정한 값이라 서버 값을 받지 않는다.
 */
data class ImuConfig(
    /** 자이로는 수집하지 않는다. 서버 스펙 필드라 배치에 에코만 한다. */
    val gyroMode: String = "continuous",
    val collectionMode: String = "product",
    val accHz: Int = 50,
    /** 센서 FIFO 지연(maxReportLatency)도 이 값이다. */
    val batchSec: Int = 5,
    val anchorIntervalMin: Int = 10,
    /** 폰도 이 항목을 서버 결과 전까지 지우지 않으므로 폰 오프라인 보관 한도(계약 §1, 30분 이상)와 같다. */
    val queueMinutes: Int = 30,
    /** 이 배수의 seq 마다 큐 길이를 정리한다. */
    val trimEverySeq: Int = 30,
    val clockJumpToleranceMs: Double = 50.0,
    /** 기압은 서버 설정(`baroEnabled`·`baroFsHz`)을 따른다. 묶음 주기는 가속도와 같은 [batchSec] 이다. */
    val baroEnabled: Boolean = true,
    val baroHz: Int = 10,
) {
    val isResearch: Boolean get() = collectionMode == RESEARCH_MODE

    companion object {
        const val RESEARCH_MODE = "research"
    }
}

/** 센서 표본. 시각은 SensorEvent.timestamp(부팅 기준 ns). */
sealed interface SensorSample {
    val timestampNs: Long
}

/** 가속도 샘플(m/s²). */
data class ImuSample(
    override val timestampNs: Long,
    val x: Float,
    val y: Float,
    val z: Float,
) : SensorSample

/** 기압 샘플(hPa). */
data class BaroSample(
    override val timestampNs: Long,
    val hpa: Float,
) : SensorSample

/** 단조 시각(부팅 기준)을 벽시계로 환산하기 위한 기준점. */
data class ClockInfo(
    val bootId: String,
    val clockMappingId: String,
    val anchorElapsedNs: Long,
    val anchorEpochMs: Long,
    val uncertaintyMs: Double,
)

data class ClockAnchor(
    val elapsedNs: Long,
    val epochMs: Long,
    val uncertaintyMs: Double,
)

/** 시각은 [t0ElapsedNs] 과 간격 [dtNs](n-1개)로만 표현한다 — 등간격을 가정해 되계산하지 않는다. */
data class AxisSeries(
    val fsHzRequested: Int,
    val t0ElapsedNs: Long,
    val dtNs: LongArray,
    val values: List<IntArray>,
    /** 이 묶음을 만드는 동안 열린 묶음에 이미 있는 시각이라 버린 표본 수. */
    val dupDropped: Int = 0,
    /** 실린 표본 중 도착 순서에서 바로 앞 표본보다 시각이 일러 정렬로 자리를 옮긴 수. 버린 수가 아니다. */
    val reordered: Int = 0,
    /** 이 묶음을 만드는 동안 앞서 닫은 묶음의 마지막 시각보다 같거나 일러 버린 표본 수. */
    val staleDropped: Int = 0,
) {
    val n: Int get() = values.size

    init {
        require(values.isNotEmpty()) { "AxisSeries must not be empty" }
        require(dtNs.size == values.size - 1) { "dt_ns must have n-1 entries" }
    }

    override fun equals(other: Any?): Boolean = this === other

    override fun hashCode(): Int = System.identityHashCode(this)
}

/** 기압 묶음. 시각 표현은 [AxisSeries] 와 같다. 가속도와 표본 수·시작 시각이 달라도 된다. */
class BaroSeries(
    val fsHzRequested: Int,
    val t0ElapsedNs: Long,
    val dtNs: LongArray,
    val hpa: FloatArray,
) {
    val n: Int get() = hpa.size

    init {
        require(hpa.isNotEmpty()) { "BaroSeries must not be empty" }
        require(dtNs.size == hpa.size - 1) { "dt_ns must have n-1 entries" }
    }
}
