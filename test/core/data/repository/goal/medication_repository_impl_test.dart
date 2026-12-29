import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medication_alarm/medication_alarm.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:widu/core/analytics/analytics.dart';
import 'package:widu/core/data/repository/goal/medication_repository_impl.dart';
import 'package:widu/core/data/source/goal/medication_alarm_local_data_source.dart';
import 'package:widu/core/data/source/goal/medication_remote_data_source.dart';
import 'package:widu/core/model/api/api_response.dart';

class _Remote extends Fake implements MedicationRemoteDataSource {
  @override
  Future<ApiResponse<MedicationSchedule>> fetchMedicationSchedule(
          String memberId) async =>
      ApiResponse(
        statusCode: 200,
        code: '',
        message: '',
        data: MedicationSchedule(
          memberId: memberId,
          revision: 1,
          timeZone: 'UTC',
          schedules: const [],
          excludedOccurrenceIds: const {},
        ),
      );
}

class _Local extends Fake implements MedicationAlarmLocalDataSource {
  final applied = <String>[];
  int taken = 0;

  @override
  Future<Map<String, dynamic>> takeEvents() async {
    taken++;
    return {
      'events': [
        {'event': 'rang', 'at': 1000},
        {'event': 'stopped', 'at': 2000},
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> state() async => {
        'memberId': 'm',
        'sessionId': 's',
        'capabilities': {'timeZone': 'Asia/Seoul'},
      };

  @override
  Future<Map<String, dynamic>> applySchedule({
    required String sessionId,
    required Map<String, dynamic> schedule,
    required List<Map<String, dynamic>> groups,
  }) async {
    applied.add('$sessionId:${schedule['timeZone']}');
    return {};
  }
}

MedicationRepositoryImpl _repository(_Local local, String member) =>
    MedicationRepositoryImpl(
      remoteDataSource: _Remote(),
      localDataSource: local,
      currentMember: () async => member,
    );

void main() {
  // Analytics는 static이라 init하는 테스트보다 먼저 두어야 한다.
  test('분석 SDK가 준비되지 않았으면 알람 기록을 꺼내지 않고 남겨 둔다', () async {
    final local = _Local();
    await _repository(local, 'm').reportAlarmEvents();
    expect(local.taken, 0);
  });

  testWidgets('앱 밖에서 울리고 꺼진 알람을 실제 시각의 세션 밖 이벤트로 보낸다', (tester) async {
    final sent = <Object?>[];
    Object? trackingOptions;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('amplitude_flutter'),
      (call) async {
        final arguments = call.arguments as Map;
        if (call.method == 'init') {
          trackingOptions = arguments['trackingOptions'];
        }
        if (call.method == 'track') {
          final event = arguments['event'] as Map;
          sent.add([
            event['event_type'],
            event['timestamp'],
            event['session_id'],
          ]);
        }
        return null;
      },
    );
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'AMPLITUDE_API_KEY=test');
    await Analytics.init();

    await _repository(_Local(), 'm').reportAlarmEvents();
    await tester.pump();

    expect(sent, [
      ['medication_alarm_rang', 1000, -1],
      ['medication_alarm_stopped', 2000, -1],
    ]);
    expect((trackingOptions as Map)['carrier'], isFalse);
  });

  test('현재 회원 세션에 기기 타임존으로 스케줄을 적용한다', () async {
    final local = _Local();
    await _repository(local, 'm').syncAlarmSchedule();
    expect(local.applied, ['s:Asia/Seoul']);
  });

  test('로그인 회원과 알람 세션 회원이 다르면 적용하지 않는다', () async {
    final local = _Local();
    await _repository(local, 'other').syncAlarmSchedule();
    expect(local.applied, isEmpty);
  });
}
