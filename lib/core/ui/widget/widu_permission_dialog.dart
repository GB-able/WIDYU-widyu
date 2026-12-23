import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:widu/core/ui/theme/colors.dart';
import 'package:widu/core/ui/theme/typos.dart';
import 'package:widu/core/ui/widget/widu_dialog.dart';
import 'package:widu/core/ui/widget/widu_text_button.dart';
import 'package:widu/gen/assets.gen.dart';

class WiduPermissionDialog extends StatelessWidget {
  final String description;
  final VoidCallback onConfirm;
  final VoidCallback onDismiss;

  const WiduPermissionDialog({
    super.key,
    required this.description,
    required this.onConfirm,
    required this.onDismiss,
  });

  static Future<bool> show(
    BuildContext context, {
    required String description,
  }) async {
    if (!context.mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WiduPermissionDialog(
        description: description,
        onConfirm: () => dialogContext.pop(true),
        onDismiss: () => dialogContext.pop(false),
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WiduDialog(
      contentPadding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Assets.images.img94Warning.image(
            width: 94,
            height: 94,
          ),
          const SizedBox(height: 8),
          Text(
            '서비스 이용을 위해\n권한이 필요해요',
            style: MyTypo.title1,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: MyTypo.body1.copyWith(color: MyColor.grey600),
            textAlign: TextAlign.center,
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: WiduTextButton(
                  onTap: onDismiss,
                  text: '나중에 하기',
                  backgroundColor: MyColor.grey100,
                  textColor: MyColor.grey800,
                ),
              ),
              Expanded(
                child: WiduTextButton(
                  onTap: onConfirm,
                  text: '설정으로 이동',
                ),
              )
            ],
          )
        ],
      ),
    );
  }
}
