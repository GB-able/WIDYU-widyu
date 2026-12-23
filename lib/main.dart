import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ConsumerState, ConsumerStatefulWidget, ProviderScope;
import 'package:intl/date_symbol_data_local.dart';
import 'package:widyu/app/route/custom_router.dart';
import 'package:widyu/background_service.dart';
import 'package:widyu/core/analytics/analytics.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/core/log/log.dart';
import 'package:widyu/core/notification/local_notification_manager.dart';
import 'package:widyu/core/notification/push_background_handler.dart';
import 'package:widyu/core/notification/safety_push_manager.dart';
import 'package:widyu/core/ui/theme/theme.dart';
import 'package:widyu/core/util/app_service_controller.dart';
import 'package:widyu/firebase_options.dart';
import 'package:widyu/walk_background_service.dart';

void main() {
  runZonedGuarded(
    _bootstrap,
    (error, stack) {
      // onError는 바깥 zone에서 실행되어 print 차단이 적용되지 않지만, 로거는 release에서 꺼져 있다.
      WiduLog.global.e('zone', error: error, stackTrace: stack);
    },
    zoneSpecification: quietPrintInRelease,
  );
}

Future<void> _bootstrap() async {
  final WidgetsBinding widgetsBinding =
      WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  PaintingBinding.instance.imageCache.maximumSizeBytes = 300 << 20;

  // 초기화 단계 중 하나가 실패하더라도 나머지 단계와 runApp 은 반드시 수행한다.
  try {
    await dotenv.load();
  } catch (e, stack) {
    WiduLog.data.w('dotenv.load 실패', error: e, stackTrace: stack);
  }

  try {
    await Analytics.init();
  } catch (e, stack) {
    WiduLog.data.w('Amplitude 초기화 실패', error: e, stackTrace: stack);
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, stack) {
    WiduLog.data.w('Firebase 초기화 실패', error: e, stackTrace: stack);
  }

  try {
    await initializeService();
  } catch (e, stack) {
    WiduLog.bg.w('백그라운드 서비스 초기화 실패', error: e, stackTrace: stack);
  }

  try {
    await initializeWalkService();
  } catch (e, stack) {
    WiduLog.bg.w('걸음수 백그라운드 초기화 실패', error: e, stackTrace: stack);
  }

  try {
    await initializeDateFormatting('ko_KR');
  } catch (e, stack) {
    WiduLog.ui.w('날짜 포맷 초기화 실패', error: e, stackTrace: stack);
  }

  try {
    await initializeBackgroundPush();
    await LocalNotificationManager.initialize();
    SafetyPushManager.initialize();
  } catch (e, stack) {
    WiduLog.data.w('알림 초기화 실패', error: e, stackTrace: stack);
  }

  runApp(const ProviderScope(child: App()));
}

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> with WidgetsBindingObserver {
  late final AppServiceController _serviceController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _serviceController = ref.read(appServiceControllerProvider);
    unawaited(_serviceController.start());
    unawaited(_syncNotificationPermission());
  }

  /// 설정에서 알림을 껐다 켜는 것도 따라가도록 열 때마다 다시 확인한다.
  Future<void> _syncNotificationPermission() async {
    try {
      Analytics.setUserProperty(
        'notification_permission',
        await LocalNotificationManager.hasPermission(),
      );
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_serviceController.refresh());
      unawaited(_syncNotificationPermission());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '위듀',
      theme: MyTheme.myTheme,
      routerConfig: CustomRouter.router,
      locale: const Locale('ko', 'KR'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
