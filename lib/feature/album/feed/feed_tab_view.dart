import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:widu/app/route/app_route.dart';
import 'package:widu/core/di/providers.dart';
import 'package:widu/core/ui/theme/colors.dart';
import 'package:widu/core/ui/widget/custom_error_widget.dart';
import 'package:widu/core/ui/widget/custom_loading_widget.dart';
import 'package:widu/core/ui/widget/refreshable_empty.dart';
import 'package:widu/core/util/infinite_scroll.dart';
import 'package:widu/feature/album/feed/feed_tab_view_model.dart';
import 'package:widu/feature/album/widget/album_empty_widget.dart';
import 'package:widu/feature/album/widget/feed_widget.dart';
import 'package:widu/feature/album/widget/retry_widget.dart';
import 'package:widu/feature/album/widget/unlock_dialog.dart';

part 'widget/feed_list.dart';

class FeedTabView extends StatelessWidget {
  const FeedTabView({super.key});

  @override
  Widget build(BuildContext context) => const _FeedList();
}
