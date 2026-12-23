import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:widyu/app/route/app_route.dart';
import 'package:widyu/core/analytics/analytics.dart';
import 'package:widyu/core/di/providers.dart';
import 'package:widyu/core/ui/theme/colors.dart';
import 'package:widyu/core/ui/theme/typos.dart';
import 'package:widyu/core/ui/widget/bot_nav.dart';
import 'package:widyu/core/ui/widget/custom_app_bar.dart';
import 'package:widyu/core/ui/widget/network_guard.dart';
import 'package:widyu/core/ui/widget/widu_icon.dart';
import 'package:widyu/feature/album/calendar/calendar_tab_view.dart';
import 'package:widyu/feature/album/feed/feed_tab_view.dart';
import 'package:widyu/feature/album/photo/photo_tab_view.dart';
import 'package:widyu/feature/notification/notification_bell.dart';
import 'package:widyu/gen/assets.gen.dart';

class AlbumScreen extends ConsumerStatefulWidget {
  const AlbumScreen({super.key});

  @override
  ConsumerState<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends ConsumerState<AlbumScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final repository = ref.read(albumRepositoryProvider);
      repository.loadLikedAlbumIds();
      repository.loadUnlockedAlbumIds();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        canBack: false,
        title: '앨범 위듀',
        actions: [
          NotificationBell(color: MyColor.grey600),
        ],
      ),
      body: NetworkGuard(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(
                bottom: BotNav.height + MediaQuery.of(context).padding.bottom),
            child: Column(
              children: [
                TabBar(
                  controller: _tabController,
                  indicator: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: MyColor.primary, width: 3),
                    ),
                  ),
                  indicatorSize: TabBarIndicatorSize.label,
                  labelColor: MyColor.primary,
                  unselectedLabelColor: MyColor.grey500,
                  labelStyle: MyTypo.tab,
                  unselectedLabelStyle: MyTypo.tab,
                  tabs: const [
                    Tab(text: '피드'),
                    Tab(text: '앨범'),
                    Tab(text: '캘린더'),
                  ],
                  overlayColor: WidgetStateProperty.all(MyColor.grey100),
                  dividerColor: Colors.transparent,
                  dividerHeight: 0,
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: const [
                      _KeepAlive(child: FeedTabView()),
                      _KeepAlive(child: PhotoTabView()),
                      _KeepAlive(child: CalendarTabView()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(
          right: 4,
          bottom: BotNav.height + 18,
        ), // [NOTICE] 실제위치(34) - 기본 위치(16)
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(30),
          color: MyColor.primary,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () {
              Analytics.track('upload_started', taskNo: 7);
              context.push(AppRoute.selectPhoto.path);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  WiduIcon(icon: Assets.icons.ic13Plus, width: 13),
                  Text(
                    '올리기',
                    style: MyTypo.button.copyWith(color: MyColor.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
