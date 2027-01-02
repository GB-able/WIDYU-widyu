package com.widucorp.widu.data.util

import android.os.SystemClock
import com.widucorp.widu.data.model.HeartRateAccuracyLabel
import com.widucorp.widu.data.model.HeartRateReading
import java.time.LocalTime
import java.util.concurrent.TimeUnit

/**
 * 차고 있는데 쓸 만한 심박이 없는 시간을 재서 「고쳐 차 주세요」 알림을 띄우고 내릴 때를 정한다.
 *
 * 심박을 못 잡는 동안에는 표본이 아예 오지 않을 수 있어(#179) 나쁜 정확도를 세지 않고 마지막으로 신호가 잡힌 때부터 잰다.
 * 코루틴 delay 는 CPU 가 자는 동안 멈추므로 타이머를 두지 않는다. 센서 묶음이 올 때마다 [check] 를 부른다.
 *
 * @param nowMs 경과 시간(ms). 수면 중에도 흐르고 되돌아가지 않아야 한다.
 * @param hourOfDay 현지 시각의 시(0~23).
 */
class WearReminder(
    private val nowMs: () -> Long = SystemClock::elapsedRealtime,
    private val hourOfDay: () -> Int = { LocalTime.now().hour },
) {
    enum class Action { SHOW, DISMISS }

    /** 측정 세션이 도는 것을 확인했는지. 권한이 없거나 세션을 못 열어 심박이 없는 것을 헐겁게 찬 것으로 보지 않게 한다. */
    private var sessionStarted = false
    private var superseded = false

    /** 직전 확인 때 시간을 재고 있었는지. */
    private var wasCounting = false

    /** 마지막으로 신호가 잡혔거나, 새로 재기 시작한 시각. */
    private var noSignalSinceMs = nowMs()

    /** 쓸 만한 심박이 이어지기 시작한 시각과 마지막으로 온 시각. */
    private var goodSinceMs: Long? = null
    private var lastGoodMs = 0L

    private var count = 0
    private var lastShownMs = 0L
    private var showing = false
    private var recovered = false

    @Synchronized
    fun onHeartRate(readings: List<HeartRateReading>) {
        sessionStarted = true
        superseded = false
        val now = nowMs()
        val valid = readings.filter { it.bpm > 0 }
        // LOW 는 값이 잡히는 상태이고 UNKNOWN 은 정확도를 주지 않는 기기일 수 있어, 닿지 않는다고 단정하지 않는다.
        if (valid.any { it.accuracy !in NO_SIGNAL }) noSignalSinceMs = now

        if (valid.none { it.accuracy in GOOD }) {
            goodSinceMs = null
            return
        }
        recovered = true
        val since = goodSinceMs?.takeIf { now - lastGoodMs <= GOOD_GAP_MS } ?: now
        goodSinceMs = since
        lastGoodMs = now
        // 접촉이 오락가락할 때 잠깐 잡힌 심박으로 횟수가 처음으로 돌아가지 않게, 이어졌을 때만 되돌린다.
        if (now - since >= STABLE_MS) count = 0
    }

    @Synchronized
    fun onAvailability() {
        sessionStarted = true
    }

    /** 다른 운동 앱에 세션을 뺏겼다. 심박이 없는 까닭이 착용이 아니며 별도 알림이 나간다. */
    @Synchronized
    fun onSuperseded() {
        superseded = true
    }

    /** 세션을 다시 열기 직전에 부른다. 연 뒤에 풀면 그 사이 새로 뺏긴 것까지 지운다. 열지 못하면 [onSuperseded] 로 다시 막는다. */
    @Synchronized
    fun onSessionRestarting() {
        superseded = false
    }

    /** @param worn 차고 있고 충전 중이 아닌지. */
    @Synchronized
    fun check(worn: Boolean): Action? {
        val now = nowMs()
        val measuring = worn && sessionStarted && !superseded
        val dismiss = showing && (recovered || !measuring)
        recovered = false

        // 밤에는 새로 울리지 않고, 아침에 밤새 쌓인 시간으로 바로 울리지 않게 처음부터 다시 잰다.
        // 확인이 드물게 올 수도 있어(가속도 센서가 없는 기기) 다시 재기 시작하는 순간에도 처음으로 돌린다.
        val counting = measuring && hourOfDay() in ACTIVE_HOURS
        if (!counting || !wasCounting) {
            noSignalSinceMs = now
            goodSinceMs = null
            count = 0
        }
        wasCounting = counting
        if (dismiss) {
            showing = false
            return Action.DISMISS
        }

        if (now - noSignalSinceMs < NO_SIGNAL_MS) return null
        val interval = if (count < FREQUENT_COUNT) FREQUENT_INTERVAL_MS else SPARSE_INTERVAL_MS
        if (count > 0 && now - lastShownMs < interval) return null

        count++
        lastShownMs = now
        showing = true
        return Action.SHOW
    }

    private companion object {
        val GOOD = setOf(HeartRateAccuracyLabel.HIGH, HeartRateAccuracyLabel.MEDIUM)
        val NO_SIGNAL = setOf(HeartRateAccuracyLabel.NO_CONTACT, HeartRateAccuracyLabel.UNRELIABLE)

        /** 알리는 시간대 07:00~20:59. 주 사용자인 어르신의 수면 시간을 피한다. */
        val ACTIVE_HOURS = 7..20
        val NO_SIGNAL_MS = TimeUnit.MINUTES.toMillis(10)
        val STABLE_MS = TimeUnit.MINUTES.toMillis(1)

        /** 심박 묶음은 5초마다 온다. 이보다 비면 이어진 것으로 보지 않는다. */
        val GOOD_GAP_MS = TimeUnit.SECONDS.toMillis(15)

        /** 처음 3회는 10분, 그 뒤로는 2시간 간격. */
        const val FREQUENT_COUNT = 3
        val FREQUENT_INTERVAL_MS = TimeUnit.MINUTES.toMillis(10)
        val SPARSE_INTERVAL_MS = TimeUnit.HOURS.toMillis(2)
    }
}
