package com.widucorp.widu

import android.app.Application
import android.util.Log
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import dagger.hilt.android.HiltAndroidApp

@HiltAndroidApp
class App : Application() {
    override fun onCreate() {
        super.onCreate()
        // 폰이 하트비트 watch.app_ver 로 읽는다. 값이 같으면 Data Layer 가 다시 동기화하지 않는다.
        val request =
            PutDataMapRequest.create(WATCH_INFO_PATH).apply {
                dataMap.putString(APP_VER_KEY, BuildConfig.VERSION_NAME)
            }
        Wearable.getDataClient(this)
            .putDataItem(request.asPutDataRequest())
            .addOnFailureListener { Log.w("Widyu", "Failed to put watch info", it) }
    }

    companion object {
        private const val WATCH_INFO_PATH = "/watch/info"
        private const val APP_VER_KEY = "app_ver"
    }
}
