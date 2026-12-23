import 'package:flutter/material.dart';

/// 하단 탭을 옮길 때 새 화면을 탭 순서 방향에서 살짝 밀며 나타나게 한다(토스·카카오톡 탭 전환 참고).
/// 오른쪽 탭으로 가면 새 화면이 오른쪽에서 조금 들어오고, 왼쪽 탭으로 가면 왼쪽에서 들어온다.
/// 나가는 화면은 그대로 두고 새 화면만 그 위에서 또렷해지므로 바탕이 비치며 번쩍이지 않는다.
///
/// go_router의 indexedStack처럼 모든 탭을 살려 두고, 보이지 않는 탭은 Offstage·TickerMode로 끈다.
/// 전환 중에만 나가는 탭과 들어오는 탭을 함께 켠다.
class TabSlideContainer extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  /// 탭이 바뀐 뒤 새 탭 번호로 부른다. 누름뿐 아니라 코드로 옮긴 경우도 포함한다.
  final ValueChanged<int>? onIndexChanged;

  const TabSlideContainer({
    super.key,
    required this.currentIndex,
    required this.children,
    this.onIndexChanged,
  });

  static const _duration = Duration(milliseconds: 200);
  static const _curve = Curves.easeOutCubic;

  /// 화면 폭에 대한 이동 거리 비율. 1.0이면 화면 전체 폭만큼 민다.
  static const _slideFraction = 0.04;

  /// 새 화면이 나타나는 구간(전체 시간 대비)
  static const _fadeInInterval = Interval(0, 0.7, curve: Curves.easeOut);

  @override
  State<TabSlideContainer> createState() => _TabSlideContainerState();
}

class _TabSlideContainerState extends State<TabSlideContainer>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: TabSlideContainer._duration,
    value: 1,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _previousIndex = null);
      }
    });
  late final _slide = CurvedAnimation(
    parent: _controller,
    curve: TabSlideContainer._curve,
  );
  late final _fadeIn = CurvedAnimation(
    parent: _controller,
    curve: TabSlideContainer._fadeInInterval,
  );

  /// 전환 중에 뒤에 남아 있는 탭. 전환이 끝나면 null.
  int? _previousIndex;

  @override
  void didUpdateWidget(TabSlideContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _controller.forward(from: 0);
      widget.onIndexChanged?.call(widget.currentIndex);
    }
  }

  @override
  void dispose() {
    _fadeIn.dispose();
    _slide.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool _isEntering(int index) =>
      _previousIndex != null && index == widget.currentIndex;

  Animation<Offset> _positionOf(int index) {
    if (!_isEntering(index)) return const AlwaysStoppedAnimation(Offset.zero);
    // 오른쪽 탭으로 가면 오른쪽에서, 왼쪽 탭으로 가면 왼쪽에서 들어온다.
    final dx = (widget.currentIndex > _previousIndex! ? 1.0 : -1.0) *
        TabSlideContainer._slideFraction;
    return Tween(begin: Offset(dx, 0), end: Offset.zero).animate(_slide);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.children.length;
    // 새 화면이 나가는 화면 위에 그려지도록 현재 탭을 맨 뒤에 둔다.
    final order = [
      for (var i = 0; i < count; i++)
        if (i != widget.currentIndex) i,
      widget.currentIndex,
    ];
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [for (final i in order) _buildBranch(i)],
        ),
      ),
    );
  }

  Widget _buildBranch(int index) {
    final isCurrent = index == widget.currentIndex;
    final visible = isCurrent || index == _previousIndex;
    // 순서가 바뀌어도 키로 같은 탭을 찾고, 트리 모양을 늘 같게 둬야 브랜치 내비게이터가 다시 만들어지지 않는다.
    return KeyedSubtree(
      key: ValueKey(index),
      child: Offstage(
        offstage: !visible,
        child: TickerMode(
          enabled: visible,
          child: IgnorePointer(
            ignoring: !isCurrent,
            child: FadeTransition(
              opacity: _isEntering(index)
                  ? _fadeIn
                  : const AlwaysStoppedAnimation(1),
              child: SlideTransition(
                position: _positionOf(index),
                child: widget.children[index],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
