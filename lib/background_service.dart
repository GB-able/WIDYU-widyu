import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:widu/core/data/repository/auth/auth_repository_impl.dart';
import 'package:widu/core/data/repository/device/device_event_repository.dart';
import 'package:widu/core/data/repository/device/device_event_repository_impl.dart';
import 'package:widu/core/data/repository/device/heartbeat_repository.dart';
import 'package:widu/core/data/repository/device/heartbeat_repository_impl.dart';
import 'package:widu/core/data/repository/heartRate/heart_rate_repository.dart';
import 'package:widu/core/data/repository/heartRate/heart_rate_repository_impl.dart';
import 'package:widu/core/data/repository/location/location_repository.dart';
import 'package:widu/core/data/repository/location/location_repository_impl.dart';
import 'package:widu/core/data/repository/sensor/sensor_batch_repository.dart';
import 'package:widu/core/data/repository/sensor/sensor_batch_repository_impl.dart';
import 'package:widu/core/data/repository/sensor/sensor_config_repository.dart';
import 'package:widu/core/data/repository/sensor/sensor_config_repository_impl.dart';
import 'package:widu/core/data/source/auth/auth_local_data_source_impl.dart';
import 'package:widu/core/data/source/auth/auth_remote_data_source_impl.dart';
import 'package:widu/core/data/source/device/device_event_remote_data_source_impl.dart';
import 'package:widu/core/data/source/device/device_local_data_source_impl.dart';
import 'package:widu/core/data/source/device/device_status_local_data_source_impl.dart';
import 'package:widu/core/data/source/device/heartbeat_remote_data_source_impl.dart';
import 'package:widu/core/data/source/heartRate/heart_rate_local_data_source_impl.dart';
import 'package:widu/core/data/source/heartRate/heart_rate_remote_data_source_impl.dart';
import 'package:widu/core/data/source/location/location_local_data_source_impl.dart';
import 'package:widu/core/data/source/location/location_remote_data_source_impl.dart';
import 'package:widu/core/data/source/sensor/sensor_batch_local_data_source.dart';
import 'package:widu/core/data/source/sensor/sensor_batch_local_data_source_impl.dart';
import 'package:widu/core/data/source/sensor/sensor_batch_remote_data_source_impl.dart';
import 'package:widu/core/data/source/sensor/sensor_config_local_data_source_impl.dart';
import 'package:widu/core/data/source/sensor/sensor_config_remote_data_source_impl.dart';
import 'package:widu/core/log/log.dart';
import 'package:widu/core/model/api/api_result.dart';
import 'package:widu/core/model/location/location_service_state.dart';
import 'package:widu/core/model/permission/permission_type.dart';
import 'package:widu/core/network/api_client.dart';
import 'package:widu/core/network/socket_client.dart';
import 'package:widu/core/network/token_manager.dart';
import 'package:widu/core/notification/rewear_reminder.dart';
import 'package:widu/core/util/location_service_manager.dart';
import 'package:widu/core/util/permission_manager.dart';
import 'package:widu/firebase_options.dart';

Future<void> initializeService({bool autoStartOnBoot = false}) async {
  final service = FlutterBackgroundService();
  // Android 14+는 위치 권한 없이 location 타입으로 startForeground 하면 SecurityException 이 나고,
  // 플러그인이 이를 삼켜 서비스가 foreground 가 되지 못한 채 종료된다.
  final foregroundServiceTypes = [
    if (await PermissionManager.isGranted(PermissionType.location))
      AndroidForegroundType.location,
    AndroidForegroundType.connectedDevice,
  ];

  await service.configure(
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      autoStartOnBoot: autoStartOnBoot,
      isForegroundMode: true,
      initialNotificationTitle: '알림',
      initialNotificationContent: '위듀에서 사용자의 위치와 심박수를 전송하고 있습니다.',
      foregroundServiceTypes: foregroundServiceTypes,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  return true;
}

({
  SocketClient socketClient,
  HeartRateRepository heartRateRepository,
  LocationRepository locationRepository,
  SensorBatchRepository sensorBatchRepository,
  SensorBatchLocalDataSource sensorBatchLocalDataSource,
  SensorConfigRepository sensorConfigRepository,
  DeviceEventRepository deviceEventRepository,
  HeartbeatRepository heartbeatRepository,
}) createDependencies() {
  final apiClient = ApiClient();
  final socketClient = SocketClient();
  // 워치 항목(센서 배치·기기 이벤트)이 한 EventChannel 로 오므로 저장소들이 같은 인스턴스를 나눠 쓴다.
  final sensorBatchLocalDataSource = SensorBatchLocalDataSourceImpl();
  final sensorBatchRepository = SensorBatchRepositoryImpl(
    localDataSource: sensorBatchLocalDataSource,
    remoteDataSource: SensorBatchRemoteDataSourceImpl(
      socketClient: socketClient,
      apiClient: apiClient,
    ),
  );
  final sensorConfigRepository = SensorConfigRepositoryImpl(
    remoteDataSource: SensorConfigRemoteDataSourceImpl(apiClient: apiClient),
    localDataSource: SensorConfigLocalDataSourceImpl(),
  );

  return (
    socketClient: socketClient,
    heartRateRepository: HeartRateRepositoryImpl(
      localDataSource: HeartRateLocalDataSourceImpl(),
      remoteDataSource: HeartRateRemoteDataSourceImpl(apiClient: apiClient),
    ),
    locationRepository: LocationRepositoryImpl(
      localDataSource: LocationLocalDataSourceImpl(),
      remoteDataSource:
          LocationRemoteDataSourceImpl(socketClient: socketClient),
      authLocalDataSource:
          AuthLocalDataSourceImpl(tokenManager: TokenManager()),
      deviceLocalDataSource: DeviceLocalDataSourceImpl(),
    ),
    sensorBatchRepository: sensorBatchRepository,
    sensorBatchLocalDataSource: sensorBatchLocalDataSource,
    sensorConfigRepository: sensorConfigRepository,
    deviceEventRepository: DeviceEventRepositoryImpl(
      localDataSource: sensorBatchLocalDataSource,
      remoteDataSource: DeviceEventRemoteDataSourceImpl(apiClient: apiClient),
      configs: sensorConfigRepository.configs,
      deviceLocalDataSource: DeviceLocalDataSourceImpl(),
      deviceStatusLocalDataSource: DeviceStatusLocalDataSourceImpl(),
      locationStates: () => LocationServiceManager.locationServiceState,
    ),
    heartbeatRepository: HeartbeatRepositoryImpl(
      configs: sensorConfigRepository.configs,
      sensorBatchLocalDataSource: sensorBatchLocalDataSource,
      deviceLocalDataSource: DeviceLocalDataSourceImpl(),
      deviceStatusLocalDataSource: DeviceStatusLocalDataSourceImpl(),
      remoteDataSource: HeartbeatRemoteDataSourceImpl(apiClient: apiClient),
      socketConnected: () => socketClient.isConnected,
      queueDepth: () => sensorBatchRepository.queueDepth,
    ),
  );
}

Future<void> connectSocket(SocketClient socketClient) async {
  final authRepository = AuthRepositoryImpl(
    remoteDatasource: AuthRemoteDataSourceImpl(apiClient: ApiClient()),
    localDataSource: AuthLocalDataSourceImpl(tokenManager: TokenManager()),
  );

  // WS 토큰은 30초·일회용이라 재연결마다 새로 받아야 한다. 소켓이 발급을 직접 호출한다.
  try {
    await socketClient.connect(tokenProvider: () async {
      try {
        final result = await authRepository.fetchSocketToken();
        return result is Success<String> ? result.data : null;
      } catch (e, stack) {
        WiduLog.bg.w('소켓 토큰 발급 실패', error: e, stackTrace: stack);
        return null;
      }
    });
  } catch (e, stack) {
    WiduLog.bg.w('소켓 연결 실패', error: e, stackTrace: stack);
  }
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) {
  // 서비스는 별도 isolate라 main의 zone이 적용되지 않으므로 여기서 다시 감싼다.
  runZonedGuarded(
    () => _onStart(service),
    (error, stack) {
      // onError는 바깥 zone에서 실행되어 print 차단이 적용되지 않으므로 release에서는 출력하지 않는다.
      if (kReleaseMode) {
        reportError(error, stack, reason: '[BG] zone');
      } else {
        WiduLog.bg.e('zone', error: error, stackTrace: stack);
      }
    },
    zoneSpecification: quietPrintInRelease,
  );
}

Future<void> _onStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  // 별도 isolate라 Crashlytics를 쓰려면 다시 초기화한다. 수집 토글은 main isolate 설정을 따른다.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
  try {
    await dotenv.load();
  } catch (e, stack) {
    WiduLog.bg.e('dotenv.load 실패', error: e, stackTrace: stack);
  }

  if (!await TokenManager().hasToken()) {
    WiduLog.bg.i('로그인 토큰이 없어 서비스 종료');
    try {
      if (service is AndroidServiceInstance) {
        await service.setAutoStartOnBootMode(false);
      }
    } catch (error, stack) {
      WiduLog.bg.w('초기 자동 시작 해제 실패', error: error, stackTrace: stack);
    }
    try {
      await service.stopSelf();
    } catch (error, stack) {
      WiduLog.bg.w('초기 종료 실패', error: error, stackTrace: stack);
    }
    return;
  }

  final (
    socketClient: socketClient,
    heartRateRepository: heartRateRepository,
    locationRepository: locationRepository,
    sensorBatchRepository: sensorBatchRepository,
    sensorBatchLocalDataSource: sensorBatchLocalDataSource,
    sensorConfigRepository: sensorConfigRepository,
    deviceEventRepository: deviceEventRepository,
    heartbeatRepository: heartbeatRepository,
  ) = createDependencies();

  unawaited(connectSocket(socketClient));
  final rewearReminder = RewearReminder();

  StreamSubscription<LocationServiceState>? locationServiceState;
  var isShuttingDown = false;
  Future<void> shutdown() async {
    if (isShuttingDown) return;
    isShuttingDown = true;
    WiduLog.bg.i('서비스 종료');
    try {
      if (service is AndroidServiceInstance) {
        await service.setAutoStartOnBootMode(false);
      }
    } catch (error, stack) {
      WiduLog.bg.w('자동 시작 해제 실패', error: error, stackTrace: stack);
    }
    try {
      await locationServiceState?.cancel();
      LocationServiceManager.stopMonitoring();
      rewearReminder.stop();
      heartRateRepository.stopObserveHeartRate();
      sensorBatchRepository.stopObserveSensorBatches();
      sensorConfigRepository.stop();
      deviceEventRepository.stop();
      heartbeatRepository.stop();
      locationRepository.stopLocationUpload();
      socketClient.disconnect();
      await service.stopSelf();
    } catch (error, stack) {
      WiduLog.bg.w('종료 실패', error: error, stackTrace: stack);
    }
  }

  LocationServiceManager.startMonitoring();
  locationServiceState =
      LocationServiceManager.locationServiceState.listen((state) {
    // 위치를 못 쓰더라도 심박수 전송은 계속해야 하므로 업로드만 끈다.
    if (state.isAvailable) {
      WiduLog.bg.i('위치 업로드 시작');
      locationRepository.startLocationUpload();
    } else {
      WiduLog.bg.i('위치 서비스를 쓸 수 없어 위치 업로드 중지');
      locationRepository.stopLocationUpload();
    }
  });

  rewearReminder.start(sensorBatchLocalDataSource.getSensorBatches());
  heartRateRepository.observeHeartRate();
  sensorBatchRepository.observeSensorBatches();
  // 첫 설정 조회 결과를 놓치지 않도록 설정 저장소보다 먼저 구독한다.
  deviceEventRepository.start();
  heartbeatRepository.start();
  sensorConfigRepository.start();
  WiduLog.bg.i('서비스 시작');

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('reconnectSocket').listen((_) => socketClient.reconnectNow());

  service.on('stopService').listen((event) async {
    await shutdown();
  });
}

Future<void> setAutoStartOnBoot(bool value) =>
    initializeService(autoStartOnBoot: value);

Future<void> _backgroundServiceQueue = Future.value();
bool _stopTimedOut = false;

Future<void> _enqueueBackgroundService(Future<void> Function() operation) {
  final next = _backgroundServiceQueue.then(
    (_) => operation(),
    onError: (_) => operation(),
  );
  _backgroundServiceQueue = next.catchError((Object error, StackTrace stack) {
    WiduLog.bg.w('서비스 제어 실패', error: error, stackTrace: stack);
  });
  return next;
}

Future<void> startBackgroundService() =>
    _enqueueBackgroundService(_startBackgroundService);

Future<void> _startBackgroundService() async {
  if (!await TokenManager().hasToken()) return;

  final service = FlutterBackgroundService();
  if (await service.isRunning()) {
    if (_stopTimedOut) {
      throw StateError('이전 백그라운드 서비스 종료를 아직 확인하지 못했습니다.');
    }
    // 앱 복귀 등으로 다시 불리면 서비스 isolate 의 끊긴 소켓을 바로 다시 붙인다(#185).
    service.invoke('reconnectSocket');
    return;
  }
  _stopTimedOut = false;
  if (!await service.startService()) {
    throw StateError('백그라운드 서비스를 시작하지 못했습니다.');
  }
}

Future<void> stopBackgroundService() =>
    _enqueueBackgroundService(_stopBackgroundService);

Future<void> _stopBackgroundService() async {
  final service = FlutterBackgroundService();
  if (!await service.isRunning()) {
    _stopTimedOut = false;
    return;
  }
  service.invoke('stopService');
  // stopService는 isolate에 이벤트만 전달한다. 빠른 off→on에서 이전 종료가
  // 다음 시작을 가로막지 않도록 짧게 종료를 확인하되 무한히 기다리지는 않는다.
  for (var attempt = 0; attempt < 10; attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!await service.isRunning()) {
      _stopTimedOut = false;
      return;
    }
  }
  _stopTimedOut = true;
  throw StateError('백그라운드 서비스 종료를 제한 시간 안에 확인하지 못했습니다.');
}
