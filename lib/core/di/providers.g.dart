// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appServiceController)
final appServiceControllerProvider = AppServiceControllerProvider._();

final class AppServiceControllerProvider extends $FunctionalProvider<
    AppServiceController,
    AppServiceController,
    AppServiceController> with $Provider<AppServiceController> {
  AppServiceControllerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'appServiceControllerProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$appServiceControllerHash();

  @$internal
  @override
  $ProviderElement<AppServiceController> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppServiceController create(Ref ref) {
    return appServiceController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppServiceController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppServiceController>(value),
    );
  }
}

String _$appServiceControllerHash() =>
    r'46a9ba4dc2e1ef52b8af033a96d4b7a374130bbe';

@ProviderFor(backgroundLocationNoticeController)
final backgroundLocationNoticeControllerProvider =
    BackgroundLocationNoticeControllerProvider._();

final class BackgroundLocationNoticeControllerProvider
    extends $FunctionalProvider<BackgroundLocationNoticeController,
        BackgroundLocationNoticeController, BackgroundLocationNoticeController>
    with $Provider<BackgroundLocationNoticeController> {
  BackgroundLocationNoticeControllerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'backgroundLocationNoticeControllerProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() =>
      _$backgroundLocationNoticeControllerHash();

  @$internal
  @override
  $ProviderElement<BackgroundLocationNoticeController> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackgroundLocationNoticeController create(Ref ref) {
    return backgroundLocationNoticeController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundLocationNoticeController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<BackgroundLocationNoticeController>(value),
    );
  }
}

String _$backgroundLocationNoticeControllerHash() =>
    r'841a68c48ab383d58ad41f116d9caac8f1b6839a';

@ProviderFor(kakaoMapRouteOpener)
final kakaoMapRouteOpenerProvider = KakaoMapRouteOpenerProvider._();

final class KakaoMapRouteOpenerProvider extends $FunctionalProvider<
    KakaoMapRouteOpener,
    KakaoMapRouteOpener,
    KakaoMapRouteOpener> with $Provider<KakaoMapRouteOpener> {
  KakaoMapRouteOpenerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'kakaoMapRouteOpenerProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$kakaoMapRouteOpenerHash();

  @$internal
  @override
  $ProviderElement<KakaoMapRouteOpener> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KakaoMapRouteOpener create(Ref ref) {
    return kakaoMapRouteOpener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KakaoMapRouteOpener value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KakaoMapRouteOpener>(value),
    );
  }
}

String _$kakaoMapRouteOpenerHash() =>
    r'8e8672b68aa8ce2fd691cb85b9af8fe8748552b6';

/// OS 기준 네트워크 연결 여부. 와이파이·셀룰러 등 아무 연결도 없을 때만 false.

@ProviderFor(isOnline)
final isOnlineProvider = IsOnlineProvider._();

/// OS 기준 네트워크 연결 여부. 와이파이·셀룰러 등 아무 연결도 없을 때만 false.

final class IsOnlineProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// OS 기준 네트워크 연결 여부. 와이파이·셀룰러 등 아무 연결도 없을 때만 false.
  IsOnlineProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'isOnlineProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$isOnlineHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return isOnline(ref);
  }
}

String _$isOnlineHash() => r'335f2b8c47b08c97f2d521e389e0d0468fce29c4';

@ProviderFor(refreshSignals)
final refreshSignalsProvider = RefreshSignalsProvider._();

final class RefreshSignalsProvider
    extends $FunctionalProvider<RefreshSignals, RefreshSignals, RefreshSignals>
    with $Provider<RefreshSignals> {
  RefreshSignalsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'refreshSignalsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$refreshSignalsHash();

  @$internal
  @override
  $ProviderElement<RefreshSignals> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RefreshSignals create(Ref ref) {
    return refreshSignals(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RefreshSignals value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RefreshSignals>(value),
    );
  }
}

String _$refreshSignalsHash() => r'6046e54de3e9dc591a3c0632b58763ead72b50dc';

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  AuthRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'authRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'1473b8d1f11822bcfde30fb02faaee598351bdcb';

@ProviderFor(goalRepository)
final goalRepositoryProvider = GoalRepositoryProvider._();

final class GoalRepositoryProvider
    extends $FunctionalProvider<GoalRepository, GoalRepository, GoalRepository>
    with $Provider<GoalRepository> {
  GoalRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'goalRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$goalRepositoryHash();

  @$internal
  @override
  $ProviderElement<GoalRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoalRepository create(Ref ref) {
    return goalRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoalRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoalRepository>(value),
    );
  }
}

String _$goalRepositoryHash() => r'aa730034ce8444e0beff9953309155ab7e48bdc0';

@ProviderFor(medicationRepository)
final medicationRepositoryProvider = MedicationRepositoryProvider._();

final class MedicationRepositoryProvider extends $FunctionalProvider<
    MedicationRepository,
    MedicationRepository,
    MedicationRepository> with $Provider<MedicationRepository> {
  MedicationRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'medicationRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$medicationRepositoryHash();

  @$internal
  @override
  $ProviderElement<MedicationRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MedicationRepository create(Ref ref) {
    return medicationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MedicationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MedicationRepository>(value),
    );
  }
}

String _$medicationRepositoryHash() =>
    r'64404e5ab88347b6d28e9da4a47fca228eec184d';

@ProviderFor(alarmPermissionRecoveryController)
final alarmPermissionRecoveryControllerProvider =
    AlarmPermissionRecoveryControllerProvider._();

final class AlarmPermissionRecoveryControllerProvider
    extends $FunctionalProvider<PermissionRecoveryController,
        PermissionRecoveryController, PermissionRecoveryController>
    with $Provider<PermissionRecoveryController> {
  AlarmPermissionRecoveryControllerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'alarmPermissionRecoveryControllerProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() =>
      _$alarmPermissionRecoveryControllerHash();

  @$internal
  @override
  $ProviderElement<PermissionRecoveryController> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PermissionRecoveryController create(Ref ref) {
    return alarmPermissionRecoveryController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionRecoveryController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionRecoveryController>(value),
    );
  }
}

String _$alarmPermissionRecoveryControllerHash() =>
    r'df71fc1ab2d3d6b650d0a872e86f331d938e7549';

@ProviderFor(heartRateRepository)
final heartRateRepositoryProvider = HeartRateRepositoryProvider._();

final class HeartRateRepositoryProvider extends $FunctionalProvider<
    HeartRateRepository,
    HeartRateRepository,
    HeartRateRepository> with $Provider<HeartRateRepository> {
  HeartRateRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'heartRateRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$heartRateRepositoryHash();

  @$internal
  @override
  $ProviderElement<HeartRateRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HeartRateRepository create(Ref ref) {
    return heartRateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HeartRateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HeartRateRepository>(value),
    );
  }
}

String _$heartRateRepositoryHash() =>
    r'e01b9c4dec8cd079864005f492039d7473c4d0fb';

@ProviderFor(homeRepository)
final homeRepositoryProvider = HomeRepositoryProvider._();

final class HomeRepositoryProvider
    extends $FunctionalProvider<HomeRepository, HomeRepository, HomeRepository>
    with $Provider<HomeRepository> {
  HomeRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'homeRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$homeRepositoryHash();

  @$internal
  @override
  $ProviderElement<HomeRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HomeRepository create(Ref ref) {
    return homeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeRepository>(value),
    );
  }
}

String _$homeRepositoryHash() => r'1a9beb4f05379e10f2e02f411eaf65a05f5e98a4';

@ProviderFor(incidentRepository)
final incidentRepositoryProvider = IncidentRepositoryProvider._();

final class IncidentRepositoryProvider extends $FunctionalProvider<
    IncidentRepository,
    IncidentRepository,
    IncidentRepository> with $Provider<IncidentRepository> {
  IncidentRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'incidentRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$incidentRepositoryHash();

  @$internal
  @override
  $ProviderElement<IncidentRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  IncidentRepository create(Ref ref) {
    return incidentRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IncidentRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IncidentRepository>(value),
    );
  }
}

String _$incidentRepositoryHash() =>
    r'dbe6c129d7a9cae5d0800a958efb1fa9667500e2';

@ProviderFor(locationRepository)
final locationRepositoryProvider = LocationRepositoryProvider._();

final class LocationRepositoryProvider extends $FunctionalProvider<
    LocationRepository,
    LocationRepository,
    LocationRepository> with $Provider<LocationRepository> {
  LocationRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'locationRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$locationRepositoryHash();

  @$internal
  @override
  $ProviderElement<LocationRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocationRepository create(Ref ref) {
    return locationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocationRepository>(value),
    );
  }
}

String _$locationRepositoryHash() =>
    r'5e8793c863d568f3e0038066933ca764bf64f5ae';

@ProviderFor(myPageRepository)
final myPageRepositoryProvider = MyPageRepositoryProvider._();

final class MyPageRepositoryProvider extends $FunctionalProvider<
    MyPageRepository,
    MyPageRepository,
    MyPageRepository> with $Provider<MyPageRepository> {
  MyPageRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'myPageRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$myPageRepositoryHash();

  @$internal
  @override
  $ProviderElement<MyPageRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MyPageRepository create(Ref ref) {
    return myPageRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MyPageRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MyPageRepository>(value),
    );
  }
}

String _$myPageRepositoryHash() => r'1910e80d8cbee0798a544ac86c7ac52db86c5a5b';

/// 걸음 데이터베이스·Health 설정을 세션이 바뀌어도 다시 하지 않도록 앱 수명으로 둔다.

@ProviderFor(walkLocalDataSource)
final walkLocalDataSourceProvider = WalkLocalDataSourceProvider._();

/// 걸음 데이터베이스·Health 설정을 세션이 바뀌어도 다시 하지 않도록 앱 수명으로 둔다.

final class WalkLocalDataSourceProvider extends $FunctionalProvider<
    WalkLocalDataSource,
    WalkLocalDataSource,
    WalkLocalDataSource> with $Provider<WalkLocalDataSource> {
  /// 걸음 데이터베이스·Health 설정을 세션이 바뀌어도 다시 하지 않도록 앱 수명으로 둔다.
  WalkLocalDataSourceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'walkLocalDataSourceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$walkLocalDataSourceHash();

  @$internal
  @override
  $ProviderElement<WalkLocalDataSource> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WalkLocalDataSource create(Ref ref) {
    return walkLocalDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WalkLocalDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WalkLocalDataSource>(value),
    );
  }
}

String _$walkLocalDataSourceHash() =>
    r'e7b0fc825e725671c778f4477ad54917ebbb0ed0';

@ProviderFor(fcmTokenService)
final fcmTokenServiceProvider = FcmTokenServiceProvider._();

final class FcmTokenServiceProvider extends $FunctionalProvider<FcmTokenService,
    FcmTokenService, FcmTokenService> with $Provider<FcmTokenService> {
  FcmTokenServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'fcmTokenServiceProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$fcmTokenServiceHash();

  @$internal
  @override
  $ProviderElement<FcmTokenService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FcmTokenService create(Ref ref) {
    return fcmTokenService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FcmTokenService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FcmTokenService>(value),
    );
  }
}

String _$fcmTokenServiceHash() => r'5b72d9254f654fae64ca20ecbd491d384ca719f6';

@ProviderFor(pointRepository)
final pointRepositoryProvider = PointRepositoryProvider._();

final class PointRepositoryProvider extends $FunctionalProvider<PointRepository,
    PointRepository, PointRepository> with $Provider<PointRepository> {
  PointRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'pointRepositoryProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$pointRepositoryHash();

  @$internal
  @override
  $ProviderElement<PointRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PointRepository create(Ref ref) {
    return pointRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PointRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PointRepository>(value),
    );
  }
}

String _$pointRepositoryHash() => r'9611fb3a6463d798c96bfe675ec44adef3812bee';

@ProviderFor(notificationRepository)
final notificationRepositoryProvider = NotificationRepositoryProvider._();

final class NotificationRepositoryProvider extends $FunctionalProvider<
    NotificationRepository,
    NotificationRepository,
    NotificationRepository> with $Provider<NotificationRepository> {
  NotificationRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'notificationRepositoryProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$notificationRepositoryHash();

  @$internal
  @override
  $ProviderElement<NotificationRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NotificationRepository create(Ref ref) {
    return notificationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationRepository>(value),
    );
  }
}

String _$notificationRepositoryHash() =>
    r'243015f356e7715da3cfa345a7139c831f61851b';

@ProviderFor(userRepository)
final userRepositoryProvider = UserRepositoryProvider._();

final class UserRepositoryProvider
    extends $FunctionalProvider<UserRepository, UserRepository, UserRepository>
    with $Provider<UserRepository> {
  UserRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'userRepositoryProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$userRepositoryHash();

  @$internal
  @override
  $ProviderElement<UserRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UserRepository create(Ref ref) {
    return userRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UserRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UserRepository>(value),
    );
  }
}

String _$userRepositoryHash() => r'ea8f4337a12363081e4cffd69df1ef0f71a0b230';

@ProviderFor(walkRepository)
final walkRepositoryProvider = WalkRepositoryProvider._();

final class WalkRepositoryProvider
    extends $FunctionalProvider<WalkRepository, WalkRepository, WalkRepository>
    with $Provider<WalkRepository> {
  WalkRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'walkRepositoryProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$walkRepositoryHash();

  @$internal
  @override
  $ProviderElement<WalkRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WalkRepository create(Ref ref) {
    return walkRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WalkRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WalkRepository>(value),
    );
  }
}

String _$walkRepositoryHash() => r'1740d285e8a74dd39e054e50bb53ab2395286e36';

@ProviderFor(walkTracker)
final walkTrackerProvider = WalkTrackerProvider._();

final class WalkTrackerProvider
    extends $FunctionalProvider<WalkTracker, WalkTracker, WalkTracker>
    with $Provider<WalkTracker> {
  WalkTrackerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'walkTrackerProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$walkTrackerHash();

  @$internal
  @override
  $ProviderElement<WalkTracker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WalkTracker create(Ref ref) {
    return walkTracker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WalkTracker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WalkTracker>(value),
    );
  }
}

String _$walkTrackerHash() => r'69d04caa692ffa9f277ca16323eab7f2d2769a6d';

@ProviderFor(TodaySteps)
final todayStepsProvider = TodayStepsProvider._();

final class TodayStepsProvider extends $NotifierProvider<TodaySteps, int> {
  TodayStepsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'todayStepsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$todayStepsHash();

  @$internal
  @override
  TodaySteps create() => TodaySteps();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$todayStepsHash() => r'6fe007c7b01be5b680625bc152bf270f10b94eb3';

abstract class _$TodaySteps extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element = ref.element
        as $ClassProviderElement<AnyNotifier<int, int>, int, Object?, Object?>;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(albumRepository)
final albumRepositoryProvider = AlbumRepositoryProvider._();

final class AlbumRepositoryProvider extends $FunctionalProvider<AlbumRepository,
    AlbumRepository, AlbumRepository> with $Provider<AlbumRepository> {
  AlbumRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'albumRepositoryProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$albumRepositoryHash();

  @$internal
  @override
  $ProviderElement<AlbumRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AlbumRepository create(Ref ref) {
    return albumRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AlbumRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AlbumRepository>(value),
    );
  }
}

String _$albumRepositoryHash() => r'5f4c1b67c1953f6940c9a09c3018de2591c67e12';

@ProviderFor(permissionRecoveryController)
final permissionRecoveryControllerProvider =
    PermissionRecoveryControllerProvider._();

final class PermissionRecoveryControllerProvider extends $FunctionalProvider<
    PermissionRecoveryController,
    PermissionRecoveryController,
    PermissionRecoveryController> with $Provider<PermissionRecoveryController> {
  PermissionRecoveryControllerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'permissionRecoveryControllerProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$permissionRecoveryControllerHash();

  @$internal
  @override
  $ProviderElement<PermissionRecoveryController> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PermissionRecoveryController create(Ref ref) {
    return permissionRecoveryController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionRecoveryController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionRecoveryController>(value),
    );
  }
}

String _$permissionRecoveryControllerHash() =>
    r'95b76a7ad7df9a404cfbedda66c2d11fe6b7ec11';

@ProviderFor(homePermissionRecoveryController)
final homePermissionRecoveryControllerProvider =
    HomePermissionRecoveryControllerProvider._();

final class HomePermissionRecoveryControllerProvider
    extends $FunctionalProvider<PermissionRecoveryController,
        PermissionRecoveryController, PermissionRecoveryController>
    with $Provider<PermissionRecoveryController> {
  HomePermissionRecoveryControllerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'homePermissionRecoveryControllerProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$homePermissionRecoveryControllerHash();

  @$internal
  @override
  $ProviderElement<PermissionRecoveryController> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PermissionRecoveryController create(Ref ref) {
    return homePermissionRecoveryController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionRecoveryController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionRecoveryController>(value),
    );
  }
}

String _$homePermissionRecoveryControllerHash() =>
    r'13e4aa8131638574ba99af7aa85a0ab8de4b9fb5';
