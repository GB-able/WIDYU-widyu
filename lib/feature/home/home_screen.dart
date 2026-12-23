import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:app_settings/app_settings.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:widyu/app/route/app_route.dart';
import 'package:widyu/core/analytics/analytics.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/core/model/heartRate/heart_rate_status.dart';
import 'package:widyu/core/model/home/medication_status.dart';
import 'package:widyu/core/ui/theme/colors.dart';
import 'package:widyu/core/ui/theme/typos.dart';
import 'package:widyu/core/ui/widget/bot_nav.dart';
import 'package:widyu/core/ui/widget/custom_network_image.dart';
import 'package:widyu/core/ui/widget/medication_reward_dialog.dart';
import 'package:widyu/core/ui/widget/network_guard.dart';
import 'package:widyu/core/ui/widget/ui_event_listener.dart';
import 'package:widyu/core/ui/widget/wave_pulse_effect.dart';
import 'package:widyu/core/ui/widget/widu_icon.dart';
import 'package:widyu/core/ui/widget/widyu_permission_dialog.dart';
import 'package:widyu/core/ui/widget/widyu_text_button.dart';
import 'package:widyu/core/util/medication_verification_launcher.dart';
import 'package:widyu/core/util/show_toast.dart';
import 'package:widyu/feature/home/home_ui_event.dart';
import 'package:widyu/feature/home/home_view_model.dart';
import 'package:widyu/feature/notification/notification_bell.dart';
import 'package:widyu/feature/permission/permission_ui_model.dart';
import 'package:widyu/gen/assets.gen.dart';

part 'widget/album_card.dart';
part 'widget/carousel_card_shell.dart';
part 'widget/carousel_indicator.dart';
part 'widget/carousel_menu.dart';
part 'widget/dose_countdown.dart';
part 'widget/health_schedule_card.dart';
part 'widget/home_app_bar.dart';
part 'widget/home_greeting_view.dart';
part 'widget/home_skeleton.dart';
part 'widget/medication_card.dart';
part 'widget/mesh_gradient_background.dart';
part 'widget/notification_view.dart';
part 'widget/spring_bounce.dart';
part 'widget/walking_card.dart';
part 'widget/watch_data_view.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static String get _backgroundLocationNoticeDescription => Platform.isIOS
      ? '앱을 사용하지 않는 동안에 보호자에게 내 위치를\n공유하려면 설정>위치에서 \'항상\'으로 설정해 주세요.'
      : '앱을 사용하지 않는 동안에 보호자에게 내 위치를\n공유하려면 설정>권한에서 위치 권한을\n 항상 허용으로 설정해 주세요.';

  Future<void> _showBackgroundLocationNotice(
      BuildContext context, HomeViewModel viewModel) async {
    if (!_isCurrentRoute(context)) return;
    final openSettings = await WidyuPermissionDialog.show(
      context,
      description: _backgroundLocationNoticeDescription,
    );
    if (!openSettings || !context.mounted || !_isCurrentRoute(context)) return;
    await viewModel.openBackgroundLocationSettings();
  }

  Future<void> _openMedicationCamera(
      BuildContext context,
      HomeViewModel viewModel,
      int scheduleId,
      double? doseCount,
      DateTime? scheduledAt) async {
    final result = await openMedicationForSchedule(
        context, scheduleId, DateTime.now(),
        entry: 'home_card', doseCount: doseCount, scheduledAt: scheduledAt);
    if (result != null) viewModel.onMedicationVerified(result);
  }

  bool _isCurrentRoute(BuildContext context) =>
      GoRouter.of(context).state.matchedLocation == AppRoute.home.path;

  void _handleEvent(
      BuildContext context, HomeViewModel viewModel, HomeUiEvent event) {
    switch (event) {
      case LocationPermissionUnavailable():
        showToast('현재 위치 없이 길찾기를 열어요.');
      case LocationPermissionSettingsLaunchFailure():
        showToast('설정 화면을 열지 못해 현재 위치 없이 길찾기를 열어요.');
      case ShowBackgroundLocationNotice():
        unawaited(_showBackgroundLocationNotice(context, viewModel));
      case BackgroundLocationSettingsLaunchFailure():
        showToast('설정 화면을 열지 못했어요.');
      case HealthSchedulePlaceUnavailable():
        showToast('일정 장소 정보가 없어요.');
      case OpenKakaoMapFailure():
        showToast('카카오맵을 실행할 수 없어요.');
      case MarkNotificationAsReadFailure():
        showToast('알림을 읽음 처리하지 못했어요.');
      case FetchHeartRateFailure():
        showToast('심박수를 불러오지 못했어요.');
      case FetchNotificationFailure():
        showToast('알림 목록을 불러오지 못했어요.');
      case FetchUserFailure():
        showToast('사용자 정보를 불러오지 못했어요.');
      case FetchSeniorCardFailure():
        showToast('카드를 불러오지 못했어요.');
      case NavigateToMedicationCamera(
          :final scheduleId,
          :final doseCount,
          :final scheduledAt
        ):
        unawaited(_openMedicationCamera(
            context, viewModel, scheduleId, doseCount, scheduledAt));
      case MedicationScheduleUnavailable():
        showToast('복용 일정 정보를 불러오지 못했어요.');
      case RequestCameraPermissionFailure():
        showToast('카메라 권한이 필요해요.');
      case CameraPermissionSettingsGranted():
        showToast('카메라 권한이 허용되었어요. 다시 촬영해 주세요.');
      case CameraPermissionSettingsDenied():
        showToast('카메라 권한이 아직 필요해요.');
      case CameraPermissionSettingsLaunchFailure():
        showToast('설정 화면을 열지 못했어요.');
      case ShowMedicationReward(:final result):
        showDialog<void>(
          context: context,
          builder: (_) => MedicationRewardDialog(
            earnedPoint: result.earnedPoints,
            currentPoint: result.currentPoints,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(homeViewModelProvider.notifier);
    final uiState = ref.watch(homeViewModelProvider);
    final notification = uiState.notification;
    final isInitialLoading = uiState.isInitialLoading;

    return UiEventListener(
      stream: viewModel.uiEvent,
      onEvent: (event) => _handleEvent(context, viewModel, event),
      child: Scaffold(
        backgroundColor: isInitialLoading ? MyColor.white : MyColor.grey100,
        extendBodyBehindAppBar: true,
        appBar: const _HomeAppBar(),
        body: NetworkGuard(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final backgroundMinHeight = constraints.maxHeight -
                  _CarouselMenu.sheetHeightOf(context) +
                  _CarouselMenu.sheetRadius;

              return Stack(
                children: [
                  if (!isInitialLoading)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: backgroundMinHeight),
                        child: Assets.images.img375HomeBackground.image(
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: Scaffold.of(context).appBarMaxHeight!,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: isInitialLoading
                              ? const _HomeSkeleton()
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (notification == null)
                                      const SizedBox(height: 28)
                                    else ...[
                                      _NotificationView(
                                        id: notification.notificationId,
                                        icon: notification.icon,
                                        description: notification.description,
                                        onTap: viewModel.markNotificationAsRead,
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    _HomeGreetingView(
                                      isLoading: uiState.isUserLoading,
                                      name: uiState.name,
                                    ),
                                    const SizedBox(height: 26),
                                    _WatchDataView(
                                      isLoading: uiState.isHeartRateLoading,
                                      isWearing: uiState.isWearing,
                                      heartRate: uiState.heartRate,
                                      status: uiState.heartRateStatus,
                                      measuredAt: uiState.measuredAt,
                                      onHeartRateClick:
                                          viewModel.fetchHeartRate,
                                    ),
                                  ],
                                ),
                        ),
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: _CarouselMenu(
                              isInitialLoading: isInitialLoading,
                              isLoading: isInitialLoading ||
                                  uiState.isSeniorCardLoading,
                              hasGoal: uiState.hasGoal,
                              thumbanils: uiState.thumbnails,
                              medicationStatus: uiState.medicationStatus,
                              stepGoal: uiState.stepGoal,
                              hasHealthSchedule: uiState.hasHealthSchedule,
                              onCameraTap: () => viewModel.takeMedicationPhoto(
                                showPrompt: (type, mode) =>
                                    showPermissionRecoveryPrompt(
                                        context, type, mode),
                              ),
                              onRouteTap: () =>
                                  viewModel.openHealthScheduleRoute(
                                showPrompt: (type, mode) =>
                                    showPermissionRecoveryPrompt(
                                        context, type, mode),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
