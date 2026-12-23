import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:widyu/app/route/app_route.dart';
import 'package:widyu/app/route/custom_router.dart';
import 'package:widyu/core/analytics/analytics.dart';
import 'package:widyu/core/log/log.dart';
import 'package:widyu/core/storage/app_preference.dart';
import 'package:widyu/core/storage/preference_key.dart';
import 'package:widyu/core/storage/secure_storage.dart';
import 'package:widyu/core/storage/storage_key.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _secureStorage = SecureStorage();
  final _appPreference = AppPreference();

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    final fromDeepLink = CustomRouter.consumeDeepLinkLaunch();

    try {
      String? accessToken;
      try {
        accessToken = await _secureStorage.storage
            .read(key: StorageKey.widyuAccessToken.name)
            .timeout(const Duration(seconds: 3), onTimeout: () => null);
      } catch (e, stack) {
        WiduLog.ui.w('토큰 읽기 실패, 온보딩으로 폴백', error: e, stackTrace: stack);
        accessToken = null;
      }

      // 토큰 만료로 백그라운드에서 지워졌을 수 있어, 토큰이 없으면 분석 사용자도 비운다.
      if (accessToken == null) await Analytics.clearUser();

      // 딥링크로 진입한 경우 온보딩을 건너뛰고 로그인 화면으로 보낸다.
      final nextPath = accessToken != null
          ? AppRoute.home.path
          : fromDeepLink
              ? AppRoute.login.path
              : AppRoute.onboarding.path;

      // 권한 안내 화면은 앱 최초 실행 시 1회만 노출한다.
      // 값이 없는 최초 실행은 [AppPreference] 의 기본값 false 로 내려와 안내가 뜨고,
      // 응답이 지연되는 경우에는 이미 안내를 본 사용자로 간주해 권한 화면을 건너뛴다.
      final permissionGuideShown = await _appPreference
          .getBool(PreferenceKey.permissionGuideShown)
          .timeout(const Duration(seconds: 3), onTimeout: () {
        WiduLog.ui.w('권한 안내 노출 여부 읽기 지연, 권한 화면 생략');
        return true;
      });

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;

      WiduLog.ui.i('스플래시 진입 경로 next=$nextPath '
          'permissionGuide=${!permissionGuideShown}');

      context.pushReplacement(
        permissionGuideShown
            ? nextPath
            : '${AppRoute.permission.path}?next=${Uri.encodeQueryComponent(nextPath)}',
      );
    } catch (e, stack) {
      WiduLog.ui.w('스플래시 초기화 실패', error: e, stackTrace: stack);
    } finally {
      FlutterNativeSplash.remove();
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox();
  }
}
