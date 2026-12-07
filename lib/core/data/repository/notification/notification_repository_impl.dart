import 'dart:async';

import 'package:rxdart/rxdart.dart';
import 'package:widyu/core/data/repository/notification/notification_repository.dart';
import 'package:widyu/core/data/source/notification/notification_remote_data_source.dart';
import 'package:widyu/core/log/log.dart';
import 'package:widyu/core/model/api/api_result.dart';
import 'package:widyu/core/model/notification/notification.dart';
import 'package:widyu/core/model/notification/notification_category.dart';
import 'package:widyu/core/model/notification/notification_page.dart';
import 'package:widyu/core/model/notification/notification_setting.dart';
import 'package:widyu/core/util/extension/api_result_extension.dart';
import 'package:widyu/core/util/refresh_signals.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;
  late final StreamSubscription<void> _refreshes;

  NotificationRepositoryImpl({
    required NotificationRemoteDataSource remoteDataSource,
    required RefreshSignals signals,
  }) : _remoteDataSource = remoteDataSource {
    // 화면에 보이는 푸시가 오거나 앱이 다시 활성화되면 안 읽은 알림을 다시 받는다.
    _refreshes = Rx.merge<void>([
      signals.messages.where((message) => message.notification != null),
      signals.resumes,
    ]).listen((_) => unawaited(refreshUnread()));
    // 세션에서 처음 읽힐 때 생성되므로 바로 불러와 둔다. (홈이 아닌 탭에서 시작해도 뱃지가 보이도록)
    unawaited(Future.microtask(refreshUnread));
  }

  // 읽음 처리로 빼는 즉시 배너와 뱃지에 반영되도록 동기로 전달한다.
  final _unread =
      BehaviorSubject<List<Notification>>.seeded(const [], sync: true);
  Future<bool>? _fetchingUnread;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    unawaited(_refreshes.cancel());
    _unread.close();
  }

  @override
  Stream<List<Notification>> get unreadNotifications => _unread.stream;

  @override
  List<Notification> get currentUnreadNotifications => _unread.value;

  void _emitUnread(List<Notification> notifications) {
    if (_disposed) return;
    _unread.add(notifications);
  }

  @override
  Future<bool> refreshUnread() => _fetchingUnread ??=
      _fetchUnread().whenComplete(() => _fetchingUnread = null);

  Future<bool> _fetchUnread() async {
    if (_disposed) return false;
    final result = await fetchNotificationPage(null, category: 'UNREAD');
    if (_disposed || result is! Success) return false;

    _emitUnread((result as Success<NotificationPage>).data.notifications);
    return true;
  }

  @override
  Future<ApiResult<List<NotificationSetting>>>
      fetchNotificationSettings() async =>
          _remoteDataSource.fetchNotificationSettings().toApiResult();

  @override
  Future<ApiResult<NotificationSetting>> updateNotificationSettings(
          NotificationSetting setting) async =>
      _remoteDataSource.updateNotificationSetting(setting).toApiResult();

  @override
  Future<ApiResult<NotificationPage>> fetchNotificationPage(int? cursor,
          {String? category}) async =>
      _remoteDataSource
          .fetchNotificationPage(cursor, category: category)
          .toApiResult();

  @override
  Future<ApiResult<List<NotificationCategory>>>
      fetchNotificationCategories() async =>
          _remoteDataSource.fetchNotificationCategories().toApiResult();

  @override
  Future<ApiResult<void>> readNotification(int notificationId) async {
    final unread = currentUnreadNotifications;
    final index =
        unread.indexWhere((it) => it.notificationId == notificationId);
    final removed = index == -1 ? null : unread[index];
    if (removed != null) _emitUnread([...unread]..removeAt(index));

    final result =
        await _remoteDataSource.readNotification(notificationId).toApiResult();
    if (result is Success) {
      WiduLog.data.i('알림 읽음 처리 성공 notificationId=$notificationId');
      // 첫 페이지를 다 읽었어도 뒤에 안 읽은 알림이 남아 있을 수 있다.
      if (removed != null && currentUnreadNotifications.isEmpty) {
        unawaited(refreshUnread());
      }
      return result;
    }
    if (removed != null && !_disposed) {
      final latest = currentUnreadNotifications;
      _emitUnread([...latest]..insert(index.clamp(0, latest.length), removed));
    }
    return result;
  }

  @override
  Future<ApiResult<void>> registerFcmToken(String token) async =>
      _remoteDataSource.registerFcmToken(token).toApiResult();

  @override
  Future<ApiResult<void>> deactivateFcmToken(String token) async =>
      _remoteDataSource.deactivateFcmToken(token).toApiResult();
}
