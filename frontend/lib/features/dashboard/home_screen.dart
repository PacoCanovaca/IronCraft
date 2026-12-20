import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/dashboard/dashboard_models.dart';
import 'package:ironcraft/features/dashboard/dashboard_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/sessions/start_workout_launcher.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting(String? fullName) {
    final trimmed = fullName?.trim() ?? '';
    if (trimmed.isEmpty) return AppStrings.homeGreetingPrefix;
    final firstName = trimmed.split(RegExp(r'\s+')).first;
    return '${AppStrings.homeGreetingPrefix}, $firstName';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final user = ref.watch(authProvider).user;
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final isWide = screenWidth >= 920;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    return AppNavShell(
      activeSection: NavSection.home,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          isCompact ? 20 : 28,
          horizontalPadding,
          screenWidth < 500 ? 104 : 40,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Greeting header
                Semantics(
                  header: true,
                  child: Text(
                    _greeting(user?.fullName),
                    style: isCompact
                        ? theme.textTheme.headlineMedium
                        : theme.textTheme.displaySmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.homeSubtitle,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),

                // Block 1: Quick Access cards (Exercises, Routines, Sessions)
                _QuickAccessGrid(
                  isCompact: isCompact,
                  tokens: tokens,
                  onExercisesTap: () => context.go('/exercises'),
                  onRoutinesTap: () => context.go('/routines'),
                  onSessionsTap: () => context.go('/sessions'),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Blocks 2 & 3: Top Exercises + Recent Routines
                summaryAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.brand),
                    ),
                  ),
                  error: (_, _) => Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: tokens.card,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.dashboardLoadError,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () =>
                              ref.invalidate(dashboardSummaryProvider),
                          child: Text(AppStrings.retryButton),
                        ),
                      ],
                    ),
                  ),
                  data: (summary) {
                    final topExercisesCard = _TopExercisesCard(
                      items: summary.topExercises,
                      tokens: tokens,
                      onExerciseTap: (item) =>
                          context.go('/exercises/${item.slug}'),
                    );
                    final recentRoutinesCard = _RecentRoutinesCard(
                      routines: summary.recentRoutines,
                      tokens: tokens,
                      onViewAll: () => context.go('/routines'),
                      onCreateNew: () => context.go('/routines/new'),
                      onOpenRoutine: (r) =>
                          context.go('/routines/${r.id}', extra: r),
                      onStartRoutine: (r) =>
                          launchWorkoutForRoutine(context, ref, r),
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: topExercisesCard),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(child: recentRoutinesCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        topExercisesCard,
                        const SizedBox(height: AppSpacing.lg),
                        recentRoutinesCard,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAccessGrid extends StatelessWidget {
  const _QuickAccessGrid({
    required this.isCompact,
    required this.tokens,
    required this.onExercisesTap,
    required this.onRoutinesTap,
    required this.onSessionsTap,
  });

  final bool isCompact;
  final AppThemeTokens tokens;
  final VoidCallback onExercisesTap;
  final VoidCallback onRoutinesTap;
  final VoidCallback onSessionsTap;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _QuickAccessCard(
        cardKey: const Key('quick_access_exercises'),
        identifier: 'quick-access-exercises',
        title: AppStrings.navExercises,
        description: AppStrings.quickExercisesDesc,
        icon: Icons.fitness_center_rounded,
        accent: AppColors.brand,
        tokens: tokens,
        onTap: onExercisesTap,
      ),
      _QuickAccessCard(
        cardKey: const Key('quick_access_routines'),
        identifier: 'quick-access-routines',
        title: AppStrings.navRoutines,
        description: AppStrings.quickRoutinesDesc,
        icon: Icons.calendar_view_week_outlined,
        accent: tokens.info,
        tokens: tokens,
        onTap: onRoutinesTap,
      ),
      _QuickAccessCard(
        cardKey: const Key('quick_access_sessions'),
        identifier: 'quick-access-sessions',
        title: AppStrings.navSessions,
        description: AppStrings.quickSessionsDesc,
        icon: Icons.history_rounded,
        accent: tokens.warning,
        tokens: tokens,
        onTap: onSessionsTap,
      ),
    ];

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            cards[i],
            if (i < cards.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    }

    return Row(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          Expanded(child: cards[i]),
          if (i < cards.length - 1) const SizedBox(width: 16),
        ],
      ],
    );
  }
}

class _QuickAccessCard extends StatefulWidget {
  const _QuickAccessCard({
    required this.cardKey,
    required this.identifier,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.tokens,
    required this.onTap,
  });

  final Key cardKey;
  final String identifier;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_QuickAccessCard> createState() => _QuickAccessCardState();
}

class _QuickAccessCardState extends State<_QuickAccessCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final accent = widget.accent;

    return Semantics(
      identifier: widget.identifier,
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: widget.cardKey,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: tokens.card,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(
                color: _hovered ? accent : tokens.border,
                width: _hovered ? 1.5 : 1.0,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                  ),
                  child: Icon(widget.icon, color: accent, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: AppTypography.title.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: _hovered ? accent : AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopExercisesCard extends StatelessWidget {
  const _TopExercisesCard({
    required this.items,
    required this.tokens,
    required this.onExerciseTap,
  });

  final List<TopExerciseItem> items;
  final AppThemeTokens tokens;
  final ValueChanged<TopExerciseItem> onExerciseTap;

  @override
  Widget build(BuildContext context) {
    final maxSessions = items.isEmpty
        ? 1
        : items
            .map((e) => e.sessionsCount)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1, 100000);

    return Container(
      key: const Key('home_top_exercises_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: AppColors.brand,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.topExercisesTitle,
                      style: AppTypography.title.copyWith(fontSize: 18),
                    ),
                    Text(
                      AppStrings.topExercisesSubtitle,
                      style: AppTypography.body.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.insights_rounded,
                    size: 32,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.noTopExercisesYet,
                    style: AppTypography.bodyPrimary,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.noTopExercisesHint,
                    style: AppTypography.body.copyWith(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              _TopExerciseRow(
                rank: i + 1,
                item: items[i],
                ratio: items[i].sessionsCount / maxSessions,
                tokens: tokens,
                onTap: () => onExerciseTap(items[i]),
              ),
              if (i < items.length - 1) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _TopExerciseRow extends StatelessWidget {
  const _TopExerciseRow({
    required this.rank,
    required this.item,
    required this.ratio,
    required this.tokens,
    required this.onTap,
  });

  final int rank;
  final TopExerciseItem item;
  final double ratio;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final thumb = item.thumbnailUrl;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        key: Key('top_exercise_row_${item.slug}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '#$rank',
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        color: rank == 1
                            ? AppColors.brand
                            : AppColors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tokens.card,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: tokens.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: thumb != null
                        ? Image.network(
                            thumb,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.fitness_center_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          )
                        : const Icon(
                            Icons.fitness_center_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(fontSize: 14),
                        ),
                        Text(
                          item.muscleGroupLabel,
                          style: AppTypography.body.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${item.sessionsCount} ${AppStrings.sessionsCountSuffix}',
                        style: AppTypography.mono.copyWith(
                          fontSize: 11,
                          color: AppColors.brand,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        '${item.completedSetsCount} ${AppStrings.setsProgressSuffix}',
                        style: AppTypography.mono.copyWith(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0.08, 1.0),
                  minHeight: 4,
                  backgroundColor: tokens.border,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.brand),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentRoutinesCard extends StatelessWidget {
  const _RecentRoutinesCard({
    required this.routines,
    required this.tokens,
    required this.onViewAll,
    required this.onCreateNew,
    required this.onOpenRoutine,
    required this.onStartRoutine,
  });

  final List<RoutineModel> routines;
  final AppThemeTokens tokens;
  final VoidCallback onViewAll;
  final VoidCallback onCreateNew;
  final ValueChanged<RoutineModel> onOpenRoutine;
  final ValueChanged<RoutineModel> onStartRoutine;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('home_recent_routines_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_view_week_outlined,
                color: tokens.info,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.recentRoutinesTitle,
                      style: AppTypography.title.copyWith(fontSize: 18),
                    ),
                    Text(
                      AppStrings.recentRoutinesSubtitle,
                      style: AppTypography.body.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                child: Text(AppStrings.viewAllLink),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (routines.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                children: [
                  Text(
                    AppStrings.noRoutinesYet,
                    style: AppTypography.bodyPrimary,
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: onCreateNew,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(AppStrings.newRoutineButton),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < routines.length; i++) ...[
              _RecentRoutineRow(
                routine: routines[i],
                tokens: tokens,
                onTap: () => onOpenRoutine(routines[i]),
                onStart: () => onStartRoutine(routines[i]),
              ),
              if (i < routines.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _RecentRoutineRow extends StatelessWidget {
  const _RecentRoutineRow({
    required this.routine,
    required this.tokens,
    required this.onTap,
    required this.onStart,
  });

  final RoutineModel routine;
  final AppThemeTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        key: Key('home_routine_row_${routine.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${routine.blocks.length} ${AppStrings.blocksLabel} · ${routine.totalExercises} ${AppStrings.exercisesLabel}',
                      style: AppTypography.mono.copyWith(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                identifier: 'home-start-routine-${routine.id}',
                button: true,
                child: ElevatedButton.icon(
                  key: Key('home_start_routine_${routine.id}'),
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow_rounded, size: 16),
                  label: Text(AppStrings.startShortButton),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    textStyle: AppTypography.label.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
