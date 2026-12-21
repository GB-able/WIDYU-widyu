package com.widucorp.widu.heart_rate

import android.app.ActivityManager
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.android.gms.wearable.DataClient
import com.google.android.gms.wearable.DataItem
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.MessageClient
import com.google.android.gms.wearable.NodeClient
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.nio.charset.StandardCharsets
import java.util.concurrent.CopyOnWriteArraySet

class HeartRatePlugin :
    FlutterPlugin,
    EventChannel.StreamHandler,
    MethodChannel.MethodCallHandler {
    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var sensorBatchChannel: EventChannel? = null
    private var sensorConfigChannel: MethodChannel? = null
    private var sensorBatchAckChannel: MethodChannel? = null
    private var deviceStatusChannel: MethodChannel? = null
    private var networkTypeChannel: EventChannel? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private lateinit var nodeClient: NodeClient
    private lateinit var messageClient: MessageClient
    private var applicationContext: Context? = null

    // sink 집합은 두 엔진이 공유하지만 StreamHandler 는 엔진마다 별도라, 자신의 sink 만 회수하려고 들고 있는다.
    private var eventSink: EventChannel.EventSink? = null
    private var sensorBatchSink: EventChannel.EventSink? = null

    private val sensorBatchStreamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
            val wasEmpty = sensorBatchSinks.isEmpty()
            sensorBatchSink = events
            events?.let { sensorBatchSinks.add(it) }
            // 엔진이 죽어 있던 동안 서비스가 남겨 둔 묶음을 첫 sink 등록 시 되살린다.
            if (wasEmpty && events != null) drainPendingImuItems()
        }

        override fun onCancel(arguments: Any?) {
            releaseSensorBatchSink()
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        nodeClient = Wearable.getNodeClient(binding.applicationContext)
        messageClient = Wearable.getMessageClient(binding.applicationContext)

        eventChannel =
            EventChannel(
                binding.binaryMessenger,
                HEART_RATE_CHANNEL,
            ).apply { setStreamHandler(this@HeartRatePlugin) }
        sensorBatchChannel =
            EventChannel(binding.binaryMessenger, SENSOR_BATCH_CHANNEL).apply {
                setStreamHandler(sensorBatchStreamHandler)
            }

        methodChannel =
            MethodChannel(
                binding.binaryMessenger,
                HEART_RATE_STATUS_CHANNEL,
            ).apply { setMethodCallHandler(this@HeartRatePlugin) }
        sensorConfigChannel =
            MethodChannel(binding.binaryMessenger, SENSOR_CONFIG_CHANNEL).apply {
                setMethodCallHandler { call, result ->
                    if (call.method == "applyConfig") {
                        putSensorConfig(call)
                        result.success(null)
                    } else {
                        result.notImplemented()
                    }
                }
            }
        sensorBatchAckChannel =
            MethodChannel(binding.binaryMessenger, SENSOR_BATCH_ACK_CHANNEL).apply {
                setMethodCallHandler { call, result ->
                    when (call.method) {
                        "consume" -> consumeSensorItem(call)
                        "consumeEvent" -> consumeDeviceEvent(call)
                        else -> return@setMethodCallHandler result.notImplemented()
                    }
                    result.success(null)
                }
            }
        deviceStatusChannel =
            MethodChannel(binding.binaryMessenger, DEVICE_STATUS_CHANNEL).apply {
                setMethodCallHandler { call, result ->
                    when (call.method) {
                        "phoneStatus" -> result.success(phoneStatus())
                        "watchConnected" ->
                            nodeClient.connectedNodes
                                .addOnSuccessListener { result.success(it.isNotEmpty()) }
                                .addOnFailureListener { result.success(false) }
                        "watchAppInfo" ->
                            watchAppInfo { result.success(it) }
                        else -> result.notImplemented()
                    }
                }
            }
        networkTypeChannel =
            EventChannel(binding.binaryMessenger, NETWORK_TYPE_CHANNEL).apply {
                setStreamHandler(
                    object : EventChannel.StreamHandler {
                        override fun onListen(
                            arguments: Any?,
                            events: EventChannel.EventSink?,
                        ) {
                            events?.let(::registerNetworkCallback)
                        }

                        override fun onCancel(arguments: Any?) {
                            unregisterNetworkCallback()
                        }
                    },
                )
            }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        releaseEventSink()
        releaseSensorBatchSink()
        // 해제에 Context 가 필요해 먼저 한다.
        unregisterNetworkCallback()
        applicationContext = null
        eventChannel?.setStreamHandler(null)
        sensorBatchChannel?.setStreamHandler(null)
        methodChannel?.setMethodCallHandler(null)
        sensorConfigChannel?.setMethodCallHandler(null)
        sensorBatchAckChannel?.setMethodCallHandler(null)
        deviceStatusChannel?.setMethodCallHandler(null)
        networkTypeChannel?.setStreamHandler(null)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "fetchHeartRateStatus" -> {
                val status = call.argument<String>(HEART_RATE_STATUS_KEY) ?: ""
                sendHeartRateStatus(status)
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }

    override fun onListen(
        arguments: Any?,
        events: EventChannel.EventSink?,
    ) {
        eventSink = events
        events?.let { eventSinks.add(it) }
    }

    // 다른 엔진의 sink 까지 지우면 그 엔진의 심박수 수신이 영구히 끊긴다.
    override fun onCancel(arguments: Any?) {
        releaseEventSink()
    }

    private fun releaseEventSink() {
        eventSink?.let { eventSinks.remove(it) }
        eventSink = null
    }

    private fun releaseSensorBatchSink() {
        sensorBatchSink?.let { sensorBatchSinks.remove(it) }
        sensorBatchSink = null
    }

    /**
     * 지금 연결된 워치가 시작할 때 올린 `/watch/info` 의 `device_id`·`app_ver`·`app_build`.
     * 바꾸기 전 워치의 항목도 남아 있으므로 항목을 올린 노드(URI host)가 연결된 노드인 것만 고른다.
     * 배치를 받기 전에도 읽을 수 있다. 없으면 null. `app_build` 를 싣기 전 워치 빌드는 그 키가 없으므로 null 로 넘긴다.
     */
    private fun watchAppInfo(callback: (Map<String, Any?>?) -> Unit) {
        val context = applicationContext ?: return callback(null)
        nodeClient.connectedNodes
            .addOnSuccessListener { nodes ->
                val nodeIds = nodes.map { it.id }.toSet()
                if (nodeIds.isEmpty()) return@addOnSuccessListener callback(null)
                Wearable.getDataClient(context)
                    .getDataItems(Uri.parse("wear://*$WATCH_INFO_PATH"))
                    .addOnSuccessListener { buffer ->
                        val info =
                            try {
                                buffer
                                    .firstOrNull { it.uri.host in nodeIds }
                                    ?.let { DataMapItem.fromDataItem(it).dataMap }
                                    ?.let {
                                        mapOf(
                                            DEVICE_ID_KEY to it.getString(DEVICE_ID_KEY),
                                            APP_VER_KEY to it.getString(APP_VER_KEY),
                                            APP_BUILD_KEY to if (it.containsKey(APP_BUILD_KEY)) it.getInt(APP_BUILD_KEY) else null,
                                        )
                                    }
                            } finally {
                                buffer.release()
                            }
                        callback(info)
                    }.addOnFailureListener { callback(null) }
            }.addOnFailureListener { callback(null) }
    }

    /** 남아 있는 센서 DataItem(IMU·심박)을 seq 오름차순으로 넘긴다. 지우는 건 서버 결과를 받은 Flutter 가 한다. */
    private fun drainPendingImuItems() {
        val context = applicationContext ?: return
        val dataClient = Wearable.getDataClient(context)
        SENSOR_PREFIXES.forEach { prefix ->
            dataClient
                .getDataItems(Uri.parse("wear://*$prefix"), DataClient.FILTER_PREFIX)
                .addOnSuccessListener { buffer ->
                    val pending =
                        try {
                            buffer
                                .mapNotNull { item ->
                                    val json = sensorItemToJson(item) ?: return@mapNotNull null
                                    sensorItemSeq(item) to json
                                }.sortedBy { it.first }
                        } finally {
                            buffer.release()
                        }
                    if (pending.isEmpty()) return@addOnSuccessListener
                    Log.d("Widyu", "Replaying ${pending.size} pending sensor items under $prefix")
                    pending.forEach { (_, json) -> sendSensorBatch(json) }
                }.addOnFailureListener { Log.w("Widyu", "Failed to read pending sensor items", it) }
        }
    }

    /** 서버가 판정을 내린 항목을 지운다. 경로 규칙(`<prefix><session_id>/<seq>`)은 워치가 정한 것이다. */
    private fun consumeSensorItem(call: MethodCall) {
        val context = applicationContext ?: return
        val prefix =
            when (call.argument<String>("stream")) {
                IMU_STREAM -> IMU_BATCH_PREFIX
                HR_STREAM -> HR_BATCH_PREFIX
                DROPPED_STREAM -> if (call.argument<String>(DROPPED_STREAM_KEY) == HR_STREAM) HR_DROPPED_PREFIX else IMU_DROPPED_PREFIX
                else -> return
            }
        val sessionId = call.argument<String>("session_id") ?: return
        val seq = call.argument<Number>("seq")?.toLong() ?: return
        Wearable
            .getDataClient(context)
            .deleteDataItems(Uri.parse("wear://*$prefix$sessionId/$seq"))
            .addOnFailureListener { Log.w("Widyu", "Failed to consume sensor item", it) }
    }

    /** 워치 이벤트는 `/device_event/<event_id>` 하나씩이다. */
    private fun consumeDeviceEvent(call: MethodCall) {
        val context = applicationContext ?: return
        val eventId = call.argument<String>("event_id") ?: return
        Wearable
            .getDataClient(context)
            .deleteDataItems(Uri.parse("wear://*$DEVICE_EVENT_PREFIX$eventId"))
            .addOnFailureListener { Log.w("Widyu", "Failed to consume device event", it) }
    }

    /** 기본 네트워크 종류(`wifi`·`mobile`·`none`, 그 밖은 `other`)를 구독 즉시 한 번, 이후 바뀔 때마다 흘린다. 같은 값이 반복될 수 있어 Flutter 가 거른다. */
    private fun registerNetworkCallback(sink: EventChannel.EventSink) {
        val context = applicationContext ?: return
        unregisterNetworkCallback()
        val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val mainHandler = Handler(Looper.getMainLooper())
        // 콜백은 시스템 스레드에서 오지만 sink 는 메인 스레드에서만 쓸 수 있다.
        val emit = { type: String -> mainHandler.post { sink.success(type) } }
        val callback =
            object : ConnectivityManager.NetworkCallback() {
                override fun onCapabilitiesChanged(
                    network: Network,
                    capabilities: NetworkCapabilities,
                ) {
                    emit(networkType(capabilities))
                }

                override fun onLost(network: Network) {
                    emit(NETWORK_NONE)
                }
            }
        manager.registerDefaultNetworkCallback(callback)
        // 등록 뒤에 읽어야 그 사이의 끊김을 놓치지 않는다. 네트워크가 없으면 콜백이 오지 않으므로 이 값이 기준값이 된다.
        emit(networkType(manager.getNetworkCapabilities(manager.activeNetwork)))
        networkCallback = callback
    }

    private fun unregisterNetworkCallback() {
        val callback = networkCallback ?: return
        networkCallback = null
        val context = applicationContext ?: return
        runCatching { (context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).unregisterNetworkCallback(callback) }
    }

    private fun networkType(capabilities: NetworkCapabilities?): String =
        when {
            capabilities == null -> NETWORK_NONE
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "mobile"
            else -> "other"
        }

    /** 하트비트 `phone{}` 중 Flutter 가 직접 읽을 수 없는 값. */
    private fun phoneStatus(): Map<String, Any?> {
        val context = applicationContext ?: return emptyMap()
        val battery = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val activity = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return mapOf(
            "battery_pct" to battery.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY),
            "charging" to battery.isCharging,
            "os" to "android/${Build.VERSION.RELEASE}",
            "background_restricted" to
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) activity.isBackgroundRestricted else null,
        )
    }

    /** 키 이름은 워치와의 계약이므로 바꾸지 않는다. 늦게 반영되면 의미가 없어 setUrgent() 로 보낸다. */
    private fun putSensorConfig(call: MethodCall) {
        val context = applicationContext ?: return
        val request =
            PutDataMapRequest.create(IMU_CONFIG_PATH).apply {
                dataMap.putString("collection_mode", call.argument<String>("collection_mode").orEmpty())
                dataMap.putString("gyro_mode", call.argument<String>("gyro_mode").orEmpty())
                dataMap.putInt("acc_hz", call.argument<Int>("acc_hz") ?: 0)
                dataMap.putInt("batch_sec", call.argument<Int>("batch_sec") ?: 0)
                dataMap.putFloat("impact_g", (call.argument<Double>("impact_g") ?: 0.0).toFloat())
                dataMap.putInt("backfill_pre_sec", call.argument<Int>("backfill_pre_sec") ?: 0)
                dataMap.putInt("backfill_post_sec", call.argument<Int>("backfill_post_sec") ?: 0)
                dataMap.putBoolean("baro_enabled", call.argument<Boolean>("baro_enabled") ?: true)
                dataMap.putInt("baro_hz", call.argument<Int>("baro_hz") ?: 10)
                dataMap.putLong("updated_at_ms", System.currentTimeMillis())
            }
        Wearable
            .getDataClient(context)
            .putDataItem(request.asPutDataRequest().setUrgent())
            .addOnFailureListener { Log.w("Widyu", "Failed to put IMU config", it) }
    }

    private fun sendHeartRateStatus(status: String) {
        nodeClient.connectedNodes.addOnSuccessListener { nodes ->
            if (nodes.isEmpty()) return@addOnSuccessListener
            nodes.forEach { node ->
                messageClient
                    .sendMessage(node.id, HEART_RATE_STATUS_PATH, status.toByteArray())
                    .addOnFailureListener { Log.i("Widyu", "Error in sendHeartRateStatus", it) }
            }
        }
    }

    companion object {
        private const val HEART_RATE_CHANNEL = "com.widucorp.widu/heart_rate"
        private const val SENSOR_BATCH_CHANNEL = "com.widucorp.widu/sensor_batch"
        private const val HEART_RATE_STATUS_CHANNEL = "com.widucorp.widu/heart_rate_status"
        private const val HEART_RATE_KEY = "heartRate"
        private const val TIMESTAMP_KEY = "timestamp"
        private const val HEART_RATE_STATUS_KEY = "heartRateStatus"
        private const val HEART_RATE_STATUS_PATH = "/heart_rate_status"
        private const val SENSOR_CONFIG_CHANNEL = "com.widucorp.widu/sensor_config"
        private const val SENSOR_BATCH_ACK_CHANNEL = "com.widucorp.widu/sensor_batch_ack"
        private const val DEVICE_STATUS_CHANNEL = "com.widucorp.widu/device_status"
        private const val NETWORK_TYPE_CHANNEL = "com.widucorp.widu/network_type"
        private const val NETWORK_NONE = "none"
        private const val IMU_STREAM = "imu_watch"
        private const val HR_STREAM = "hr"
        private const val DROPPED_STREAM = "dropped"
        private const val IMU_CONFIG_PATH = "/imu/config"
        private const val WATCH_INFO_PATH = "/watch/info"
        private const val DEVICE_ID_KEY = "device_id"
        private const val APP_VER_KEY = "app_ver"
        private const val APP_BUILD_KEY = "app_build"
        private const val IMU_PREFIX = "/imu/"
        private const val IMU_BATCH_PREFIX = "/imu/batch/"
        private const val IMU_DROPPED_PREFIX = "/imu/dropped/"
        private const val HR_BATCH_PREFIX = "/hr/batch/"
        private const val HR_DROPPED_PREFIX = "/hr/dropped/"
        private const val DEVICE_EVENT_PREFIX = "/device_event/"
        private val SENSOR_PREFIXES = listOf(IMU_PREFIX, "/hr/", DEVICE_EVENT_PREFIX)
        private const val SEQ_KEY = "seq"
        private const val BODY_KEY = "body"
        private const val SESSION_ID_KEY = "session_id"
        private const val DROPPED_STREAM_KEY = "dropped_stream"
        private const val FROM_SEQ_KEY = "from_seq"
        private const val TO_SEQ_KEY = "to_seq"
        private const val REASON_KEY = "reason"
        private const val TS_MS_KEY = "ts_ms"

        // 워치는 정확도 없음과 SensorStatus.UNKNOWN 을 모두 UNKNOWN 으로 보낸다(서버 값 집합이 고정).
        // UNKNOWN 을 빼면 정확도를 주지 않는 기기는 늘 미착용으로 보이므로 둘 다 받는다.
        private val DISPLAY_ACCURACIES = setOf("HIGH", "MEDIUM", "UNKNOWN")

        // Data Layer 콜백 스레드에서 등록·해제되고 메인 스레드에서 순회된다.
        private val eventSinks = CopyOnWriteArraySet<EventChannel.EventSink>()
        private val sensorBatchSinks = CopyOnWriteArraySet<EventChannel.EventSink>()

        /**
         * 심박 배치에서 믿을 만한 마지막 샘플을 심박 채널로 흘린다. 없으면 흘리지 않는다.
         * 워치의 예전 `/heart_rate` 가 값을 보내던 조건(HIGH·MEDIUM·정확도 없음)에 SensorStatus.UNKNOWN 이 더해진다.
         */
        fun sendLatestHeartRate(json: String) {
            runCatching {
                val samples = JSONObject(json).getJSONArray("samples")
                val latest =
                    (0 until samples.length())
                        .map(samples::getJSONObject)
                        .lastOrNull { it.optString("accuracy") in DISPLAY_ACCURACIES } ?: return
                sendHeartRate(latest.getInt("bpm"), latest.getLong(TS_MS_KEY))
            }.onFailure { Log.w("HeartRatePlugin", "Malformed heart rate batch", it) }
        }

        private fun sendHeartRate(
            heartRate: Int,
            timestamp: Long,
        ) {
            Handler(Looper.getMainLooper()).post {
                val data =
                    mapOf(
                        HEART_RATE_KEY to heartRate,
                        TIMESTAMP_KEY to timestamp,
                    )
                eventSinks.forEach { sink ->
                    try {
                        sink.success(data)
                    } catch (e: Exception) {
                        eventSinks.remove(sink)
                        Log.e("HeartRatePlugin", "Error sending heart rate to sink", e)
                    }
                }
            }
        }

        /** 센서 배치 항목이 아니거나 body 가 없으면 null. 서비스와 재전달이 같은 변환을 쓰도록 한 곳에만 둔다. */
        fun sensorItemToJson(item: DataItem): String? {
            val path = item.uri.path.orEmpty()
            val dataMap = DataMapItem.fromDataItem(item).dataMap
            return when {
                path.startsWith(IMU_BATCH_PREFIX) || path.startsWith(HR_BATCH_PREFIX) ->
                    dataMap.getByteArray(BODY_KEY)?.let { String(it, StandardCharsets.UTF_8) }

                // 서버로 갈 원문은 event 안에 그대로 두고, 스트림 구분용 봉투만 씌운다.
                path.startsWith(DEVICE_EVENT_PREFIX) ->
                    // 깨진 본문은 null 로 돌려 호출자가 지우게 한다.
                    dataMap.getByteArray(BODY_KEY)?.let {
                        runCatching {
                            JSONObject()
                                .put("stream", "device_event")
                                .put("event", JSONObject(String(it, StandardCharsets.UTF_8)))
                                .toString()
                        }.getOrNull()
                    }

                // 서버 "버린 묶음" 기록 본문이다. 옛 워치는 dropped_stream 을 넣지 않아 경로로 채운다.
                path.startsWith(IMU_DROPPED_PREFIX) || path.startsWith(HR_DROPPED_PREFIX) ->
                    JSONObject()
                        .put("stream", DROPPED_STREAM)
                        .put(
                            DROPPED_STREAM_KEY,
                            dataMap.getString(DROPPED_STREAM_KEY)
                                ?: if (path.startsWith(HR_DROPPED_PREFIX)) HR_STREAM else IMU_STREAM,
                        ).put("session_id", dataMap.getString(SESSION_ID_KEY))
                        .put("from_seq", dataMap.getLong(FROM_SEQ_KEY))
                        .put("to_seq", dataMap.getLong(TO_SEQ_KEY))
                        .put("reason", dataMap.getString(REASON_KEY))
                        .put("ts_ms", dataMap.getLong(TS_MS_KEY))
                        .toString()

                else -> null
            }
        }

        /** dropped 항목에는 seq 가 없어 from_seq 로 대신 정렬한다. */
        private fun sensorItemSeq(item: DataItem): Long {
            val dataMap = DataMapItem.fromDataItem(item).dataMap
            return if (dataMap.containsKey(SEQ_KEY)) dataMap.getLong(SEQ_KEY) else dataMap.getLong(FROM_SEQ_KEY)
        }

        /** sink 가 없으면 false — 호출자는 DataItem 을 남겨 두어 엔진이 살아난 뒤 다시 읽게 한다. */
        fun sendSensorBatch(json: String): Boolean {
            if (sensorBatchSinks.isEmpty()) return false
            Handler(Looper.getMainLooper()).post {
                sensorBatchSinks.forEach { sink ->
                    try {
                        sink.success(json)
                    } catch (e: Exception) {
                        sensorBatchSinks.remove(sink)
                        Log.e("HeartRatePlugin", "Error sending sensor batch to sink", e)
                    }
                }
            }
            return true
        }
    }
}
