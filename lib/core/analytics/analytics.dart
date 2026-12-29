import 'package:amplitude_flutter/amplitude.dart';
import 'package:amplitude_flutter/autocapture/autocapture.dart';
import 'package:amplitude_flutter/configuration.dart';
import 'package:amplitude_flutter/events/base_event.dart';
import 'package:amplitude_flutter/events/identify.dart';
import 'package:amplitude_flutter/observers/amplitude_navigator_observer.dart';
import 'package:amplitude_flutter/tracking_options.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:widu/app/route/app_route.dart';
import 'package:widu/core/log/log.dart';
import 'package:widu/core/model/api/api_result.dart';
import 'package:widu/core/storage/app_preference.dart';
import 'package:widu/core/storage/preference_key.dart';

/// Amplitude 이벤트 기록. 메인 isolate 전용이다.
///
/// `.env` 의 `AMPLITUDE_API_KEY` 가 없거나 [init] 전이면(테스트·CI·백그라운드 isolate)
/// 모든 호출이 아무 일도 하지 않는다.
/// 건강 값·위치·이름·전화번호·댓글 내용·사진은 속성에 넣지 않는다(처리방침).
class Analytics {
  Analytics._();

  static Amplitude? _amplitude;
  static bool _optOut = false;

  /// 수집 거부 중이나 사용자를 비운 뒤 SDK가 버린 속성을 다시 보내려고 마지막 값을 둔다.
  static final _userProperties = <String, Object>{};

  /// SDK가 준비됐는지. 회원 정보·optOut 반영은 수집을 끈 상태에서도 해야 한다.
  static bool get isEnabled => _amplitude != null;

  /// 실제로 보내는 상태인지. 「한 번만 보냄」 기록은 이때만 남겨야 나중에 수집을 켜도 놓치지 않는다.
  static bool get isSending => isEnabled && !_optOut;

  static Future<void> init() async {
    final apiKey = dotenv.maybeGet('AMPLITUDE_API_KEY') ?? '';
    if (apiKey.isEmpty) return;
    // 서버 값을 받기 전 이벤트가 새지 않게 마지막으로 받은 값으로 시작한다.
    final optOut = await AppPreference().getBool(PreferenceKey.analyticsOptOut);
    final amplitude = Amplitude(Configuration(
      apiKey: apiKey,
      optOut: optOut,
      // 회원 번호가 SDK 기본 최소 길이(5)보다 짧아도 버려지지 않게 한다.
      minIdLength: 1,
      // 처리방침상 위치는 보내지 않는다. 기기 위치와 IP로 짐작하는 지역까지 끈다.
      locationListening: false,
      trackingOptions: TrackingOptions(
        ipAddress: false,
        latLag: false,
        city: false,
        region: false,
        dma: false,
        country: false,
        carrier: false,
        // 처리방침의 기기 값은 앱이 만든 무작위 값이라 광고 ID·기기 고유 ID는 보내지 않는다.
        adid: false,
        appSetId: false,
        idfv: false,
      ),
      // 현장 체험 중 7분쯤 앱을 벗어나도 세션이 이어지게 한다.
      minTimeBetweenSessionsMillis: const Duration(minutes: 30).inMilliseconds,
      // 세션 시작·끝은 기본으로 켜져 있다.
      autocapture: const AutocaptureOptions(
        appLifecycles: true,
        screenViews: true,
      ),
    ));
    if (await amplitude.isBuilt) {
      _amplitude = amplitude;
      _optOut = optOut;
    }
  }

  /// [taskNo] 는 현장 체험 과제 번호(1~7).
  /// [occurredAt] 은 앱 밖에서 이미 일어난 일을 나중에 보낼 때의 실제 시각이다.
  static void track(
    String event, {
    int? taskNo,
    Map<String, Object?> props = const {},
    DateTime? occurredAt,
  }) {
    final amplitude = _amplitude;
    if (amplitude == null) return;
    _run(amplitude.track(BaseEvent(
      event,
      timestamp: occurredAt?.millisecondsSinceEpoch,
      // 지난 시각이 현재 세션의 시작·마지막 시각을 바꾸지 않게 세션 밖 이벤트(-1)로 보낸다.
      sessionId: occurredAt == null ? null : -1,
      eventProperties: {
        if (taskNo != null) 'task_no': taskNo,
        ...props,
      },
    )));
  }

  /// 회원의 현재 상태. 이벤트가 아니라 값 하나를 덮어쓰고, 이후 이벤트에 함께 찍힌다.
  static void setUserProperty(String key, Object value) {
    _userProperties[key] = value;
    _run(_amplitude?.identify(Identify()..set(key, value)));
  }

  static void _reapplyUserProperties() {
    if (_userProperties.isEmpty) return;
    final identify = Identify();
    _userProperties.forEach(identify.set);
    _run(_amplitude?.identify(identify));
  }

  static void setUser(int memberId) {
    _run(_amplitude?.setUserId(memberId.toString()));
    _reapplyUserProperties();
  }

  /// 로그아웃·토큰 만료 뒤 다음 사용자와 섞이지 않게 비운다.
  /// 실패해도 로그아웃·화면 이동을 막지 않는다.
  static Future<void> clearUser() async {
    final amplitude = _amplitude;
    if (amplitude == null) return;
    try {
      if (await amplitude.getUserId() != null) await amplitude.reset();
    } catch (e, stack) {
      WiduLog.data.w('Amplitude 사용자 비우기 실패', error: e, stackTrace: stack);
    }
  }

  /// 서버가 내려준 회원별 분석 끄기 값. 다음 실행을 위해 저장한다.
  static void setOptOut(bool optOut) {
    final resumed = _optOut && !optOut;
    _optOut = optOut;
    _run(AppPreference().setBool(PreferenceKey.analyticsOptOut, optOut));
    _run(_amplitude?.setOptOut(optOut));
    if (resumed) _reapplyUserProperties();
  }

  /// 화면 보기 관찰기. 관찰기 하나는 navigator 하나에만 붙으므로 navigator마다 새로 만든다.
  static List<NavigatorObserver> observers() {
    final amplitude = _amplitude;
    return amplitude == null
        ? []
        : [AmplitudeNavigatorObserver(amplitude, routeFilter: _isTracked)];
  }

  /// 안전 확인 화면은 사고 의심 푸시로만 열려 사고 여부가 드러나므로 보내지 않는다.
  /// 이름이 아니라 route로 걸러야 닫힐 때 아래 화면이 다시 기록되는 것도 막는다.
  static bool _isTracked(Route<dynamic>? route) =>
      defaultRouteFilter(route) &&
      route?.settings.name != AppRoute.safetyCheck.name;

  /// 실패 이유. 서버 문구는 개인정보가 섞일 수 있어 보내지 않는다.
  // ponytail: 응답 없는 실패를 모두 network 로 본다. 파싱 오류까지 섞이면 data source 에서 예외 종류를 넘길 것.
  static String failureReason(Failure<dynamic> failure) =>
      failure.statusCode == null
          ? 'network'
          : 'server_${failure.code ?? failure.statusCode}';

  static void _run(Future<void>? future) {
    future?.catchError((Object e, StackTrace stack) {
      WiduLog.data.w('Amplitude 호출 실패', error: e, stackTrace: stack);
    });
  }
}
