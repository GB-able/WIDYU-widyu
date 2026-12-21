part of '../goal_screen.dart';

class _GoalContent extends StatelessWidget {
  const _GoalContent({
    required this.state,
    required this.onRetry,
    required this.onMedicationVerified,
    required this.findRoute,
  });

  final GoalUiState state;
  final VoidCallback onRetry;
  final ValueChanged<MedicationPointResult> onMedicationVerified;
  final ValueChanged<DailyHealthSchedule> findRoute;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) return const _GoalSkeleton();
    if (state.hasError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: _GoalErrorWidget(onRetry: onRetry),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('오늘의 스케줄'),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _ScheduleTimeline(
            medicine: state.medicine,
            visits: state.visits,
            onMedicationVerified: onMedicationVerified,
            findRoute: findRoute,
          ),
        ),
        if (state.hasStepGoal) ...[
          const SizedBox(height: 16),
          const _SectionTitle('오늘의 걸음 수'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: _StepSummary(goal: state.stepGoal, trackView: true),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SkeletonBox(
          width: 110,
          height: 18,
          lineHeight: 27,
          child: Text(
            text,
            style: MyTypo.title4.copyWith(color: MyColor.grey700),
          ),
        ),
      ),
    );
  }
}

class _StepSummary extends ConsumerStatefulWidget {
  const _StepSummary({required this.goal, this.trackView = false});

  final int goal;

  /// 로딩 화면(_GoalSkeleton)의 자리 표시용 카드는 조회로 남기지 않는다.
  final bool trackView;

  @override
  ConsumerState<_StepSummary> createState() => _StepSummaryState();
}

class _StepSummaryState extends ConsumerState<_StepSummary> {
  @override
  void initState() {
    super.initState();
    if (!widget.trackView) return;
    Analytics.track('walk_progress_viewed',
        taskNo: 4, props: {'steps': ref.read(todayStepsProvider)});
  }

  int get goal => widget.goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: MyColor.grey50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const IconTile(type: GoalType.walk, size: 24),
          const SizedBox(width: 16),
          SkeletonBox(
            width: 36,
            height: 16,
            lineHeight: 24,
            child: Text(
              '걷기',
              style: MyTypo.subTitle5.copyWith(color: MyColor.grey700),
            ),
          ),
          const Spacer(),
          SkeletonBox(
            width: 116,
            height: 18,
            lineHeight: 24,
            child: Row(
              spacing: 10,
              children: [
                // 걸음 수는 자주 바뀌므로 숫자만 다시 그린다.
                Consumer(
                  builder: (context, ref, _) => Text(
                    ref.watch(todayStepsProvider).toComma,
                    style: MyTypo.subTitle1.copyWith(color: MyColor.primary),
                  ),
                ),
                Text(
                  '/ ${goal.toComma}',
                  style: MyTypo.subTitle1.copyWith(color: MyColor.grey500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
