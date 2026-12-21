import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';

/// 카테고리별 로거. 콘솔 출력은 debug 빌드에서만 한다(작업지시서 L1).
/// release에서는 info 이상을 Crashlytics로 보낸다(error 이상은 non-fatal, 나머지는 브레드크럼). profile은 끈다.
/// 콘솔·logcat에서 `WidU`로 검색하면 앱 로그 전체를, `WidU_DATA`처럼 검색하면 해당 카테고리만 본다.
/// 메시지는 고정 문구로 쓰고 예외는 error·stackTrace로 넘긴다(docs/logging-strategy.md §9).
/// 본문처럼 만들기 비싼 메시지는 클로저로 넘기면 필터를 통과한 뒤에만 평가된다.
abstract final class WiduLog {
  /// ViewModel·화면·라우터
  static final ui = _logger('UI');

  /// Repository·DataSource·ApiResult·플랫폼 채널
  static final data = _logger('DATA');

  /// Dio 인터셉터(debug 전용)
  static final network = _logger('NETWORK');

  /// STOMP 소켓
  static final socket = _logger('SOCKET');

  /// background isolate
  static final bg = _logger('BG');

  /// 전역 에러 핸들러 전용
  static final global = _logger('GLOBAL');

  /// 개발 중 임시 디버깅용. 커밋 전에 지우거나 해당 레이어 로거로 옮긴다.
  static final debug = _logger('DEBUG');
}

Logger _logger(String category) => Logger(
      // 출력 여부를 assert가 아닌 빌드 상수로 명시하려고 ProductionFilter를 쓴다.
      // DEBUG 카테고리는 임시 디버깅용이라 release에서도 보내지 않는다.
      filter: ProductionFilter(),
      level: kDebugMode
          ? Level.all
          : (kReleaseMode && category != 'DEBUG')
              ? Level.info
              : Level.off,
      // release에서도 printer는 둔다. printer가 빈 줄을 내면 Output이 호출되지 않는다.
      // _CrashlyticsOutput은 printer 출력이 아닌 event.origin만 읽는다.
      printer: PrettyPrinter(methodCount: 0),
      output: kReleaseMode
          ? _CrashlyticsOutput(category)
          : _DebugPrintOutput('[WidU_$category]'),
    );

/// ConsoleOutput(print)은 줄이 몰리면 Android logcat이 버리므로 throttle하는 debugPrint로 낸다.
/// Dart 로그의 logcat 태그는 `flutter`로 고정이라, 검색용 태그를 모든 줄 앞에 붙인다.
class _DebugPrintOutput extends LogOutput {
  _DebugPrintOutput(this._tag);

  final String _tag;

  @override
  void output(OutputEvent event) {
    for (final line in event.lines) {
      debugPrint('$_tag $line');
    }
  }
}

/// debug가 아닌 빌드(release·profile)에서 zone 안의 모든 print(debugPrint·서드파티 print 포함)를 버린다(작업지시서 L1).
/// isolate마다 따로 적용해야 하므로 main과 background 서비스의 runZonedGuarded에 함께 넘긴다.
/// runZonedGuarded의 onError는 바깥 zone에서 실행되어 이 차단이 적용되지 않는다.
final quietPrintInRelease = ZoneSpecification(
  print: (self, parent, zone, line) {
    if (kDebugMode) parent.print(zone, line);
  },
);

/// release 원격 보고 단일 진입점. logger Output과 전역 핸들러(main·background)가 함께 쓴다.
void reportError(
  Object? error,
  StackTrace? stack, {
  String? reason,
  bool fatal = false,
}) {
  try {
    FirebaseCrashlytics.instance
        .recordError(Redacted(error), stack, reason: reason, fatal: fatal)
        .ignore();
  } catch (_) {} // Firebase 미초기화. print하면 release logcat에 샌다.
}

/// release Output. Printer 출력은 쓰지 않고 event.origin의 메시지(고정 문구, §9)만 보낸다.
class _CrashlyticsOutput extends LogOutput {
  _CrashlyticsOutput(this._category);

  final String _category;

  @override
  void output(OutputEvent event) {
    final e = event.origin;
    // 클로저로 넘긴 메시지는 여기서 평가한다(PrettyPrinter와 같은 규칙).
    final raw = e.message;
    final message = '[$_category] ${raw is Function ? raw() : raw}';
    if (e.level >= Level.error) {
      // error:를 빠뜨리면 recordError(null)로 모든 이슈가 하나로 묶이므로 메시지로 대신한다.
      reportError(e.error ?? message, e.stackTrace, reason: message);
    } else {
      try {
        FirebaseCrashlytics.instance.log('${e.level.name} $message').ignore();
      } catch (_) {}
    }
  }
}

/// 원문(toString) 대신 타입과 안전한 코드만 남긴다(docs/logging-strategy.md §4.2 표).
/// 새 타입을 허용할 때는 SDK 소스에서 메시지 형식을 확인한 뒤 하나씩 추가한다.
@visibleForTesting
class Redacted {
  Redacted(Object? e)
      : _text = switch (e) {
          DioException(:final type, :final response) =>
            'DioException(${type.name}, ${response?.statusCode})',
          PlatformException(:final code) => 'PlatformException($code)',
          // 사용자 데이터 없는 타입: 첫 줄만 (NoSuchMethodError의 Receiver/인자 줄 제거)
          TypeError() || NoSuchMethodError() || StateError() || FlutterError() =>
            '${e.runtimeType}: ${_firstLine(e)}',
          final String s => s, // logger 메시지(고정 문구)
          _ => e.runtimeType.toString(), // FormatException·ArgumentError 등은 타입만
        };

  final String _text;

  static String _firstLine(Object? e) {
    final line = e.toString().split('\n').first;
    return line.length > 200 ? line.substring(0, 200) : line;
  }

  @override
  String toString() => _text;
}
