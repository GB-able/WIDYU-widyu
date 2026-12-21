import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:widyu/core/analytics/analytics.dart';
import 'package:widyu/core/data/repository/goal/goal_repository.dart';
import 'package:widyu/core/data/repository/goal/walk_repository.dart';
import 'package:widyu/core/data/repository/location/location_repository.dart';
import 'package:widyu/core/data/repository/point/point_repository.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/core/model/api/api_result.dart';
import 'package:widyu/core/model/goal/goal_home_response.dart';
import 'package:widyu/core/model/goal/hospital/daily_health_schedule.dart';
import 'package:widyu/core/model/goal/medication/medication_point_result.dart';
import 'package:widyu/core/model/notification/notification_type.dart';
import 'package:widyu/core/storage/app_preference.dart';
import 'package:widyu/core/storage/preference_key.dart';
import 'package:widyu/core/util/extension/walk_extension.dart';
import 'package:widyu/core/util/find_route.dart';
import 'package:widyu/feature/goal/main/goal_ui_event.dart';
import 'package:widyu/feature/goal/main/goal_ui_state.dart';

part 'goal_view_model.g.dart';

@riverpod
class GoalViewModel extends _$GoalViewModel {
  static const _refreshTypes = {
    ...NotificationType.healthScheduleChanges,
    NotificationType.walkGoalChanged,
  };

  // 앱 실행당 한 번만 남긴다.
  static bool _scheduleViewTracked = false;

  String? _loadedDay;
  int _refreshRequest = 0;

  final _uiEvent = StreamController<GoalUiEvent>.broadcast();

  // 일회성 이벤트는 state가 아니라 stream으로 내보낸다.
  // ignore: riverpod_lint/avoid_public_notifier_properties
  Stream<GoalUiEvent> get uiEvent => _uiEvent.stream;

  GoalRepository get _repository => ref.read(goalRepositoryProvider);
  PointRepository get _pointRepository => ref.read(pointRepositoryProvider);
  WalkRepository get _walkRepository => ref.read(walkRepositoryProvider);
  LocationRepository get _locationRepository =>
      ref.read(locationRepositoryProvider);

  @override
  GoalUiState build() {
    // onDispose는 다시 빌드될 때도 불리므로, 실제로 폐기될 때만 닫는다.
    ref.onDispose(() {
      if (!ref.mounted) _uiEvent.close();
    });
    unawaited(Future.microtask(_start));
    return GoalUiState(point: _pointRepository.currentStatus.point);
  }

  void _start() {
    if (!ref.mounted) return;
    // 구독하면 최신 값이 다시 전달된다. 전달 시점이 stream 구현에 따라 다르므로
    // build() 중에 state를 쓰지 않도록 build() 뒤에 구독한다.
    final pointStatus = _pointRepository.status.listen((status) {
      state = state.copyWith(point: status.point);
    });
    ref.onDispose(pointStatus.cancel);
    unawaited(ref.read(walkTrackerProvider).start());
    unawaited(refresh());
    final medicationChanges = ref
        .read(medicationRepositoryProvider)
        .medicationChanges
        .listen((_) => unawaited(refresh(showLoading: false)));
    ref.onDispose(medicationChanges.cancel);
    // 보호자가 건강 일정·걷기 목표를 바꿨거나, 앱이 다시 열리면 다시 받는다.
    final signals = ref.read(refreshSignalsProvider);
    final refreshes = Rx.merge([
      signals.messages.where((message) =>
          NotificationType.anyMatches(_refreshTypes, message.data)),
      signals.resumes,
    ]).listen((_) => unawaited(refresh(showLoading: false)));
    ref.onDispose(refreshes.cancel);
    final dayTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_loadedDay != clock.now().walkDate) {
        unawaited(refresh(showLoading: false));
      }
    });
    ref.onDispose(dayTimer.cancel);
  }

  void _emit(GoalUiEvent event) {
    if (ref.mounted) _uiEvent.add(event);
  }

  Future<void> refresh({bool showLoading = true}) async {
    final request = ++_refreshRequest;
    final requestedDay = clock.now().walkDate;
    if (showLoading) {
      state = state.copyWith(isLoading: true);
    }

    final home = await _repository.fetchGoalHome();
    // 겹친 조회 중 늦게 끝난 이전 요청이 최신 결과를 덮지 않게 한다.
    if (!ref.mounted || request != _refreshRequest) return;
    unawaited(_pointRepository.refresh());

    switch (home) {
      case Success<GoalHomeResponse>(:final data):
        final walk = data.walk;
        if (walk != null) {
          _walkRepository.applyServerSteps(
            walk.actual,
            date: requestedDay,
            goal: walk.goal,
          );
        }

        // 성공한 뒤에만 기록해, 날짜가 바뀐 뒤 실패하면 날짜 타이머가 다시 조회한다.
        _loadedDay = requestedDay;
        state = state.copyWith(
          isLoading: false,
          hasError: false,
          medicine: data.medicine,
          stepGoal: walk?.goal ?? 0,
          visits: data.todaySchedules,
        );
        if (data.todaySchedules.isNotEmpty && !_scheduleViewTracked) {
          _scheduleViewTracked = true;
          Analytics.track('health_schedule_viewed', taskNo: 4);
        }
        unawaited(_trackCompletedSchedules(data.todaySchedules));
      case Failure<GoalHomeResponse>():
        // 같은 날짜 데이터가 있으면 조용한 갱신 실패는 기존 화면을 둔다.
        // 날짜가 바뀐 뒤 실패하면 어제 일정으로 인증하지 않도록 오류 화면으로 바꾼다.
        if (showLoading || state.isLoading || _loadedDay != requestedDay) {
          state = state.copyWith(isLoading: false, hasError: true);
        }
    }
  }

  // 서버가 health_schedule_completed 를 직접 보내면 이 대체 기록을 지운다.
  Future<void> _trackCompletedSchedules(
      List<DailyHealthSchedule> schedules) async {
    final done = schedules
        .where((it) => it.progressStatus == HealthScheduleState.completed)
        .map((it) => it.healthScheduleId.toString())
        .toList();
    if (done.isEmpty || !Analytics.isEnabled) return;
    final preference = AppPreference();
    final stored =
        await preference.getString(PreferenceKey.completedHealthScheduleIds);
    final seen =
        (stored ?? '').split(',').where((it) => it.isNotEmpty).toList();
    final fresh = done.where((id) => !seen.contains(id)).toList();
    if (fresh.isEmpty) return;
    // 읽고 쓰는 사이 다른 조회가 끼지 않게 쓰기 전에 기록부터 갱신한다.
    seen.addAll(fresh);
    await preference.setString(PreferenceKey.completedHealthScheduleIds,
        seen.skip(seen.length > 50 ? seen.length - 50 : 0).join(','));
    for (final _ in fresh) {
      Analytics.track('health_schedule_completed', taskNo: 4);
    }
  }

  void onMedicationVerified(MedicationPointResult result) {
    _emit(VerifyMedicationSuccess(result.earnedPoints, result.currentPoints));
  }

  Future<void> findRoute(DailyHealthSchedule visit) {
    Analytics.track('health_schedule_route_tapped', taskNo: 4);
    return findRouteTo(
      locationRepository: _locationRepository,
      address: visit.placeAddress ?? visit.scheduleName,
      latitude: visit.latitude,
      longitude: visit.longitude,
    );
  }
}
