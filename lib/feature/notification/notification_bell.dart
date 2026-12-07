import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:widyu/app/route/app_route.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/gen/assets.gen.dart';

/// 앱 바 알림 아이콘. 안 읽은 알림이 있으면 빨간 점이 붙은 아이콘을 보여 준다.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(notificationRepositoryProvider);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => context.push(AppRoute.notification.path),
      child: StreamBuilder(
        stream: repository.unreadNotifications,
        initialData: repository.currentUnreadNotifications,
        builder: (context, snapshot) {
          final icon = snapshot.requireData.isNotEmpty
              ? Assets.icons.ic24NotificationBadge
              : Assets.icons.ic24Notification;
          return icon.svg(
            width: 24,
            height: 24,
            colorMapper: _TintExceptBadge(color),
          );
        },
      ),
    );
  }
}

/// WiduIcon의 색 입히기와 같지만 뱃지의 빨간 점은 그대로 둔다.
/// 로더 캐시 키에 들어가므로 같은 색이면 같다고 비교되어야 다시 파싱하지 않는다.
class _TintExceptBadge extends ColorMapper {
  const _TintExceptBadge(this.color);

  static const _badge = Color(0xFFE41F10);

  final Color color;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) =>
      color == _badge
          ? color
          : this.color.withValues(alpha: this.color.a * color.a);

  @override
  bool operator ==(Object other) =>
      other is _TintExceptBadge && other.color == color;

  @override
  int get hashCode => color.hashCode;
}
