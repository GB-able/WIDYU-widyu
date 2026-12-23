import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:widyu/core/data/repository/album/album_repository.dart';
import 'package:widyu/core/data/repository/album/album_repository_impl.dart';
import 'package:widyu/core/data/repository/auth/auth_repository.dart';
import 'package:widyu/core/data/repository/auth/auth_repository_impl.dart';
import 'package:widyu/core/data/repository/goal/goal_repository.dart';
import 'package:widyu/core/data/repository/goal/goal_repository_impl.dart';
import 'package:widyu/core/data/repository/goal/medication_repository.dart';
import 'package:widyu/core/data/repository/goal/medication_repository_impl.dart';
import 'package:widyu/core/data/repository/goal/walk_repository.dart';
import 'package:widyu/core/data/repository/goal/walk_repository_impl.dart';
import 'package:widyu/core/data/repository/heartRate/heart_rate_repository.dart';
import 'package:widyu/core/data/repository/heartRate/heart_rate_repository_impl.dart';
import 'package:widyu/core/data/repository/home/home_repository.dart';
import 'package:widyu/core/data/repository/home/home_repository_impl.dart';
import 'package:widyu/core/data/repository/incident/incident_repository.dart';
import 'package:widyu/core/data/repository/incident/incident_repository_impl.dart';
import 'package:widyu/core/data/repository/location/location_repository.dart';
import 'package:widyu/core/data/repository/location/location_repository_impl.dart';
import 'package:widyu/core/data/repository/myPage/my_page_repository.dart';
import 'package:widyu/core/data/repository/myPage/my_page_repository_impl.dart';
import 'package:widyu/core/data/repository/notification/notification_repository.dart';
import 'package:widyu/core/data/repository/notification/notification_repository_impl.dart';
import 'package:widyu/core/data/repository/point/point_repository.dart';
import 'package:widyu/core/data/repository/point/point_repository_impl.dart';
import 'package:widyu/core/data/repository/user/user_repository.dart';
import 'package:widyu/core/data/repository/user/user_repository_impl.dart';
import 'package:widyu/core/data/source/album/album_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/auth/auth_local_data_source_impl.dart';
import 'package:widyu/core/data/source/auth/auth_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/device/device_local_data_source_impl.dart';
import 'package:widyu/core/data/source/goal/goal_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/goal/medication_alarm_local_data_source_impl.dart';
import 'package:widyu/core/data/source/goal/medication_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/goal/walk_local_data_source.dart';
import 'package:widyu/core/data/source/goal/walk_local_data_source_impl.dart';
import 'package:widyu/core/data/source/goal/walk_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/heartRate/heart_rate_local_data_source_impl.dart';
import 'package:widyu/core/data/source/heartRate/heart_rate_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/home/home_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/incident/incident_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/location/location_local_data_source_impl.dart';
import 'package:widyu/core/data/source/location/location_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/myPage/my_page_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/notification/notification_remote_data_source_impl.dart';
import 'package:widyu/core/data/source/point/point_remote_data_source_impl.dart';
import 'package:widyu/core/model/permission/permission_type.dart';
import 'package:widyu/core/network/api_client.dart';
import 'package:widyu/core/network/socket_client.dart';
import 'package:widyu/core/network/token_manager.dart';
import 'package:widyu/core/notification/fcm_token_service.dart';
import 'package:widyu/core/notification/medication_push_manager.dart';
import 'package:widyu/core/util/app_service_controller.dart';
import 'package:widyu/core/util/background_location_notice_controller.dart';
import 'package:widyu/core/util/kakao_map_launcher.dart';
import 'package:widyu/core/util/permission_manager.dart';
import 'package:widyu/core/util/permission_recovery_controller.dart';
import 'package:widyu/core/util/refresh_signals.dart';
import 'package:widyu/core/util/walk_tracker.dart';

part 'providers.g.dart';

// 앱 수명: 앱이 실행되는 동안 인스턴스 하나를 유지한다.
// DataSource는 Repository 안에서 바로 만든다. (ApiClient·SocketClient는 싱글톤)

@Riverpod(keepAlive: true)
AppServiceController appServiceController(Ref ref) {
  final controller = AppServiceController(hasToken: TokenManager().hasToken);
  ref.onDispose(controller.dispose);
  return controller;
}

@Riverpod(keepAlive: true)
BackgroundLocationNoticeController backgroundLocationNoticeController(
  Ref ref,
) {
  final controller = BackgroundLocationNoticeController();
  ref.onDispose(controller.dispose);
  return controller;
}

@Riverpod(keepAlive: true)
KakaoMapRouteOpener kakaoMapRouteOpener(Ref ref) => KakaoMapLauncher.openRoute;

/// OS 기준 네트워크 연결 여부. 와이파이·셀룰러 등 아무 연결도 없을 때만 false.
@Riverpod(keepAlive: true)
Stream<bool> isOnline(Ref ref) async* {
  final connectivity = Connectivity();
  // iOS는 백그라운드에서 바뀐 연결을 알려주지 않으므로 다시 화면에 나올 때 새로 확인한다.
  final listener = AppLifecycleListener(onShow: ref.invalidateSelf);
  ref.onDispose(listener.dispose);
  bool online(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
  yield online(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(online);
}

@Riverpod(keepAlive: true)
RefreshSignals refreshSignals(Ref ref) {
  final resumes = StreamController<void>.broadcast();
  // onResume은 알림창·권한 팝업에서 돌아와도 불리므로, 백그라운드에서 돌아올 때만 불리는 onShow를 쓴다.
  final listener = AppLifecycleListener(onShow: () => resumes.add(null));
  // 끊겼다가 다시 연결되면 끊긴 동안 실패한 조회를 다시 한다.
  ref.listen(isOnlineProvider, (previous, next) {
    if (previous?.value == false && next.value == true) resumes.add(null);
  });
  ref.onDispose(() {
    listener.dispose();
    unawaited(resumes.close());
  });
  return RefreshSignals(
    messages: Firebase.apps.isEmpty
        ? const Stream.empty()
        : FirebaseMessaging.onMessage,
    resumes: resumes.stream,
  );
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => AuthRepositoryImpl(
      remoteDatasource: AuthRemoteDataSourceImpl(apiClient: ApiClient()),
      localDataSource: AuthLocalDataSourceImpl(tokenManager: TokenManager()),
    );

@Riverpod(keepAlive: true)
GoalRepository goalRepository(Ref ref) => GoalRepositoryImpl(
      goalRemoteDataSource: GoalRemoteDataSourceImpl(apiClient: ApiClient()),
    );

@Riverpod(keepAlive: true)
MedicationRepository medicationRepository(Ref ref) => MedicationRepositoryImpl(
      localDataSource: MedicationAlarmLocalDataSourceImpl(),
      remoteDataSource: MedicationRemoteDataSourceImpl(apiClient: ApiClient()),
      currentMember: MedicationPushManager.authenticatedMember,
    );

@Riverpod(keepAlive: true)
PermissionRecoveryController alarmPermissionRecoveryController(Ref ref) {
  final repository = ref.watch(medicationRepositoryProvider);

  Future<PermissionRequestResult> status(PermissionType type) async {
    final current = await PermissionManager.status(type);
    if (type != PermissionType.notification ||
        current != PermissionRequestResult.granted) {
      return current;
    }
    final capabilities = await repository.alarmCapabilities();
    return capabilities['notifications'] == false
        ? PermissionRequestResult.permanentlyDenied
        : current;
  }

  final controller = PermissionRecoveryController(
    statusReader: status,
    rationaleReader: (_) async => true,
    settingsRechecker: (type, settings) =>
        PermissionManager.openSettingsAndRecheck(
      type,
      settings,
      isGrantedReader: (type) async =>
          await status(type) == PermissionRequestResult.granted,
    ),
  );
  ref.onDispose(controller.dispose);
  return controller;
}

@Riverpod(keepAlive: true)
HeartRateRepository heartRateRepository(Ref ref) => HeartRateRepositoryImpl(
      localDataSource: HeartRateLocalDataSourceImpl(),
      remoteDataSource: HeartRateRemoteDataSourceImpl(apiClient: ApiClient()),
    );

@Riverpod(keepAlive: true)
HomeRepository homeRepository(Ref ref) => HomeRepositoryImpl(
      remoteDataSource: HomeRemoteDataSourceImpl(apiClient: ApiClient()),
    );

@Riverpod(keepAlive: true)
IncidentRepository incidentRepository(Ref ref) => IncidentRepositoryImpl(
      remoteDataSource: IncidentRemoteDataSourceImpl(apiClient: ApiClient()),
    );

@Riverpod(keepAlive: true)
LocationRepository locationRepository(Ref ref) => LocationRepositoryImpl(
      localDataSource: LocationLocalDataSourceImpl(),
      remoteDataSource:
          LocationRemoteDataSourceImpl(socketClient: SocketClient()),
      authLocalDataSource:
          AuthLocalDataSourceImpl(tokenManager: TokenManager()),
      deviceLocalDataSource: DeviceLocalDataSourceImpl(),
    );

@Riverpod(keepAlive: true)
MyPageRepository myPageRepository(Ref ref) => MyPageRepositoryImpl(
      remoteDataSource: MyPageRemoteDataSourceImpl(apiClient: ApiClient()),
    );

/// 걸음 데이터베이스·Health 설정을 세션이 바뀌어도 다시 하지 않도록 앱 수명으로 둔다.
@Riverpod(keepAlive: true)
WalkLocalDataSource walkLocalDataSource(Ref ref) => WalkLocalDataSourceImpl();

// 세션 수명: UserSessionScope(로그인 후 셸)가 붙잡고 있는 동안만 유지하고,
// 셸이 내려가면(로그아웃) 폐기된다.

@riverpod
FcmTokenService fcmTokenService(Ref ref) {
  final service = FcmTokenService(
    repository: ref.watch(notificationRepositoryProvider),
    tokenManager: TokenManager(),
  )..start();
  ref.onDispose(service.dispose);
  return service;
}

@riverpod
PointRepository pointRepository(Ref ref) {
  final repository = PointRepositoryImpl(
    remoteDataSource: PointRemoteDataSourceImpl(apiClient: ApiClient()),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

@riverpod
NotificationRepository notificationRepository(Ref ref) {
  final repository = NotificationRepositoryImpl(
    remoteDataSource: NotificationRemoteDataSourceImpl(apiClient: ApiClient()),
    signals: ref.watch(refreshSignalsProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

@riverpod
UserRepository userRepository(Ref ref) {
  final repository = UserRepositoryImpl(
    remoteDataSource: MyPageRemoteDataSourceImpl(apiClient: ApiClient()),
    tokenManager: TokenManager(),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

@riverpod
WalkRepository walkRepository(Ref ref) {
  final repository = WalkRepositoryImpl(
    localDataSource: ref.watch(walkLocalDataSourceProvider),
    remoteDataSource: WalkRemoteDataSourceImpl(apiClient: ApiClient()),
    tokenManager: TokenManager(),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

@riverpod
WalkTracker walkTracker(Ref ref) {
  final tracker = WalkTracker(
    repository: ref.watch(walkRepositoryProvider),
    pointRepository: ref.watch(pointRepositoryProvider),
    tokenManager: TokenManager(),
  )..start();
  ref.onDispose(tracker.dispose);
  return tracker;
}

@riverpod
class TodaySteps extends _$TodaySteps {
  @override
  int build() {
    final repository = ref.watch(walkRepositoryProvider);
    final subscription = repository.todaySteps
        .throttleTime(const Duration(seconds: 1), trailing: true)
        .listen((steps) => state = steps);
    ref.onDispose(subscription.cancel);
    return repository.currentTodaySteps;
  }
}

@riverpod
AlbumRepository albumRepository(Ref ref) {
  final repository = AlbumRepositoryImpl(
    remoteDataSource: AlbumRemoteDataSourceImpl(apiClient: ApiClient()),
    pointRepository: ref.watch(pointRepositoryProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

// 화면 수명: 이 자원을 쓰는 ViewModel이 build()에서 watch로 붙잡고, 함께 폐기된다.
// 여러 화면이 동시에 watch하면 인스턴스를 공유하므로, 다른 화면에서 쓸 때는 provider를 따로 둔다.

@riverpod
PermissionRecoveryController permissionRecoveryController(Ref ref) {
  final controller = PermissionRecoveryController();
  ref.onDispose(controller.dispose);
  return controller;
}

@riverpod
PermissionRecoveryController homePermissionRecoveryController(Ref ref) {
  final controller = PermissionRecoveryController();
  ref.onDispose(controller.dispose);
  return controller;
}
