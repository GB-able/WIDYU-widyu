package com.widucorp.widu.data.source

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener2
import android.hardware.SensorManager
import android.os.Handler
import android.os.HandlerThread
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import com.widucorp.widu.data.model.ImuConfig
import com.widucorp.widu.data.model.BaroSample
import com.widucorp.widu.data.model.ImuSample
import com.widucorp.widu.data.model.SensorSample
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.trySendBlocking
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import java.util.concurrent.atomic.AtomicInteger
import javax.inject.Inject

class ImuLocalDataSourceImpl @Inject constructor(
    private val sensorManager: SensorManager,
    private val powerManager: PowerManager,
) : ImuLocalDataSource {
    override fun samples(
        config: ImuConfig,
        onDrained: (List<SensorSample>) -> Unit,
    ): Flow<SensorSample> =
        flow {
            // 중력이 포함된 원래 가속도. TYPE_LINEAR_ACCELERATION 이 아니다. (A 1.6.2)
            val sensor = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            if (sensor == null) {
                Log.w(TAG, "Accelerometer not available")
                return@flow
            }
            // 배치 한 개치(accHz × batchSec)가 FIFO 에 안 들어가면 FIFO 가 찰 때마다 AP 를 깨운다.
            Log.i(
                TAG,
                "Accelerometer ${sensor.describe()}",
            )
            // 기종별 기압 센서 유무·최소 간격·FIFO 를 확인하려고 설정과 상관없이 남긴다.
            val pressure = sensorManager.getDefaultSensor(Sensor.TYPE_PRESSURE)
            Log.i(TAG, "Pressure ${pressure?.describe() ?: "not available"} enabled=${config.baroEnabled}")
            val baroSensor = pressure?.takeIf { config.baroEnabled }

            val thread = HandlerThread("widyu-imu").apply { start() }
            /** 수집기가 받지 못한 샘플(FIFO 를 비운 것, 취소로 전달되지 못한 것). */
            val drained = mutableListOf<SensorSample>()
            // 버퍼를 두지 않고, 넘겼지만 취소로 처리되지 못한 샘플도 drained 로 돌린다.
            val channel = Channel<SensorSample>(Channel.RENDEZVOUS) { synchronized(drained) { drained += it } }
            val flushCompleted = CompletableDeferred<Unit>()
            val pendingFlushes = AtomicInteger(1)
            // 화면이 꺼져 CPU 가 자는 동안 허브가 쌓인 표본을 버린다(SM-R860 실측, #201). 연구 모드만 등록한 동안 깨워 둔다.
            // 제품 모드까지 넓히는 것은 Play 과도한 깨움 잠금 기준이 Wear 에 적용되는지 확인한 뒤 정한다.
            val wakeLock =
                if (config.isResearch) {
                    powerManager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKE_LOCK_TAG).apply { setReferenceCounted(false) }
                } else {
                    null
                }
            /** 해제한 뒤 늦게 온 콜백이 다시 잡지 않게 막는다. [wakeLock] 으로 잠그고 읽고 쓴다. */
            var holdingWakeLock = wakeLock != null
            // 센서 스레드에서만 읽고 쓴다.
            var lastRenewMs = 0L

            /** 데이터가 올 때만 갱신한다. 전달이 멈추면 [WAKE_LOCK_TIMEOUT_MS] 뒤 저절로 풀린다. acquire 는 binder 호출이라 간격을 둔다. */
            fun renewWakeLock() {
                if (wakeLock == null) return
                val now = SystemClock.elapsedRealtime()
                if (now - lastRenewMs < WAKE_LOCK_RENEW_MS) return
                lastRenewMs = now
                // 확인과 획득 사이에 해제되면 다시 잡히므로 해제와 같은 락으로 묶는다.
                synchronized(wakeLock) { if (holdingWakeLock) wakeLock.acquire(WAKE_LOCK_TIMEOUT_MS) }
            }

            fun releaseWakeLock() {
                if (wakeLock == null) return
                synchronized(wakeLock) {
                    holdingWakeLock = false
                    // 참조 카운트를 껐으므로 타임아웃으로 이미 풀렸으면 아무 일도 하지 않는다.
                    wakeLock.release()
                }
            }
            val listener =
                object : SensorEventListener2 {
                    override fun onSensorChanged(event: SensorEvent) {
                        renewWakeLock()
                        val sample =
                            if (event.sensor.type == Sensor.TYPE_PRESSURE) {
                                BaroSample(timestampNs = event.timestamp, hpa = event.values[0])
                            } else {
                                ImuSample(
                                    timestampNs = event.timestamp,
                                    x = event.values[0],
                                    y = event.values[1],
                                    z = event.values[2],
                                )
                            }
                        if (channel.trySendBlocking(sample).isFailure) synchronized(drained) { drained += sample }
                    }

                    // flush 는 이 리스너에 등록된 센서마다 완료를 알린다. 모두 끝나야 FIFO 가 빈 것이다.
                    override fun onFlushCompleted(sensor: Sensor?) {
                        if (pendingFlushes.decrementAndGet() <= 0) flushCompleted.complete(Unit)
                    }

                    override fun onAccuracyChanged(
                        sensor: Sensor?,
                        accuracy: Int,
                    ) = Unit
                }

            // 등록 전에 잡아 첫 표본부터 깨어 있게 한다.
            wakeLock?.acquire(WAKE_LOCK_TIMEOUT_MS)
            val registered =
                sensorManager.registerListener(
                    listener,
                    sensor,
                    MICROS_PER_SECOND / config.accHz,
                    // 센서 FIFO 가 배치 한 개치를 모으는 동안 CPU 가 잔다(연구 모드는 깨움 잠금으로 깨어 있다).
                    config.batchSec * MICROS_PER_SECOND,
                    Handler(thread.looper),
                )
            if (!registered) {
                Log.w(TAG, "Failed to register accelerometer listener")
                releaseWakeLock()
                thread.quitSafely()
                return@flow
            }
            if (baroSensor != null) {
                // 초당 baroHz 번을 요청하되 센서가 허락하는 가장 짧은 간격보다 짧게는 요청하지 않는다.
                // 가속도와 같은 지연으로 모아 같은 전달에 실려 오게 한다.
                val baroRegistered =
                    sensorManager.registerListener(
                        listener,
                        baroSensor,
                        maxOf(MICROS_PER_SECOND / config.baroHz, baroSensor.minDelay),
                        config.batchSec * MICROS_PER_SECOND,
                        Handler(thread.looper),
                    )
                if (baroRegistered) pendingFlushes.incrementAndGet() else Log.w(TAG, "Failed to register pressure listener")
            }

            try {
                for (sample in channel) emit(sample)
            } finally {
                // 그냥 해제하면 FIFO 에 남은 최대 배치 한 개치가 버려진다. 비우고 나서 해제한다.
                // 채널을 먼저 닫아 이후 도착하는 샘플이 drained 로 가게 한다.
                channel.cancel()
                withContext(NonCancellable) {
                    if (sensorManager.flush(listener)) withTimeoutOrNull(DRAIN_TIMEOUT_MS) { flushCompleted.await() }
                    sensorManager.unregisterListener(listener)
                    thread.quitSafely()
                    releaseWakeLock()
                    // 닫힌 채널에 보내면 onUndeliveredElement 와 실패 처리가 같은 샘플을 두 번 넣을 수 있어 거른다.
                    // 취소로 돌아온 샘플과 FIFO 샘플이 섞여 들어올 수 있어 시각 순으로 넘긴다.
                    onDrained(synchronized(drained) { drained.distinct().sortedBy { it.timestampNs } })
                }
            }
        }

    private fun Sensor.describe(): String =
        "$name vendor=$vendor wakeUp=$isWakeUpSensor minDelayUs=$minDelay maxDelayUs=$maxDelay " +
            "fifoReserved=$fifoReservedEventCount fifoMax=$fifoMaxEventCount"

    private companion object {
        const val TAG = "Widyu"

        /** SM-R860 FIFO 는 300개(50Hz 6초치)라 5초 배치가 들어간다. */
        const val MICROS_PER_SECOND = 1_000_000

        /** FIFO 비우기를 기다리는 상한. 설정 변경·서비스 종료가 이만큼 늦어질 수 있다. */
        const val DRAIN_TIMEOUT_MS = 1_000L

        /** Play Android vitals 가 이름별로 집계하므로 고정값으로 둔다. */
        const val WAKE_LOCK_TAG = "Widyu:ImuCollection"

        /** 허브가 화면 꺼짐에도 몇 초마다 CPU 를 깨워 콜백이 오므로, 풀려도 다음 콜백에서 다시 잡힌다. */
        const val WAKE_LOCK_TIMEOUT_MS = 60_000L
        const val WAKE_LOCK_RENEW_MS = 10_000L
    }
}
