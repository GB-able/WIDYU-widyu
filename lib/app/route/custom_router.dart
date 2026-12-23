import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:widyu/app/route/app_route.dart';
import 'package:widyu/app/route/custom_page.dart';
import 'package:widyu/app/route/extra/edit_post_extra.dart';
import 'package:widyu/app/route/notification_tap_listener.dart';
import 'package:widyu/app/route/safety_check_listener.dart';
import 'package:widyu/app/route/user_session_scope.dart';
import 'package:widyu/core/analytics/analytics.dart';
import 'package:widyu/core/log/log.dart';
import 'package:widyu/core/network/token_manager.dart';
import 'package:widyu/core/ui/widget/bot_nav.dart';
import 'package:widyu/core/ui/widget/tab_slide_container.dart';
import 'package:widyu/core/util/show_toast.dart';
import 'package:widyu/feature/album/album_screen.dart';
import 'package:widyu/feature/album/manage_post/manage_post_screen.dart';
import 'package:widyu/feature/album/post/post_screen.dart';
import 'package:widyu/feature/album/preview/photo_preview_screen.dart';
import 'package:widyu/feature/album/select_photo/select_photo_screen.dart';
import 'package:widyu/feature/auth/login_screen.dart';
import 'package:widyu/feature/auth/onboarding_screen.dart';
import 'package:widyu/feature/contact/contact_screen.dart';
import 'package:widyu/feature/goal/main/goal_screen.dart';
import 'package:widyu/feature/goal/medication/medication_session_scope.dart';
import 'package:widyu/feature/goal/monthly/monthly_goal_screen.dart';
import 'package:widyu/feature/home/home_screen.dart';
import 'package:widyu/feature/management/management_screen.dart';
import 'package:widyu/feature/medication_camera/medication_camera_screen.dart';
import 'package:widyu/feature/myPage/my_page_screen.dart';
import 'package:widyu/feature/notification/notification_screen.dart';
import 'package:widyu/feature/notification_setting/notification_setting_screen.dart';
import 'package:widyu/feature/permission/permission_screen.dart';
import 'package:widyu/feature/point/point_screen.dart';
import 'package:widyu/feature/profile/profile_screen.dart';
import 'package:widyu/feature/safety_check/safety_check_screen.dart';
import 'package:widyu/feature/splash_screen.dart';

class CustomRouter {
  static bool _initialRedirectHandled = false;

  static bool _launchedFromDeepLink = false;

  static DateTime? _lastBackPressedAt;

  static void _onBackAtTabRoot(bool didPop) {
    if (didPop) return;
    final now = DateTime.now();
    final last = _lastBackPressedAt;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      Fluttertoast.cancel(); // 종료 뒤에 토스트가 남지 않게 한다.
      SystemNavigator.pop();
      return;
    }
    _lastBackPressedAt = now;
    showToast('한 번 더 뒤로 가면 앱이 종료돼요.');
  }

  static bool consumeDeepLinkLaunch() {
    final launchedFromDeepLink = _launchedFromDeepLink;
    _launchedFromDeepLink = false;
    return launchedFromDeepLink;
  }

  static final router = GoRouter(
    initialLocation: AppRoute.splash.path,
    observers: Analytics.observers(),
    redirect: (context, state) async {
      if (!_initialRedirectHandled) {
        _initialRedirectHandled = true;
        if (state.uri.path != AppRoute.splash.path) {
          _launchedFromDeepLink = true;
          return AppRoute.splash.path;
        }
      }

      final isPublic = {
        AppRoute.splash.path,
        AppRoute.permission.path,
        AppRoute.onboarding.path,
        AppRoute.login.path,
      }.contains(state.uri.path);
      if (!isPublic && !await TokenManager().hasToken()) {
        await Analytics.clearUser();
        return AppRoute.onboarding.path;
      }
      return null;
    },
    onException: (context, state, router) {
      // 경로에 사용자 값이 섞일 수 있어 URI는 남기지 않는다.
      WiduLog.ui.w('unmatched_route');
      router.go(AppRoute.splash.path);
    },
    routes: [
      CustomGoRoute.fadeRoute(
        route: AppRoute.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      CustomGoRoute.fadeRoute(
        route: AppRoute.permission,
        builder: (context, state) => PermissionScreen(
          nextPath:
              state.uri.queryParameters['next'] ?? AppRoute.onboarding.path,
        ),
      ),
      CustomGoRoute.slideRoute(
        route: AppRoute.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      CustomGoRoute.slideRoute(
        route: AppRoute.login,
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        observers: Analytics.observers(),
        builder: (context, state, child) => UserSessionScope(
          child: SafetyCheckListener(
            child: NotificationTapListener(
              child: MedicationSessionScope(child: child),
            ),
          ),
        ),
        routes: [
          CustomGoRoute.closeRoute(
            route: AppRoute.medicationCamera,
            builder: (_, state) => state.extra is Map
                ? MedicationCameraScreen(
                    group: Map<String, dynamic>.from(state.extra as Map),
                  )
                : const Scaffold(
                    body: Center(child: Text('복용 정보를 확인할 수 없어요.')),
                  ),
          ),
          CustomGoRoute.fadeRoute(
            route: AppRoute.safetyCheck,
            builder: (_, state) => state.extra is String
                ? SafetyCheckScreen(incidentId: state.extra as String)
                : const Scaffold(body: Center(child: Text('확인 요청을 찾을 수 없어요.'))),
          ),
          StatefulShellRoute(
            navigatorContainerBuilder: (context, navigationShell, children) =>
                TabSlideContainer(
                  currentIndex: navigationShell.currentIndex,
                  onIndexChanged: (index) {
                    // 앨범 탭은 살아 있어 initState가 한 번뿐이라 탭이 보일 때마다 여기서 남긴다.
                    if (index == 2) Analytics.track('album_tab_viewed', taskNo: 5);
                  },
                  children: children,
                ),
            branches: [
              StatefulShellBranch(
                observers: Analytics.observers(),
                routes: [
                  CustomGoRoute.staticRoute(
                    route: AppRoute.home,
                    builder: (context, state) => const HomeScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                observers: Analytics.observers(),
                routes: [
                  CustomGoRoute.staticRoute(
                    route: AppRoute.goal,
                    builder: (context, state) => const GoalScreen(),
                  ),
                  // 하단 내비게이션을 유지하려고 목표 탭 안에 쌓는다.
                  CustomGoRoute.slideRoute(
                    route: AppRoute.monthlyGoal,
                    builder: (context, state) => const MonthlyGoalScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                observers: Analytics.observers(),
                routes: [
                  CustomGoRoute.staticRoute(
                    route: AppRoute.album,
                    builder: (context, state) => const AlbumScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                observers: Analytics.observers(),
                routes: [
                  CustomGoRoute.staticRoute(
                    route: AppRoute.my,
                    builder: (context, state) => const MyPageScreen(),
                  ),
                ],
              ),
            ],
            // 프로필·포인트처럼 탭 위에 쌓이는 화면이 들어오면 탭 화면이 함께 밀려난다.
            pageBuilder: (context, state, navigationShell) => SlidePage(
              key: state.pageKey,
              slideIn: false,
              // 탭 첫 화면에서 뒤로 가기를 한 번 누르면 안내만 하고, 2초 안에 다시 누르면 종료한다.
              // 탭 안에 쌓인 화면(월간 목표)은 안쪽 내비게이터가 먼저 pop하므로 여기까지 오지 않는다.
              child: PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) => _onBackAtTabRoot(didPop),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    navigationShell,
                    BotNav(navigationShell: navigationShell),
                  ],
                ),
              ),
            ),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.profile,
            builder: (_, __) => const ProfileScreen(),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.point,
            builder: (_, __) => const PointScreen(),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.contact,
            builder: (_, __) => const ContactScreen(),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.management,
            builder: (_, __) => const ManagementScreen(),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.notificationSetting,
            builder: (_, __) => const NotificationSettingScreen(),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.notification,
            builder: (_, __) => const NotificationScreen(),
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.post,
            builder: (_, state) {
              final query = state.uri.queryParameters;
              final postId = int.tryParse(query['postId'] ?? '');
              return postId != null
                  ? PostScreen(
                      postId: postId,
                      commentId: int.tryParse(query['commentId'] ?? ''),
                    )
                  : const Scaffold(body: Center(child: Text('게시물을 찾을 수 없어요.')));
            },
          ),
          // 두 화면이 같은 SelectPhotoViewModel을 watch해 상태를 공유하고, 둘 다 닫히면 함께 폐기된다.
          CustomGoRoute.closeShellRoute(
            // 시스템 뒤로 가기가 이 shell을 닫을 때만 취소로 남긴다.
            // 업로드 성공 뒤 popUntil은 강제로 닫으므로 여기를 거치지 않는다.
            // 미리보기가 열려 있으면 안쪽 navigator가 먼저 pop해 여기까지 오지 않는다.
            builder: (context, _, child) => PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) cancelPhotoUpload(context);
              },
              child: child,
            ),
            routes: [
              CustomGoRoute.staticRoute(
                route: AppRoute.selectPhoto,
                builder: (_, __) => const SelectPhotoScreen(),
              ),
              CustomGoRoute.slideRoute(
                route: AppRoute.photoPreview,
                builder: (_, state) =>
                    PhotoPreviewScreen(initialIndex: state.extra as int),
              ),
            ],
          ),
          CustomGoRoute.slideRoute(
            route: AppRoute.managePost,
            builder: (_, state) {
              final extra = state.extra;
              return extra is EditPostExtra
                  ? ManagePostScreen.modify(extra: extra)
                  : ManagePostScreen.create(
                      photos: (extra as List).cast<AssetEntity>(),
                    );
            },
          ),
        ],
      ),
    ],
  );
}
