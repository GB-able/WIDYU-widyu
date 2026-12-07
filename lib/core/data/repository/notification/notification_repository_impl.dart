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
    ]).listen((_) => _refreshUnreadAfterChange());
    // 세션에서 처음 읽힐 때 생성되므로 바로 불러와 둔다. (홈이 아닌 탭에서 시작해도 뱃지가 보이도록)
    unawaited(Future.microtask(refreshUnread));
  }

  /// 남은 안 읽은 알림이 이 개수 이하가 되면 다음 페이지를 미리 받는다.
  /// 비기 전에 이어 붙여 배너와 뱃지가 깜빡이지 않게 한다.
  static const _prefetchThreshold = 3;

  // 읽음 처리로 빼는 즉시 배너와 뱃지에 반영되도록 동기로 전달한다.
  final _unread =
      BehaviorSubject<List<Notification>>.seeded(const [], sync: true);
  Future<bool>? _fetchingUnread;
  bool _refreshQueued = false;
  Future<void>? _fetchingMoreUnread;
  int? _nextUnreadCursor;
  // 첫 페이지를 다시 받을 때마다 올라간다. 그 전에 시작한 다음 페이지 응답은 버린다.
  int _unreadGeneration = 0;
  // 읽음 요청이 끝나지 않은 알림. 그 사이 받은 응답에 섞여 다시 보이지 않게 뺀다.
  final _reading = <int>{};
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
  Future<bool> refreshUnread() =>
      _fetchingUnread ??= _fetchUnread().whenComplete(() {
        _fetchingUnread = null;
        if (_refreshQueued && !_disposed) {
          _refreshQueued = false;
          unawaited(refreshUnread());
        } else {
          _prefetchUnreadIfLow();
        }
      });

  /// 새 알림이 생겼을 수 있을 때 부른다. 진행 중인 조회는 그 전에 보낸 요청이라
  /// 새 알림이 빠졌을 수 있으므로, 끝난 뒤 한 번 더 받는다. 여러 번 와도 한 번으로 합친다.
  void _refreshUnreadAfterChange() {
    if (_fetchingUnread != null) {
      _refreshQueued = true;
    } else {
      unawaited(refreshUnread());
    }
  }

  Future<bool> _fetchUnread() async {
    if (_disposed) return false;
    final generation = ++_unreadGeneration;
    final result = await fetchNotificationPage(null, category: 'UNREAD');
    if (_disposed || generation != _unreadGeneration || result is! Success) {
      return false;
    }

    final page = (result as Success<NotificationPage>).data;
    _nextUnreadCursor = page.hasNext ? page.nextCursor : null;
    _emitUnread(_withoutReading(page.notifications));
    return true;
  }

  void _prefetchUnreadIfLow() {
    if (_disposed ||
        _nextUnreadCursor == null ||
        _fetchingUnread != null ||
        _fetchingMoreUnread != null ||
        currentUnreadNotifications.length > _prefetchThreshold) {
      return;
    }
    _fetchingMoreUnread = _fetchMoreUnread(_nextUnreadCursor!)
        .whenComplete(() => _fetchingMoreUnread = null);
  }

  Future<void> _fetchMoreUnread(int cursor) async {
    final generation = _unreadGeneration;
    final result = await fetchNotificationPage(cursor, category: 'UNREAD');
    if (_disposed || generation != _unreadGeneration || result is! Success) {
      return;
    }

    final page = (result as Success<NotificationPage>).data;
    _nextUnreadCursor = page.hasNext ? page.nextCursor : null;
    final current = currentUnreadNotifications;
    final shown = current.map((it) => it.notificationId).toSet();
    _emitUnread([
      ...current,
      ..._withoutReading(page.notifications)
          .where((it) => !shown.contains(it.notificationId)),
    ]);
    // 받은 페이지가 읽는 중인 알림뿐이었으면 남은 개수가 여전히 적다.
    scheduleMicrotask(_prefetchUnreadIfLow);
  }

  List<Notification> _withoutReading(List<Notification> notifications) =>
      notifications
          .where((it) => !_reading.contains(it.notificationId))
          .toList();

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
    _reading.add(notificationId);
    if (removed != null) {
      _emitUnread([...unread]..removeAt(index));
      _prefetchUnreadIfLow();
    }

    final result =
        await _remoteDataSource.readNotification(notificationId).toApiResult();
    _reading.remove(notificationId);
    if (result is Success) {
      WiduLog.data.i('알림 읽음 처리 성공 notificationId=$notificationId');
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
