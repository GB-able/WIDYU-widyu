import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:widyu/core/data/source/device/device_status_local_data_source.dart';
import 'package:widyu/core/log/log.dart';

class DeviceStatusLocalDataSourceImpl implements DeviceStatusLocalDataSource {
  static const _channel = MethodChannel('com.widucorp.widu/device_status');
  static const _networkTypeChannel =
      EventChannel('com.widucorp.widu/network_type');

  @override
  Future<Map<String, dynamic>> phoneStatus() async {
    try {
      final status =
          await _channel.invokeMapMethod<String, dynamic>('phoneStatus');
      return {...?status}..removeWhere((_, value) => value == null);
    } on PlatformException catch (error) {
      WiduLog.data.w('폰 상태 조회 실패 code=${error.code}');
    } on MissingPluginException {
      WiduLog.data.w('폰 상태 채널 없음');
    }
    return {};
  }

  @override
  Future<Map<String, dynamic>> appInfo() async {
    final info = await PackageInfo.fromPlatform();
    final build = int.tryParse(info.buildNumber);
    return {'app_ver': info.version, if (build != null) 'app_build': build};
  }

  @override
  Future<String> locationPermission() async =>
      switch (await Geolocator.checkPermission()) {
        LocationPermission.always => 'always',
        LocationPermission.whileInUse => 'while_in_use',
        LocationPermission.denied => 'denied',
        LocationPermission.deniedForever => 'denied_forever',
        LocationPermission.unableToDetermine => 'unknown',
      };

  @override
  Future<bool> watchConnected() async {
    try {
      return await _channel.invokeMethod<bool>('watchConnected') ?? false;
    } on PlatformException catch (error) {
      WiduLog.data.w('워치 연결 조회 실패 code=${error.code}');
    } on MissingPluginException {
      WiduLog.data.w('폰 상태 채널 없음');
    }
    return false;
  }

  @override
  Future<Map<String, dynamic>> watchAppInfo() async {
    try {
      final info =
          await _channel.invokeMapMethod<String, dynamic>('watchAppInfo');
      return {...?info}..removeWhere((_, value) => value == null);
    } on PlatformException catch (error) {
      WiduLog.data.w('워치 앱 버전 조회 실패 code=${error.code}');
    } on MissingPluginException {
      WiduLog.data.w('폰 상태 채널 없음');
    }
    return {};
  }

  @override
  Stream<String> networkType() => _networkTypeChannel
      .receiveBroadcastStream()
      .map((type) => type as String);
}
