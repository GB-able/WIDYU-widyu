import 'package:widyu/core/model/api/api_result.dart';
import 'package:widyu/core/model/notification/notification.dart';
import 'package:widyu/core/model/notification/notification_category.dart';
import 'package:widyu/core/model/notification/notification_page.dart';
import 'package:widyu/core/model/notification/notification_setting.dart';

abstract class NotificationRepository {
  Future<ApiResult<List<NotificationSetting>>> fetchNotificationSettings();

  Future<ApiResult<NotificationSetting>> updateNotificationSettings(
      NotificationSetting setting);

  Future<ApiResult<NotificationPage>> fetchNotificationPage(int? cursor,
      {String? category});
  Future<ApiResult<List<NotificationCategory>>> fetchNotificationCategories();

  /// 안 읽은 알림 목록에 있으면 먼저 빼고, 서버 처리가 실패하면 원래 자리에 되돌린다.
  Future<ApiResult<void>> readNotification(int notificationId);

  /// 안 읽은 알림 첫 페이지. 구독 시 최신 값을 먼저 받는다.
  /// 홈 배너와 모든 앱 바의 알림 뱃지가 이 값을 함께 본다.
  Stream<List<Notification>> get unreadNotifications;
  List<Notification> get currentUnreadNotifications;

  /// 조회 중에 다시 부르면 진행 중인 조회 결과를 같이 기다린다. 성공 여부를 돌려준다.
  Future<bool> refreshUnread();

  Future<ApiResult<void>> registerFcmToken(String token);

  Future<ApiResult<void>> deactivateFcmToken(String token);

  void dispose();
}
