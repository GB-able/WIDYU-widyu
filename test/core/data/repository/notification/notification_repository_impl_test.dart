import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:widyu/core/data/repository/notification/notification_repository_impl.dart';
import 'package:widyu/core/data/source/notification/notification_remote_data_source.dart';
import 'package:widyu/core/model/api/api_response.dart';
import 'package:widyu/core/model/notification/notification.dart';
import 'package:widyu/core/model/notification/notification_page.dart';
import 'package:widyu/core/util/refresh_signals.dart';

Notification _n(int id) => Notification(
    notificationId: id, category: 'GOAL', title: '$id', createdAt: '');

ApiResponse<NotificationPage> _page(List<int> ids, {int? next}) => ApiResponse(
      statusCode: 200,
      code: 'OK',
      message: '',
      data: NotificationPage(
        notifications: ids.map(_n).toList(),
        hasNext: next != null,
        nextCursor: next,
      ),
    );

/// 커서별 응답을 정해 두고, 응답 시점을 테스트가 정할 수 있는 가짜 데이터 소스.
class _Source extends Fake implements NotificationRemoteDataSource {
  final pages = <int?, Completer<ApiResponse<NotificationPage>>>{};
  final requested = <int?>[];
  final reads = <int, Completer<ApiResponse<void>>>{};

  @override
  Future<ApiResponse<NotificationPage>> fetchNotificationPage(
    int? cursor, {
    String? category,
  }) {
    expect(category, 'UNREAD');
    requested.add(cursor);
    return (pages[cursor] = Completer()).future;
  }

  @override
  Future<ApiResponse<void>> readNotification(int notificationId) =>
      (reads[notificationId] = Completer()).future;
}

void main() {
  late _Source source;
  late StreamController<void> resumes;
  late NotificationRepositoryImpl repository;
  late List<List<int>> emitted;

  List<int> ids() => repository.currentUnreadNotifications
      .map((it) => it.notificationId)
      .toList();

  setUp(() async {
    source = _Source();
    resumes = StreamController<void>.broadcast();
    repository = NotificationRepositoryImpl(
      remoteDataSource: source,
      signals: RefreshSignals(
        messages: const Stream<RemoteMessage>.empty(),
        resumes: resumes.stream,
      ),
    );
    emitted = [];
    repository.unreadNotifications.listen(
      (list) => emitted.add(list.map((it) => it.notificationId).toList()),
    );
    await pumpEventQueue();
  });

  tearDown(() {
    repository.dispose();
    unawaited(resumes.close());
  });

  test('남은 알림이 적어지면 커서로 다음 페이지를 받아 이어 붙여 목록이 비지 않는다', () async {
    source.pages[null]!.complete(_page([1, 2, 3, 4], next: 4));
    await pumpEventQueue();
    expect(ids(), [1, 2, 3, 4]);
    expect(source.requested, [null]);

    unawaited(repository.readNotification(1));
    expect(ids(), [2, 3, 4]);
    // 읽음 응답을 기다리지 않고 바로 다음 페이지를 요청한다.
    expect(source.requested, [null, 4]);

    unawaited(repository.readNotification(2));
    unawaited(repository.readNotification(3));
    source.pages[4]!.complete(_page([5, 6, 7, 8, 9], next: 9));
    await pumpEventQueue();
    expect(ids(), [4, 5, 6, 7, 8, 9]);
    expect(emitted.where((list) => list.isEmpty), hasLength(1)); // 처음 seed 값뿐
  });

  test('읽음 응답 전에 받은 첫 페이지에는 읽는 중인 알림을 빼고, 실패하면 되돌린다', () async {
    source.pages[null]!.complete(_page([1, 2, 3, 4, 5]));
    await pumpEventQueue();

    final read = repository.readNotification(1);
    unawaited(repository.refreshUnread());
    source.pages[null]!.complete(_page([1, 2, 3, 4, 5]));
    await pumpEventQueue();
    expect(ids(), [2, 3, 4, 5]);

    source.reads[1]!.complete(
      ApiResponse(statusCode: 500, code: 'ERROR', message: 'error'),
    );
    await read;
    expect(ids(), [1, 2, 3, 4, 5]);
  });

  test('다음 페이지 응답 전에 첫 페이지를 다시 받으면 늦은 다음 페이지는 버린다', () async {
    source.pages[null]!.complete(_page([1, 2, 3], next: 3));
    await pumpEventQueue();
    expect(source.requested, [null, 3]);

    unawaited(repository.refreshUnread());
    source.pages[null]!.complete(_page([10, 11, 12, 13]));
    await pumpEventQueue();
    source.pages[3]!.complete(_page([4, 5]));
    await pumpEventQueue();
    expect(ids(), [10, 11, 12, 13]);
  });

  test('조회 중에 온 갱신 신호는 끝난 뒤 한 번만 더 조회하고, 일반 호출은 진행 중인 조회에 합친다', () async {
    unawaited(repository.refreshUnread());
    expect(source.requested, [null]);

    resumes
      ..add(null)
      ..add(null);
    await pumpEventQueue();
    source.pages[null]!.complete(_page([1, 2, 3, 4]));
    await pumpEventQueue();
    expect(source.requested, [null, null]);

    source.pages[null]!.complete(_page([0, 1, 2, 3, 4]));
    await pumpEventQueue();
    expect(source.requested, [null, null]);
    expect(ids(), [0, 1, 2, 3, 4]);
  });
}
