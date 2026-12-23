import 'dart:async';


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:widyu/app/route/app_route.dart';
import 'package:widyu/core/analytics/analytics.dart';

void main() {
  testWidgets('안전 확인 화면은 열릴 때도 닫힐 때도 화면 보기로 남기지 않는다', (tester) async {
    final screens = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('amplitude_flutter'),
      (call) async {
        if (call.method == 'track') {
          final event = (call.arguments as Map)['event'] as Map;
          screens.add(
              (event['event_properties'] as Map)['[Amplitude] Screen Name']);
        }
        return null;
      },
    );
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'AMPLITUDE_API_KEY=test');
    await Analytics.init();

    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      navigatorObservers: Analytics.observers(),
      initialRoute: AppRoute.home.name,
      onGenerateInitialRoutes: (name) => [_route(name)],
      onGenerateRoute: (settings) => _route(settings.name!),
    ));
    unawaited(navigator.currentState!.pushNamed(AppRoute.safetyCheck.name));
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(screens, [AppRoute.home.name]);

    unawaited(navigator.currentState!.pushNamed(AppRoute.post.name));
    await tester.pumpAndSettle();
    expect(screens, [AppRoute.home.name, AppRoute.post.name]);
  });
}

Route<void> _route(String name) => MaterialPageRoute(
      settings: RouteSettings(name: name),
      builder: (_) => const SizedBox(),
    );
