import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:widyu/core/data/repository/sensor/sensor_batch_repository_impl.dart';
import 'package:widyu/core/data/source/sensor/sensor_batch_local_data_source.dart';
import 'package:widyu/core/data/source/sensor/sensor_batch_remote_data_source.dart';
import 'package:widyu/core/model/heartRate/heart_rate_batch.dart';
import 'package:widyu/core/model/sensor/sensor_batch.dart';
import 'package:widyu/core/model/sensor/sensor_dropped_record.dart';
import 'package:widyu/core/model/sensor/sensor_message.dart';
import 'package:widyu/core/model/sensor/sensor_result.dart';

void main() {
  late _LocalDataSource local;
  late _RemoteDataSource remote;
  late SensorBatchRepositoryImpl repository;

  /// ack 대기가 바로 만료되는 설정. 타이머가 돌면 결과 없는 pending 은 큐로 간다.
  SensorBatchRepositoryImpl build({
    int queueMax = 2,
    Duration retryInterval = const Duration(hours: 1),
    Duration ackTimeout = Duration.zero,
    Duration maxAckWait = const Duration(minutes: 2),
  }) {
    repository.stopObserveSensorBatches();
    return repository = SensorBatchRepositoryImpl(
      localDataSource: local,
      remoteDataSource: remote,
      queueMax: queueMax,
      retryInterval: retryInterval,
      ackTimeout: ackTimeout,
      maxAckWait: maxAckWait,
    )..observeSensorBatches();
  }

  setUp(() {
    local = _LocalDataSource();
    remote = _RemoteDataSource();
    repository = SensorBatchRepositoryImpl(
      localDataSource: local,
      remoteDataSource: remote,
      queueMax: 2,
      retryInterval: const Duration(hours: 1),
    );
    repository.observeSensorBatches();
  });

  tearDown(() {
    repository.stopObserveSensorBatches();
    local.dispose();
    remote.dispose();
  });

  test('연결 상태 배치는 즉시 STOMP로 전송하고 재전송 대기열에 남기지 않는다', () async {
    final batch = _batch(1);

    local.add(batch);
    await _settle();

    expect(remote.sent, [batch]);
    remote.connection.add(true);
    await _settle();
    expect(remote.resent, isEmpty);
  });

  test('전송 실패 배치는 연결 복구 시 원문 그대로 REST로 재전송한다', () async {
    remote.sendSucceeds = false;
    final batch = _batch(4);
    final secondBatch = _batch(5, runId: 'run-5');

    local.add(batch);
    local.add(secondBatch);
    await _settle();
    remote.connection.add(true);
    await _settle();

    expect(remote.resent, [batch, secondBatch]);
    // 같은 batch_id 로 resend 를 붙여 보내면 서버가 4003 으로 거절한다.
    expect(remote.resent.every((batch) => batch.toJson()['resend'] == null),
        isTrue);

    remote.connection.add(true);
    await _settle();
    expect(remote.resent, hasLength(2));
  });

  test('대기열 상한을 넘으면 가장 오래된 배치부터 버린다', () async {
    remote.sendSucceeds = false;
    local.add(_batch(1));
    local.add(_batch(2));
    local.add(_batch(3));
    await _settle();

    remote.connection.add(true);
    await _settle();

    expect(remote.resent.map((batch) => batch.seq), [2, 3]);
  });

  test('REST 재전송이 retryLater 면 대기열을 유지한다', () async {
    remote.sendSucceeds = false;
    remote.outcome = ResendOutcome.retryLater;
    local.add(_batch(1));
    await _settle();

    remote.connection.add(true);
    await _settle();
    remote.outcome = ResendOutcome.stored;
    remote.connection.add(true);
    await _settle();

    expect(remote.resent.map((batch) => batch.seq), [1, 1]);
  });

  test('REST 가 rejected 면 큐에서 빼고 다음 배치로 넘어간다', () async {
    remote.sendSucceeds = false;
    remote.outcome = ResendOutcome.rejected;
    local.add(_batch(1));
    local.add(_batch(2));
    await _settle();

    remote.connection.add(true);
    await _settle();
    expect(remote.resent.map((batch) => batch.seq), [1, 2]);

    // 거절된 배치는 큐에 남지 않는다.
    remote.connection.add(true);
    await _settle();
    expect(remote.resent, hasLength(2));
  });

  test('REST 진행 중 새 배치와 상한 초과는 다음 재전송에 순서대로 반영한다', () async {
    remote.sendSucceeds = false;
    final pending = Completer<ResendOutcome>();
    remote.nextResend = pending.future;
    local.add(_batch(1));
    local.add(_batch(2));
    await _settle();

    remote.connection.add(true);
    await _settle();
    local.add(_batch(3));
    local.add(_batch(4));
    await _settle();
    remote.connection.add(true);
    await _settle();
    expect(remote.resent, hasLength(1));
    pending.complete(ResendOutcome.stored);
    await _settle();

    remote.connection.add(true);
    await _settle();
    expect(remote.resent.map((batch) => batch.seq), [1, 3, 4]);
  });

  testWidgets('재시도 타이머가 대기열을 재전송한다', (tester) async {
    build(retryInterval: const Duration(seconds: 1));
    remote.sendSucceeds = false;
    local.add(_batch(1));
    await tester.pump();

    await tester.pump(const Duration(seconds: 1));

    expect(remote.resent.single.seq, 1);
    repository.stopObserveSensorBatches();
  });

  test('재전송 예외 뒤에도 다음 연결 신호에서 다시 시도한다', () async {
    remote.sendSucceeds = false;
    remote.throwNextResend = true;
    local.add(_batch(1));
    await _settle();
    remote.connection.add(true);
    await _settle();
    remote.connection.add(true);
    await _settle();

    expect(remote.resent, hasLength(2));
  });

  group('STOMP 결과 처리', () {
    testWidgets('STORED 를 받으면 ack 대기가 끝나 재전송하지 않는다', (tester) async {
      build(retryInterval: const Duration(seconds: 1));
      final batch = _batch(1);
      local.add(batch);
      await tester.pump();
      remote.resultController.add(
        SensorResult(batchId: batch.batchId, seq: batch.seq, result: 'STORED'),
      );
      await tester.pump();

      await tester.pump(const Duration(seconds: 1));

      expect(remote.resent, isEmpty);
      expect(local.consumed, ['imu_watch/session-1/1']);
      repository.stopObserveSensorBatches();
    });

    testWidgets('REJECTED 를 받으면 재전송하지 않는다', (tester) async {
      build(retryInterval: const Duration(seconds: 1));
      final batch = _batch(1);
      local.add(batch);
      await tester.pump();
      remote.resultController.add(
        SensorResult(
            batchId: batch.batchId, seq: batch.seq, result: 'REJECTED'),
      );
      await tester.pump();

      await tester.pump(const Duration(seconds: 1));

      expect(remote.resent, isEmpty);
      repository.stopObserveSensorBatches();
    });

    testWidgets('결과 없이 ack 대기가 지나면 원문 그대로 REST 로 재전송한다', (tester) async {
      build(retryInterval: const Duration(seconds: 1));
      final batch = _batch(1);
      local.add(batch);
      await tester.pump();

      await tester.pump(const Duration(seconds: 1));

      final resent = remote.resent.single;
      expect(resent.batchId, batch.batchId);
      expect(resent.toJson()['resend'], isNull);
      expect(resent, batch);
      repository.stopObserveSensorBatches();
    });

    // 실제 시각을 쓰므로 간격을 넉넉히 벌려 둔다.
    test('결과가 계속 오는 동안에는 ack 대기가 길어져도 REST 로 넘기지 않는다', () async {
      build(
        queueMax: 10,
        retryInterval: const Duration(milliseconds: 20),
        ackTimeout: const Duration(milliseconds: 150),
      );
      final batches = [for (var seq = 1; seq <= 6; seq++) _batch(seq)];
      batches.forEach(local.add);
      await _settle();

      for (final batch in batches) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        remote.resultController.add(
          SensorResult(
              batchId: batch.batchId, seq: batch.seq, result: 'STORED'),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(remote.resent, isEmpty);
      expect(local.consumed, hasLength(6));
    });

    test('다른 배치 결과만 계속 오면 maxAckWait 뒤에 그 배치를 REST 로 넘긴다', () async {
      build(
        retryInterval: const Duration(milliseconds: 20),
        ackTimeout: const Duration(milliseconds: 150),
        maxAckWait: const Duration(milliseconds: 300),
        queueMax: 20,
      );
      local.add(_batch(1));
      await _settle();

      for (var seq = 2; seq <= 10; seq++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final batch = _batch(seq);
        local.add(batch);
        await _settle();
        remote.resultController.add(
          SensorResult(batchId: batch.batchId, seq: seq, result: 'STORED'),
        );
      }

      expect(remote.resent.map((batch) => batch.seq), [1]);
    });

    test('REST 대기열로 넘어간 뒤 결과가 오면 대기열에서 빼고 지운다', () async {
      final batch = _batch(1);
      local.add(batch);
      await _settle();
      remote.connection.add(false);
      await _settle();

      remote.resultController.add(
        SensorResult(batchId: batch.batchId, seq: batch.seq, result: 'STORED'),
      );
      await _settle();
      remote.connection.add(true);
      await _settle();

      expect(remote.resent, isEmpty);
      expect(local.consumed, ['imu_watch/session-1/1']);
    });

    test('연결이 끊기면 ack 대기 중인 배치를 모두 대기열로 옮긴다', () async {
      final batch = _batch(1);
      local.add(batch);
      await _settle();
      expect(remote.resent, isEmpty);

      remote.connection.add(false);
      await _settle();
      remote.connection.add(true);
      await _settle();

      expect(remote.resent, [batch]);
    });
  });

  test('서버 판정 전에는 Data Layer 항목을 지우지 않고, REST 판정 뒤에 지운다', () async {
    remote.sendSucceeds = false;
    remote.outcome = ResendOutcome.retryLater;
    local.add(_batch(1));
    local.addHeartRate(_heartRateBatch(2));
    await _settle();
    remote.connection.add(true);
    await _settle();
    expect(local.consumed, isEmpty);

    remote.outcome = ResendOutcome.stored;
    remote.connection.add(true);
    await _settle();
    expect(local.consumed, ['imu_watch/session-1/1', 'hr/hr-session-1/2']);
  });

  test('구독을 멈추면 메모리 대기열을 비운다 — 다음 구독 때 Data Layer 에서 다시 흘러온다', () async {
    remote.sendSucceeds = false;
    local.add(_batch(1));
    await _settle();

    repository.stopObserveSensorBatches();
    repository.observeSensorBatches();
    remote.connection.add(true);
    await _settle();

    expect(remote.resent, isEmpty);
  });

  test('폐기 레코드는 보내지면 지우고, 못 보내면 남겨 둔다', () async {
    local.addDropped(_dropped());
    await _settle();
    expect(local.consumed, ['dropped/session-1/10/hr']);

    remote.sendSucceeds = false;
    local.addDropped(_dropped());
    await _settle();
    expect(local.consumed, hasLength(1));
  });

  test('폐기 레코드는 즉시 보내고 실패해도 대기열에 쌓지 않는다', () async {
    remote.sendSucceeds = false;
    local.addDropped(_dropped());
    await _settle();

    expect(remote.dropped, hasLength(1));
    remote.connection.add(true);
    await _settle();
    expect(remote.resent, isEmpty);
  });

  test('심박 배치도 같은 경로로 전송·결과 대기·REST 원문 재전송을 거친다', () async {
    remote.sendSucceeds = false;
    final batch = _heartRateBatch(7);

    local.addHeartRate(batch);
    await _settle();
    remote.connection.add(true);
    await _settle();

    expect(remote.sent, [batch]);
    expect(remote.resent, [batch]);
    expect(remote.resent.single.toJson()['stream'], 'hr');
  });
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

SensorBatch _batch(int seq, {String? runId}) => SensorBatch(
      batchId: 'batch-$seq',
      deviceId: 'device-1',
      sessionId: 'session-1',
      seq: seq,
      runId: runId,
      clock: const ClockInfo(
        bootId: 'boot-1',
        clockMappingId: 'mapping-1',
        anchorElapsedNs: '123456789012345',
        anchorEpochMs: 1758000000000,
        uncertaintyMs: 1,
      ),
      acc: AccSeries(
        fsHzRequested: 50,
        n: 2,
        t0ElapsedNs: '123456789012345',
        dtNs: const [20000000],
        mg: [
          [seq, seq + 1, 1000],
          [seq + 2, seq + 3, 1001],
        ],
      ),
      gyroMode: 'continuous',
      collectionMode: 'product',
    );

SensorDroppedRecord _dropped() => const SensorDroppedRecord(
      droppedStream: 'hr',
      sessionId: 'session-1',
      fromSeq: 10,
      toSeq: 15,
      reason: 'queue_overflow',
      tsMs: 1758000000200,
    );

class _LocalDataSource implements SensorBatchLocalDataSource {
  final _controller = StreamController<SensorMessage>.broadcast();

  void add(SensorBatch batch) => _controller.add(SensorMessage.batch(batch));

  void addHeartRate(HeartRateBatch batch) =>
      _controller.add(SensorMessage.heartRate(batch));

  void addDropped(SensorDroppedRecord record) =>
      _controller.add(SensorMessage.dropped(record));

  @override
  Stream<SensorMessage> getSensorBatches() => _controller.stream;

  final consumed = <String>[];

  @override
  void consume({
    required String stream,
    required String sessionId,
    required int seq,
    String? droppedStream,
  }) =>
      consumed.add([
        stream,
        sessionId,
        seq,
        if (droppedStream != null) droppedStream
      ].join('/'));

  @override
  void consumeEvent(String eventId) {}

  void dispose() => _controller.close();
}

class _RemoteDataSource implements SensorBatchRemoteDataSource {
  final connection = StreamController<bool>.broadcast();
  final resultController = StreamController<SensorResult>.broadcast();
  final sent = <SensorUpload>[];
  final resent = <SensorUpload>[];
  final dropped = <SensorDroppedRecord>[];
  bool sendSucceeds = true;
  ResendOutcome outcome = ResendOutcome.stored;
  Future<ResendOutcome>? nextResend;
  bool throwNextResend = false;

  @override
  Stream<bool> get connectionState => connection.stream;

  @override
  Stream<SensorResult> get results => resultController.stream;

  @override
  bool sendBatch(SensorUpload batch) {
    sent.add(batch);
    return sendSucceeds;
  }

  @override
  bool sendDropped(SensorDroppedRecord record) {
    dropped.add(record);
    return sendSucceeds;
  }

  @override
  Future<ResendOutcome> resendBatch(SensorUpload batch) {
    resent.add(batch);
    if (throwNextResend) {
      throwNextResend = false;
      return Future<ResendOutcome>.error(StateError('network failure'));
    }
    final next = nextResend;
    nextResend = null;
    return next ?? Future.value(outcome);
  }

  void dispose() {
    connection.close();
    resultController.close();
  }
}

HeartRateBatch _heartRateBatch(int seq) => HeartRateBatch(
      batchId: 'hr-$seq',
      deviceId: 'device-1',
      sessionId: 'hr-session-1',
      seq: seq,
      clock: const ClockInfo(
        bootId: 'boot-1',
        clockMappingId: 'mapping-1',
        anchorElapsedNs: '123456789012345',
        anchorEpochMs: 1758000000000,
        uncertaintyMs: 1,
      ),
      samples: const [
        HeartRateSample(bpm: 72, tsMs: 1758000000000, accuracy: 'HIGH'),
      ],
      onBody: true,
    );
