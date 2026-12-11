import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/core/ui/theme/colors.dart';
import 'package:widyu/core/ui/theme/typos.dart';
import 'package:widyu/core/ui/widget/widu_icon.dart';
import 'package:widyu/core/ui/widget/widyu_text_button.dart';
import 'package:widyu/gen/assets.gen.dart';

/// 네트워크가 끊겨 있으면 [child] 대신 미연결 안내를 보여준다.
///
/// 앱 바·하단 탭 바는 남기도록 Scaffold.body 를 감싼다.
class NetworkGuard extends ConsumerWidget {
  const NetworkGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 확인 전·확인 실패는 연결된 것으로 본다. 실제 요청 실패는 각 화면이 처리한다.
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    if (isOnline) return child;

    return ColoredBox(
      color: MyColor.grey50,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 24,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: MyColor.orange100,
                shape: BoxShape.circle,
              ),
              child: WiduIcon(icon: Assets.icons.ic48WifiOff),
            ),
            Column(
              spacing: 8,
              children: [
                Text(
                  '네트워크에 연결되어 있지 않아요',
                  style: MyTypo.title4.copyWith(color: MyColor.grey900),
                ),
                Text(
                  '연결 상태를 확인하고 다시 시도해주세요',
                  style: MyTypo.body2.copyWith(color: MyColor.grey600),
                ),
              ],
            ),
            SizedBox(
              width: 160,
              child: WidyuTextButton(
                // 다시 확인하는 동안 이전 값(false)이 유지되어 화면이 깜빡이지 않는다.
                onTap: () => ref.invalidate(isOnlineProvider),
                text: '다시 시도',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
