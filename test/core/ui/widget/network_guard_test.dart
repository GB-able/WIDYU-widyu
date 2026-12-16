import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/core/ui/widget/network_guard.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required bool online}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        ],
        child: const MaterialApp(home: NetworkGuard(child: Text('본문'))),
      ),
    );
    await tester.pump();
  }

  testWidgets('연결되어 있으면 본문을 보여준다', (tester) async {
    await pump(tester, online: true);
    expect(find.text('본문'), findsOneWidget);
    expect(find.text('네트워크에 연결되어 있지 않아요'), findsNothing);
  });

  testWidgets('끊겨 있으면 미연결 안내를 보여준다', (tester) async {
    await pump(tester, online: false);
    expect(find.text('본문'), findsNothing);
    expect(find.text('네트워크에 연결되어 있지 않아요'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });
}
