import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:widu/core/model/sensor/sensor_batch.dart';
import 'package:widu/core/model/sensor/sensor_message.dart';
import 'package:widu/core/notification/rewear_reminder.dart';

void main() {
  late StreamController<SensorMessage> messages;
  late RewearReminder reminder;
  late DateTime now;
  late List<String> shown;
  late int cancelled;

  setUp(() {
    messages = StreamController<SensorMessage>.broadcast(sync: true);
    now = DateTime(2027, 1, 4, 15);
    shown = [];
    cancelled = 0;
    reminder = RewearReminder(
      show: () async => shown.add(_time(now)),
      cancel: () async => cancelled++,
    );
    // 리스너는 구독한 zone 에서 돌므로 구독할 때 시계를 바꾼다.
    withClock(Clock(() => now), () => reminder.start(messages.stream));
  });

  tearDown(() {
    reminder.stop();
    messages.close();
  });

  void send(
    int pct, {
    String wearState = 'ACTUAL_NOT_WORN',
    DateTime? at,
    String deviceId = 'gw-1',
  }) =>
      messages.add(SensorMessage.batch(
          _batch(at ?? now, pct, wearState, deviceId: deviceId)));

  /// 1분마다 묶음을 보내며 [minutes]분을 보낸다.
  void stay(int minutes, int pct, {String wearState = 'ACTUAL_NOT_WORN'}) {
    for (var i = 0; i < minutes; i++) {
      now = now.add(const Duration(minutes: 1));
      send(pct, wearState: wearState);
    }
  }

  /// 1분에 1%씩 오른다.
  void charge(int from, int to) {
    for (var pct = from; pct <= to; pct++) {
      now = now.add(const Duration(minutes: 1));
      send(pct);
    }
  }

  test('충전이 끝나고 10분·30분 뒤에만 알리고 더 알리지 않는다', () {
    send(20, wearState: 'WORN_VALID');
    charge(20, 100); // 16:21 에 100%
    stay(300, 100);
    expect(shown, ['16:31', '16:51']);
  });

  test('90%에서 멈추거나 도중에 빼도 마지막으로 오른 때부터 잰다', () {
    send(20, wearState: 'WORN_VALID');
    charge(20, 90); // 16:11 에 90%
    stay(15, 90);
    stay(60, 88);
    expect(shown, ['16:21', '16:41']);
  });

  test('충전하지 않고 벗기만 하면 알리지 않는다', () {
    send(80, wearState: 'WORN_VALID');
    stay(60, 79);
    stay(60, 80); // 1% 흔들림
    stay(60, 70);
    expect(shown, isEmpty);
  });

  test('10분 안에 다시 차면 알리지 않고, 알린 뒤 차면 알림을 내린다', () {
    charge(20, 100);
    stay(9, 100);
    stay(30, 99, wearState: 'WORN_INVALID');
    stay(60, 98);
    expect(shown, isEmpty);
    expect(cancelled, 0);

    charge(99, 100);
    stay(10, 100);
    expect(shown, hasLength(1));
    send(100, wearState: 'WORN_VALID');
    expect(cancelled, 1);
    stay(60, 100);
    expect(shown, hasLength(1));
  });

  test('밤에 충전이 끝나면 아침 7시에 한 번만 알린다', () {
    now = DateTime(2027, 1, 4, 22);
    charge(20, 100);
    stay(600, 100);
    expect(shown, ['07:00']);
  });

  test('착용 여부를 모르면 알리지 않는다', () {
    charge(20, 100);
    stay(60, 100, wearState: 'UNKNOWN');
    expect(shown, isEmpty);
    stay(1, 100);
    expect(shown, hasLength(1));
  });

  test('재연결로 밀려온 옛 묶음으로는 알리지 않는다', () {
    charge(20, 100);
    final chargedAt = now;
    now = now.add(const Duration(hours: 1));
    send(100, at: chargedAt.add(const Duration(minutes: 40)));
    send(99, at: now, wearState: 'WORN_VALID');
    // 순서가 뒤바뀌어 온 옛 묶음
    send(100, at: now.subtract(const Duration(minutes: 1)));
    expect(shown, isEmpty);
  });

  test('워치를 바꾸면 배터리를 이어서 비교하지 않는다', () {
    send(20);
    now = now.add(const Duration(minutes: 1));
    send(90, deviceId: 'gw-2');
    now = now.add(const Duration(minutes: 20));
    send(90, deviceId: 'gw-2');
    expect(shown, isEmpty);
  });
}

String _time(DateTime time) =>
    '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';

SensorBatch _batch(
  DateTime at,
  int pct,
  String wearState, {
  required String deviceId,
}) =>
    SensorBatch(
      batchId: 'batch-${at.millisecondsSinceEpoch}',
      deviceId: deviceId,
      sessionId: 'session-1',
      seq: 0,
      clock: ClockInfo(
        bootId: 'boot-1',
        clockMappingId: 'mapping-1',
        anchorElapsedNs: '0',
        anchorEpochMs: at.millisecondsSinceEpoch,
        uncertaintyMs: 1,
      ),
      acc: const AccSeries(
        fsHzRequested: 50,
        n: 1,
        t0ElapsedNs: '0',
        dtNs: [],
        mg: [
          [0, 0, 1000],
        ],
      ),
      gyroMode: 'off',
      collectionMode: 'product',
      onBody: wearState != 'ACTUAL_NOT_WORN',
      wearState: wearState,
      watchBatteryPct: pct,
    );
