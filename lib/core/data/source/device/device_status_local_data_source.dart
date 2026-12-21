abstract class DeviceStatusLocalDataSource {
  /// 하트비트 `phone{}` 중 `battery_pct`·`charging`·`os`·`background_restricted`. 읽지 못한 키는 빠진다.
  Future<Map<String, dynamic>> phoneStatus();

  /// 하트비트 `phone{}` 의 `app_ver`(versionName)·`app_build`(versionCode). 둘 다 문자열이다. 빌드 번호가 비어 있으면 `app_build` 는 빠진다.
  Future<Map<String, dynamic>> appInfo();

  /// `always`·`while_in_use`·`denied`·`denied_forever`·`unknown`.
  Future<String> locationPermission();

  Future<bool> watchConnected();

  /// 지금 연결된 워치 앱이 시작할 때 Data Layer 에 남긴 `device_id`·`app_ver`(versionName)·`app_build`(versionCode 문자열).
  /// 배치를 받기 전에도 읽힌다. 아직 받지 못했거나 읽지 못한 키는 빠진다.
  Future<Map<String, dynamic>> watchAppInfo();

  /// 기본 네트워크 종류(`wifi`·`mobile`·`none`·`other`). 구독 즉시 현재 값을 내고, 같은 값이 반복될 수 있다.
  Stream<String> networkType();
}
