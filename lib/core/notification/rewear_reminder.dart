import 'dart:async';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:widu/core/data/repository/device/heartbeat_repository_impl.dart'
    show imuLastSampleMs;
import 'package:widu/core/model/sensor/sensor_message.dart';
import 'package:widu/core/notification/local_notification_manager.dart';

/// 충전이 끝났는데 워치를 다시 차지 않았으면 10분·30분 뒤에 한 번씩 알린다.
///
/// 제품 모드 묶음에는 충전 여부가 없어, 벗은 동안 배터리가 올랐으면 충전한 것으로 보고
/// 마지막으로 오른 때를 충전이 끝난 때로 본다. 100% 전에 멈추는 배터리 보호 설정이나 도중에 뺀 경우도 같이 잡힌다.
/// 재연결 때 밀린 옛 묶음이 오므로 시간은 워치가 잰 시각으로 재고, 타이머 없이 묶음이 올 때마다 확인한다.
// ponytail: 상태를 메모리에만 둔다. 서비스가 재시작되면 그 충전은 알리지 않는다. 자주 빠지면 저장한다.
class RewearReminder {
  RewearReminder({
    Future<void> Function() show = _showNotification,
    Future<void> Function() cancel = _cancelNotification,
  })  : _show = show,
        _cancel = cancel;

  static const _notificationId = 9998;

  // ponytail: 충전 막바지에 1% 오르는 데 10분이 넘으면 일찍 알린다. 실측에서 그러면 워치가 충전 상태를 보내게 한다.
  static const _delays = [Duration(minutes: 10), Duration(minutes: 30)];

  /// 배터리 값이 1% 흔들린 것을 충전으로 보지 않는다.
  static const _minRisePct = 2;

  /// 이보다 오래된 묶음으로는 알리지 않는다. 뒤이어 올 묶음에서 이미 다시 찼을 수 있다.
  static const _maxAge = Duration(minutes: 2);

  /// 알리는 시간대 07:00~20:59.
  static const _startHour = 7;
  static const _endHour = 21;

  final Future<void> Function() _show;
  final Future<void> Function() _cancel;

  StreamSubscription<SensorMessage>? _subscription;
  String? _deviceId;
  int? _seenAtMs;

  /// 마지막으로 찬 뒤 가장 낮았던 배터리.
  int? _lowPct;

  /// 충전이 시작된 뒤 가장 높았던 배터리와 그 값에 처음 닿은 시각. 충전한 적이 없으면 null.
  int? _peakPct;
  int? _peakAtMs;

  /// 지나간 알림 단계 수([_delays] 기준).
  int _sent = 0;

  void start(Stream<SensorMessage> messages) =>
      _subscription ??= messages.listen(_onMessage);

  void stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _onMessage(SensorMessage message) {
    switch (message) {
      case SensorMessageBatch(:final batch):
        _update(
          deviceId: batch.deviceId,
          tsMs: imuLastSampleMs(batch),
          pct: batch.watchBatteryPct,
          onBody: batch.onBody,
          wearState: batch.wearState,
        );
      case SensorMessageHeartRate(:final batch):
        _update(
          deviceId: batch.deviceId,
          tsMs: batch.samples.lastOrNull?.tsMs,
          pct: batch.watchBatteryPct,
          onBody: batch.onBody,
          wearState: batch.wearState,
        );
      case SensorMessageDropped() || SensorMessageDeviceEvent():
        break;
    }
  }

  void _update({
    required String deviceId,
    required int? tsMs,
    required int? pct,
    required bool? onBody,
    required String? wearState,
  }) {
    if (tsMs == null) return;
    if (deviceId != _deviceId) {
      _deviceId = deviceId;
      _seenAtMs = null;
      _reset(null);
    }
    final seenAt = _seenAtMs;
    if (seenAt != null && tsMs < seenAt) return;
    _seenAtMs = tsMs;

    // 착용을 아직 모르면 on_body 는 true 로 온다. 찬 것으로도 벗은 것으로도 보지 않는다.
    final isKnown = onBody != null && wearState != 'UNKNOWN';
    if (isKnown && onBody) {
      _reset(pct);
      return;
    }

    if (pct != null) _trackBattery(pct, tsMs);
    if (isKnown) _remind(tsMs);
  }

  void _reset(int? pct) {
    if (_sent > 0) unawaited(_cancel());
    _lowPct = pct;
    _peakPct = null;
    _peakAtMs = null;
    _sent = 0;
  }

  void _trackBattery(int pct, int tsMs) {
    final low = _lowPct;
    if (low == null || pct < low) _lowPct = pct;
    final peak = _peakPct;
    final isRising = peak == null ? pct >= _lowPct! + _minRisePct : pct > peak;
    if (!isRising) return;
    _peakPct = pct;
    _peakAtMs = tsMs;
  }

  void _remind(int tsMs) {
    final peakAt = _peakAtMs;
    if (peakAt == null) return;
    final elapsed = Duration(milliseconds: tsMs - peakAt);
    final due = _delays.where((delay) => elapsed >= delay).length;
    if (due <= _sent) return;

    final now = clock.now();
    if (now.hour < _startHour || now.hour >= _endHour) return;
    if (now.millisecondsSinceEpoch - tsMs > _maxAge.inMilliseconds) return;

    // 밤새 두 단계가 다 지났으면 아침에 한 번만 알린다.
    _sent = due;
    unawaited(_show());
  }

  static Future<void> _showNotification() => LocalNotificationManager.show(
        id: _notificationId,
        title: '워치 충전이 끝났어요.',
        body: '손목에 다시 차주세요.',
      );

  static Future<void> _cancelNotification() =>
      LocalNotificationManager.cancel(_notificationId);
}
