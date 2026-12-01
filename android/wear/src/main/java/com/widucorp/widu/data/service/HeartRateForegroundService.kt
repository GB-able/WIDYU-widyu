package com.widucorp.widu.data.service

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.util.Log
import androidx.core.app.ServiceCompat
import com.widucorp.widu.BuildConfig
import com.widucorp.widu.data.model.ImuBatch
import com.widucorp.widu.data.model.MeasureResult
import com.widucorp.widu.data.repository.DeviceEventRepository
import com.widucorp.widu.data.repository.HeartRateRepository
import com.widucorp.widu.data.repository.ImuRepository
import com.widucorp.widu.presentation.util.WidyuNotificationManager
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.launchIn
import kotlinx.coroutines.flow.onEach
import kotlinx.coroutines.launch
import javax.inject.Inject

@AndroidEntryPoint
class HeartRateForegroundService : Service() {
    @Inject
    lateinit var repository: HeartRateRepository

    @Inject
    lateinit var imuRepository: ImuRepository

    @Inject
    lateinit var deviceEventRepository: DeviceEventRepository

    @Inject
    lateinit var notificationManager: WidyuNotificationManager

    private val serviceScope: CoroutineScope = CoroutineScope(Dispatchers.Default + SupervisorJob())
    private var isRunning: Boolean = false
    private var job: Job? = null
    private var imuJob: Job? = null
    private var eventJob: Job? = null
    private var lastImuEndNs: Long? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        super.onStartCommand(intent, flags, startId)

        if (intent?.action == ACTION_RESTART_SESSION) {
            if (!isRunning) {
                startService()
                startMeasurement()
            }
            // 심박 스트림은 프로세스당 한 번만 세션을 연다. 서비스만 죽고 프로세스가 살아 있었다면 재구독으로는 세션이 다시 열리지 않으므로 항상 연다.
            // 새 프로세스라면 세션이 두 번 열리지만, 자기 세션에 밀린 종료는 소유 여부를 보고 알리지 않는다(HeartRateLocalDataSourceImpl).
            serviceScope.launch { repository.restartSession() }
            return START_STICKY
        }

        if (isRunning) return START_STICKY
        startService()
        startMeasurement()
        return START_STICKY
    }

    private fun startService() {
        isRunning = true
        notificationManager.createChannel()
        ServiceCompat.startForeground(
            this,
            WidyuNotificationManager.NOTIFICATION_ID,
            notificationManager.buildNotification(),
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH
            } else {
                0
            },
        )
    }

    private fun startMeasurement() {
        if (job?.isActive == true) return

        job =
            repository
                .getHeartRate()
                .catch { Log.e("Widyu", "Service Measurement Error", it) }
                .onEach { result ->
                    when (result) {
                        is MeasureResult.Availability -> {
                            Unit
                        }

                        is MeasureResult.HeartRate -> {
                            if (BuildConfig.DEBUG) Log.d("Widyu", "Service Heart Rate: ${result.value}")
                        }

                        is MeasureResult.SessionSuperseded -> {
                            notificationManager.showRestartNotification()
                        }
                    }
                }.launchIn(serviceScope)

        imuJob =
            imuRepository
                .batches()
                .catch { Log.e("Widyu", "IMU collection error", it) }
                .onEach { batch -> if (BuildConfig.DEBUG) logImuBatch(batch) }
                .launchIn(serviceScope)

        eventJob =
            deviceEventRepository
                .events()
                .catch { Log.e("Widyu", "Device event error", it) }
                .onEach { event -> if (BuildConfig.DEBUG) Log.d("Widyu", "Device event ${event.kind}") }
                .launchIn(serviceScope)
    }

    override fun onDestroy() {
        job?.cancel()
        job = null
        imuJob?.cancel()
        imuJob = null
        eventJob?.cancel()
        eventJob = null
        isRunning = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    /**
     * 가속도 빠짐 진단(#173). 묶음 안 구멍(간격이 1.5주기 초과)과 앞 묶음 끝과의 간격,
     * 묶음을 받은 시점의 마지막 샘플 나이(센서 전달 지연 + 다음 샘플이 와서 묶음이 닫히기까지의 대기)를 남긴다.
     * 샘플 단위 원본은 `imu_raw.csv` 에 있다.
     */
    private fun logImuBatch(batch: ImuBatch) {
        val acc = batch.acc
        val periodNs = 1_000_000_000L / acc.fsHzRequested
        val endNs = acc.t0ElapsedNs + acc.dtNs.sum()
        val holes = acc.dtNs.filter { it > periodNs * 3 / 2 }
        val missing = holes.sumOf { it / periodNs - 1 }
        val fromPrevMs = lastImuEndNs?.let { (acc.t0ElapsedNs - it) / 1_000_000 }
        lastImuEndNs = endNs
        Log.d(
            "Widyu",
            "IMU batch seq=${batch.seq} n=${acc.n} t0=${acc.t0ElapsedNs} end=$endNs " +
                "spanMs=${(endNs - acc.t0ElapsedNs) / 1_000_000} holes=${holes.size} missing=$missing " +
                "maxDtMs=${(acc.dtNs.maxOrNull() ?: 0) / 1_000_000} fromPrevMs=$fromPrevMs " +
                "ageMs=${(SystemClock.elapsedRealtimeNanos() - endNs) / 1_000_000}",
        )
    }

    companion object {
        private const val ACTION_RESTART_SESSION = "com.widucorp.widu.ACTION_RESTART_SESSION"

        fun newIntent(context: Context): Intent = Intent(context, HeartRateForegroundService::class.java)

        fun restartSessionIntent(context: Context): Intent = newIntent(context).apply { action = ACTION_RESTART_SESSION }
    }
}
