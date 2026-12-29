import 'dart:io';

import 'package:medication_alarm/medication_alarm.dart';
import 'package:widu/core/model/goal/medication/medication_point_result.dart';

/// 서버가 인증을 거절한 경우. [reason]은 분석용 실패 이유(서버 문구 아님)다.
class MedicationVerifyException extends StateError {
  MedicationVerifyException(super.message, this.reason);
  final String reason;
}

abstract class MedicationRepository {
  Stream<void> get medicationChanges;

  Stream<void> get alarmChanges;

  Future<MedicationPointResult> verifyMedication(
      MedicationOccurrence occurrence, File proofImage);

  Future<void> syncAlarmSchedule();

  Future<Map<String, dynamic>> alarmCapabilities();

  Future<Map<String, dynamic>> requestAlarmPermission();

  Future<Map<String, dynamic>> activateAlarm(String memberId);

  Future<Map<String, dynamic>> alarmState();

  Future<Map<String, dynamic>> activeAlarmGroup();

  Future<void> stopAlarm(String groupId);

  Future<void> clearAlarmSession();

  /// 앱 밖에서 일어난 알람 울림·중단을 분석에 실제 시각으로 기록한다.
  Future<void> reportAlarmEvents();

  Future<Map<String, dynamic>> pendingAlarmLaunch();

  Future<void> acknowledgeAlarmLaunch(String eventId);
}
