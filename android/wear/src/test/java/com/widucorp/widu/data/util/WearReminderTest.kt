package com.widucorp.widu.data.util

import com.widucorp.widu.data.model.HeartRateReading
import com.widucorp.widu.data.util.WearReminder.Action
import io.kotest.matchers.shouldBe
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test

class WearReminderTest {
    private var nowMs = 0L
    private var hour = 12
    private val reminder = WearReminder({ nowMs }, { hour }).apply { onAvailability() }

    /** 상태가 바뀐 순간 한 번 확인한 뒤, 5초마다 [accuracy] 심박(null 이면 표본 없음)을 받으며 [minutes] 분을 보내고, 동작이 나온 시각(분)을 돌려준다. */
    private fun run(
        minutes: Int,
        accuracy: String? = null,
        worn: Boolean = true,
    ): List<Pair<Long, Action>> =
        (0..minutes * 12).mapNotNull {
            if (it > 0) {
                nowMs += 5_000
                accuracy?.let(::receive)
            }
            reminder.check(worn)?.let { action -> nowMs / 60_000 to action }
        }

    private fun receive(accuracy: String) =
        reminder.onHeartRate(listOf(HeartRateReading(if (accuracy == "NO_CONTACT") 0 else 70, 0, accuracy)))

    @Test
    @DisplayName("표본이 없으면 10분 뒤 알리고, 3회까지 10분, 그 뒤로 2시간마다 다시 알린다")
    fun repeats() {
        run(275) shouldBe listOf(10L, 20L, 30L, 150L, 270L).map { it to Action.SHOW }
    }

    @Test
    @DisplayName("NO_CONTACT·UNRELIABLE 만 와도 알리고, LOW·UNKNOWN 이 오면 알리지 않는다")
    fun accuracies() {
        run(11, "LOW") shouldBe emptyList()
        run(11, "UNKNOWN") shouldBe emptyList()
        run(5, "NO_CONTACT") shouldBe emptyList()
        run(5, "UNRELIABLE") shouldBe listOf(32L to Action.SHOW)
    }

    @Test
    @DisplayName("미착용이면 알림을 내리고, 다시 차면 처음부터 잰다")
    fun notWorn() {
        run(10) shouldBe listOf(10L to Action.SHOW)
        run(30, worn = false).map { it.second } shouldBe listOf(Action.DISMISS)
        run(9) shouldBe emptyList()
        run(1) shouldBe listOf(50L to Action.SHOW)
    }

    @Test
    @DisplayName("심박이 1분 이어져야 횟수가 처음으로 돌아간다")
    fun recovery() {
        run(30).size shouldBe 3
        // 잠깐 잡힌 심박: 알림은 내리지만 다음 알림은 2시간 간격을 지킨다.
        receive("HIGH")
        reminder.check(true) shouldBe Action.DISMISS
        run(119) shouldBe emptyList()
        run(1) shouldBe listOf(150L to Action.SHOW)
        // 2분 이어진 심박: 10분 간격으로 돌아온다.
        run(2, "MEDIUM").map { it.second } shouldBe listOf(Action.DISMISS)
        run(20) shouldBe listOf(162L to Action.SHOW, 172L to Action.SHOW)
    }

    @Test
    @DisplayName("밤에는 알리지 않고 떠 있던 알림은 두며, 아침에는 10분을 새로 잰다")
    fun quietHours() {
        run(10).size shouldBe 1
        hour = 21
        run(300) shouldBe emptyList()
        hour = 6
        run(59) shouldBe emptyList()
        hour = 7
        run(9) shouldBe emptyList()
        run(1).map { it.second } shouldBe listOf(Action.SHOW)
    }

    @Test
    @DisplayName("측정 세션이 확인되지 않았거나 다른 앱에 뺏겼으면 알리지 않는다")
    fun noSession() {
        WearReminder({ nowMs }, { hour }).let { fresh ->
            nowMs += 3_600_000
            fresh.check(true) shouldBe null
        }
        reminder.onSuperseded()
        run(30) shouldBe emptyList()
        reminder.onSessionRestarting()
        run(10).map { it.second } shouldBe listOf(Action.SHOW)
    }

    @Test
    @DisplayName("재시작하는 사이 새로 뺏기면 계속 알리지 않는다")
    fun supersededWhileRestarting() {
        reminder.onSuperseded()
        reminder.onSessionRestarting()
        reminder.onSuperseded()
        run(30) shouldBe emptyList()
    }

    @Test
    @DisplayName("확인이 오래 끊겼다가 다시 차거나 아침이 되어도 그때부터 10분을 잰다")
    fun sparseChecks() {
        reminder.check(false)
        nowMs += 3_600_000
        run(9) shouldBe emptyList()
        run(1).map { it.second } shouldBe listOf(Action.SHOW)

        hour = 22
        reminder.check(true)
        nowMs += 36_000_000
        hour = 8
        run(9) shouldBe emptyList()
        run(1).map { it.second } shouldBe listOf(Action.SHOW)
    }
}
