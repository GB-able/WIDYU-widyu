package com.widucorp.widu

import android.app.Application
import android.util.Log
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import com.google.firebase.crashlytics.FirebaseCrashlytics
import com.widucorp.widu.data.source.DeviceInfoLocalDataSource
import dagger.hilt.android.HiltAndroidApp
import javax.inject.Inject

@HiltAndroidApp
class App : Application() {
    @Inject lateinit var deviceInfo: DeviceInfoLocalDataSource

    override fun onCreate() {
        super.onCreate()
        // 매니페스트 기본값은 끔. release 에서만 켠다. 이 값은 기기에 저장돼 남으므로 매 실행마다 덮어쓴다.
        FirebaseCrashlytics.getInstance().setCrashlyticsCollectionEnabled(!BuildConfig.DEBUG)
        // 폰이 하트비트 watch.device_id·app_ver·app_build 로 읽는다. 워치를 바꿔도 옛 항목이 남으므로 폰은 연결된 노드가 올린 항목만 고른다.
        // 값이 같으면 Data Layer 가 다시 동기화하지 않는다.
        val request =
            PutDataMapRequest.create(WATCH_INFO_PATH).apply {
                dataMap.putString(DEVICE_ID_KEY, deviceInfo.deviceId())
                dataMap.putString(APP_VER_KEY, BuildConfig.VERSION_NAME)
                dataMap.putString(APP_BUILD_KEY, BuildConfig.VERSION_CODE.toString())
            }
        Wearable.getDataClient(this)
            .putDataItem(request.asPutDataRequest())
            .addOnFailureListener { Log.w("Widyu", "Failed to put watch info", it) }
    }

    companion object {
        private const val WATCH_INFO_PATH = "/watch/info"
        private const val DEVICE_ID_KEY = "device_id"
        private const val APP_VER_KEY = "app_ver"
        private const val APP_BUILD_KEY = "app_build"
    }
}
