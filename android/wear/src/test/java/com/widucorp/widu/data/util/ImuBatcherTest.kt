package com.widucorp.widu.data.util

import com.widucorp.widu.data.model.ImuSample
import io.kotest.matchers.nulls.shouldNotBeNull
import io.kotest.matchers.shouldBe
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test

class ImuBatcherTest {
    private val batchNs = 1_000_000_000L

    private fun acc(
        ts: Long,
        x: Float = 0f,
        y: Float = 0f,
        z: Float = 0f,
    ) = ImuSample(ts, x, y, z)

    @Test
    @DisplayName("1초 경계를 넘는 샘플은 다음 배치의 첫 샘플이 되고 샘플을 버리지 않는다")
    fun boundarySampleStartsTheNextBatch() {
        // given
        val batcher = ImuBatcher(batchNs, 50)
        val timestamps = (0 until 75).map { it * 20_000_000L }

        // when
        val closed = timestamps.mapNotNull { batcher.add(acc(it)) }
        val remaining = batcher.flush()

        // then
        closed.size shouldBe 1
        closed[0].n shouldBe 50
        closed[0].t0ElapsedNs shouldBe 0L
        remaining.shouldNotBeNull()
        remaining.t0ElapsedNs shouldBe 1_000_000_000L
        closed[0].n + remaining.n shouldBe timestamps.size
    }

    @Test
    @DisplayName("dt_ns 는 길이 n-1 이고 실제 간격을 그대로 담는다")
    fun dtNsCarriesTheActualIntervals() {
        // given
        val batcher = ImuBatcher(batchNs, 50)
        val timestamps = listOf(0L, 19_998_417L, 40_001_422L, 60_003_421L)

        // when
        timestamps.forEach { batcher.add(acc(it)) }
        val series = batcher.flush()

        // then
        series.shouldNotBeNull()
        series.n shouldBe 4
        series.dtNs.size shouldBe series.n - 1
        series.dtNs.toList() shouldBe listOf(19_998_417L, 20_003_005L, 20_001_999L)
    }

    @Test
    @DisplayName("4.29초를 넘는 간격이 나오면 그 자리에서 배치를 나눈다")
    fun hugeGapSplitsTheBatch() {
        // given — 배치 길이가 아니라 간격 규칙으로 나뉘는지 보려고 배치 길이를 크게 잡는다
        val batcher = ImuBatcher(batchNs = Long.MAX_VALUE, fsHzRequested = 50)

        // when
        batcher.add(acc(0L))
        val closed = batcher.add(acc(4_294_967_296L))
        val remaining = batcher.flush()

        // then
        closed.shouldNotBeNull()
        closed.n shouldBe 1
        remaining.shouldNotBeNull()
        remaining.t0ElapsedNs shouldBe 4_294_967_296L
    }

    @Test
    @DisplayName("열린 묶음 안의 같은 시각은 버리고, 늦게 온 이른 시각은 정렬해 넣으며 묶음을 나누지 않는다")
    fun duplicateIsDroppedAndLateSampleIsSortedIn() {
        // given — 센서 허브가 지난 샘플(중복·처음 보는 이른 시각)을 하나씩 끼워 보낸다
        val batcher = ImuBatcher(batchNs, 50)
        val timestamps = listOf(20_000_000L, 40_000_000L, 20_000_000L, 60_000_000L, 0L, 80_000_000L)

        // when
        val closed = timestamps.mapNotNull { batcher.add(acc(it)) }
        val series = batcher.flush()

        // then
        closed shouldBe emptyList()
        series.shouldNotBeNull()
        series.t0ElapsedNs shouldBe 0L
        series.dtNs.toList() shouldBe List(4) { 20_000_000L }
        series.dupDropped shouldBe 1
        series.reordered shouldBe 1
        series.staleDropped shouldBe 0
    }

    @Test
    @DisplayName("같은 시각이 다시 오면 먼저 온 값을 남긴다")
    fun duplicateKeepsTheFirstValue() {
        // given
        val batcher = ImuBatcher(batchNs, 50)

        // when
        batcher.add(acc(0L, x = 9.80665f))
        batcher.add(acc(0L, x = -9.80665f))
        val series = batcher.flush()

        // then
        series.shouldNotBeNull()
        series.values.single()[0] shouldBe 1000
    }

    @Test
    @DisplayName("닫은 묶음의 마지막 시각보다 같거나 이른 샘플은 버리고 다음 묶음에 센다")
    fun staleSamplesAreCountedInTheNextBatch() {
        // given — 첫 묶음 [0, 980ms]
        val batcher = ImuBatcher(batchNs, 50)
        (0 until 50).forEach { batcher.add(acc(it * 20_000_000L)) }
        val first = batcher.add(acc(1_000_000_000L))

        // when — 앞 묶음과 겹치는 샘플 둘(같은 시각 하나, 이른 시각 하나)
        batcher.add(acc(980_000_000L))
        batcher.add(acc(500_000_000L))
        batcher.add(acc(1_020_000_000L))
        val second = batcher.flush()

        // then
        first.shouldNotBeNull()
        first.n shouldBe 50
        first.staleDropped shouldBe 0
        second.shouldNotBeNull()
        second.t0ElapsedNs shouldBe 1_000_000_000L
        second.n shouldBe 2
        second.staleDropped shouldBe 2
        second.dupDropped shouldBe 0
    }

    @Test
    @DisplayName("늦게 온 샘플이 묶음 길이를 넘겨도 열린 묶음의 최대 시각보다 이르면 닫지 않는다")
    fun lateSampleNeverStartsTheNextBatch() {
        // given — 늦게 온 0ms 가 최소 시각을 당겨 [0, 1010ms] 가 열려 있다
        val batcher = ImuBatcher(batchNs, 50)
        batcher.add(acc(20_000_000L))
        batcher.add(acc(1_010_000_000L))
        batcher.add(acc(0L))

        // when — 최소 시각과의 차이는 묶음 길이를 넘지만 최대 시각보다 이른 샘플
        val closedByLate = batcher.add(acc(1_005_000_000L))
        val closedByNext = batcher.add(acc(1_020_000_000L))
        val next = batcher.flush()

        // then — 다음 묶음은 닫은 묶음의 최대 시각보다 뒤에서 시작한다
        closedByLate shouldBe null
        closedByNext.shouldNotBeNull()
        closedByNext.n shouldBe 4
        closedByNext.dtNs.all { it > 0 } shouldBe true
        next.shouldNotBeNull()
        next.t0ElapsedNs shouldBe 1_020_000_000L
    }

    @Test
    @DisplayName("열린 묶음 앞쪽에 늦게 온 샘플이 간격 한도를 넘기면 지난 샘플로 버린다")
    fun lateSampleBeyondMaxGapIsDropped() {
        // given — 5초 묶음에서 [0, 0.98s] 를 닫고 [10s] 가 열려 있다
        val batcher = ImuBatcher(batchNs = 5_000_000_000L, fsHzRequested = 50)
        batcher.add(acc(0L))
        batcher.add(acc(980_000_000L))
        batcher.add(acc(10_000_000_000L))

        // when — 닫은 묶음보다 늦지만 열린 묶음 최소 시각과 4.29초 넘게 떨어진 샘플
        batcher.add(acc(5_000_000_000L))
        val series = batcher.flush()

        // then
        series.shouldNotBeNull()
        series.t0ElapsedNs shouldBe 10_000_000_000L
        series.n shouldBe 1
        series.staleDropped shouldBe 1
    }

    @Test
    @DisplayName("배치를 닫은 뒤에도 닫은 묶음의 마지막 시각보다 같거나 이른 샘플은 버린다")
    fun staleSampleAfterFlushIsDropped() {
        // given
        val batcher = ImuBatcher(batchNs, 50)
        batcher.add(acc(0L))
        batcher.add(acc(20_000_000L))
        batcher.flush()

        // when
        batcher.add(acc(20_000_000L))
        batcher.add(acc(10_000_000L))
        val series = batcher.flush()

        // then
        series shouldBe null
    }

    @Test
    @DisplayName("종료 때 시각순으로 정렬해 넣은 샘플에 열린 묶음과 같은 시각이 여럿 섞여도 모두 버리고 새 샘플만 잇는다")
    fun sortedDrainWithSeveralStaleSamplesKeepsOnlyNewOnes() {
        // given
        val batcher = ImuBatcher(batchNs, 50)
        listOf(0L, 20_000_000L, 40_000_000L, 60_000_000L, 80_000_000L).forEach { batcher.add(acc(it)) }

        // when — 정렬된 drained 목록
        listOf(20_000_000L, 40_000_000L, 100_000_000L, 120_000_000L).forEach { batcher.add(acc(it)) }
        val series = batcher.flush()

        // then
        series.shouldNotBeNull()
        series.t0ElapsedNs shouldBe 0L
        series.n shouldBe 7
        series.dtNs.all { it > 0 } shouldBe true
    }

    @Test
    @DisplayName("가속도 m/s² 를 mg 정수로 변환한다")
    fun convertsAccelerationToMilliG() {
        // given
        val batcher = ImuBatcher(batchNs, 50)

        // when
        batcher.add(acc(0L, x = 9.80665f, y = -9.80665f, z = 0f))
        val series = batcher.flush()

        // then
        series.shouldNotBeNull()
        series.values[0].toList() shouldBe listOf(1000, -1000, 0)
    }

    @Test
    @DisplayName("flush 는 남은 샘플을 반환하고 비운 뒤에는 null 을 반환한다")
    fun flushReturnsRemainingSamplesOnce() {
        // given
        val batcher = ImuBatcher(batchNs, 50)
        batcher.add(acc(0L))
        batcher.add(acc(20_000_000L))

        // when
        val first = batcher.flush()
        val second = batcher.flush()

        // then
        first.shouldNotBeNull()
        first.n shouldBe 2
        second shouldBe null
    }
}
