part of '../my_page_screen.dart';

/// 로그아웃 전에 한 번 더 확인받는 dialog. 로그아웃을 누른 경우에만 true를 반환한다.
class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  static Future<bool> show(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _LogoutDialog(),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WidyuDialog(
      // 닫기 버튼 줄(20) + 간격(24)만큼 내용을 내린다.
      contentPadding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
      onClose: () => context.pop(false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Assets.images.img112Warning.image(width: 111, height: 111),
          const SizedBox(height: 8),
          Text(
            '로그아웃 하시겠어요?',
            style: MyTypo.title1.copyWith(color: MyColor.black),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '언제든 다시 로그인하여\n위듀 서비스를 이용하실 수 있어요.',
            style: MyTypo.body1.copyWith(color: MyColor.black),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: WidyuTextButton(
                  onTap: () => context.pop(false),
                  text: '취소',
                ),
              ),
              Expanded(
                child: WidyuTextButton(
                  onTap: () => context.pop(true),
                  text: '로그아웃',
                  backgroundColor: MyColor.grey100,
                  textColor: MyColor.grey800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
