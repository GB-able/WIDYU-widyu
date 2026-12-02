package com.widucorp.widu.data.util

import com.widucorp.widu.data.model.BaroSample
import io.kotest.matchers.shouldBe
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test

class BaroBufferTest {
    private val buffer = BaroBuffer(fsHzRequested = 10)

    private fun add(
        ts: Long,
        hpa: Float = 1013f,
    ) = buffer.add(BaroSample(ts, hpa))

    @Test
    @DisplayName("모인 표본이 없으면 null 이다")
    fun emptyIsNull() {
        buffer.take() shouldBe null
    }

    @Test
    @DisplayName("역순으로 온 표본은 정렬하고 같은 시각은 먼저 온 값을 남긴다")
    fun sortsAndDropsDuplicates() {
        // given
        add(300, 3f)
        add(100, 1f)
        add(200, 2f)
        add(100, 9f)

        // when
        val series = buffer.take()!!

        // then
        series.t0ElapsedNs shouldBe 100L
        series.dtNs.toList() shouldBe listOf(100L, 100L)
        series.hpa.toList() shouldBe listOf(1f, 2f, 3f)
        series.fsHzRequested shouldBe 10
    }

    @Test
    @DisplayName("이미 내보낸 마지막 시각 이하의 표본과 NaN·무한대는 버린다")
    fun dropsStaleAndNonFinite() {
        // given
        add(100)
        add(200)
        buffer.take()

        // when
        add(200)
        add(150)
        add(300, Float.NaN)
        add(400, Float.POSITIVE_INFINITY)
        add(500)

        // then
        val series = buffer.take()!!
        series.t0ElapsedNs shouldBe 500L
        series.n shouldBe 1
        buffer.take() shouldBe null
    }

    @Test
    @DisplayName("간격이 한도를 넘으면 앞쪽만 내보내고 나머지는 다음에 내보낸다")
    fun splitsAtLargeGap() {
        // given
        val later = 100 + ImuBatcher.MAX_GAP_NS + 1
        add(0)
        add(100)
        add(later)

        // then
        buffer.take()!!.n shouldBe 2
        buffer.take()!!.t0ElapsedNs shouldBe later
    }
}
