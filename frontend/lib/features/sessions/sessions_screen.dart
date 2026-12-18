import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/sessions/workout_session_models.dart';
import 'package:ironcraft/features/sessions/workout_session_provider.dart';
import 'package:material_ui/material_ui.dart';

class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  final Set<String> _expandedIds = <String>{};

  void _toggle(String sessionId) {
    setState(() {
      if (!_expandedIds.remove(sessionId)) {
        _expandedIds.add(sessionId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final sessionsAsync = ref.watch(workoutSessionsProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    return AppNavShell(
      activeSection: NavSection.sessions,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isCompact ? 20 : 28,
                    horizontalPadding,
                    20,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                AppStrings.sessionsTitle,
                                style: isCompact
                                    ? theme.textTheme.headlineMedium
                                    : theme.textTheme.displaySmall,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppStrings.sessionsSubtitle,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        if (sessionsAsync.value != null)
                          Builder(
                            builder: (_) {
                              final completedCount = sessionsAsync.value!
                                  .where((s) => s.status == 'completed')
                                  .length;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.brand.withValues(alpha: 0.12),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(
                                    color:
                                        AppColors.brand.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  '$completedCount ${AppStrings.sessionsCountSuffix}',
                                  style: AppTypography.mono.copyWith(
                                    color: AppColors.brand,
                                    fontSize: 12,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          ...sessionsAsync.when(
            loading: () => [
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
              ),
            ],
            error: (_, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.sessionsLoadError,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () =>
                              ref.invalidate(workoutSessionsProvider),
                          child: const Text(AppStrings.retryButton),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            data: (allSessions) {
              final sessions = allSessions
                  .where((s) => s.status == 'completed')
                  .toList();
              if (sessions.isEmpty) {
                return [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              size: 44,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              AppStrings.noSessionsYet,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppStrings.noSessionsHint,
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ];
              }

              return [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    4,
                    horizontalPadding,
                    screenWidth < 500 ? 104 : AppSpacing.xl,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          key: const Key('sessions_list'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < sessions.length; i++) ...[
                              _SessionHistoryCard(
                                session: sessions[i],
                                tokens: tokens,
                                expanded: _expandedIds.contains(sessions[i].id),
                                onToggle: () => _toggle(sessions[i].id),
                              ),
                              if (i < sessions.length - 1)
                                const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _SessionHistoryCard extends StatelessWidget {
  const _SessionHistoryCard({
    required this.session,
    required this.tokens,
    required this.expanded,
    required this.onToggle,
  });

  final WorkoutSessionModel session;
  final AppThemeTokens tokens;
  final bool expanded;
  final VoidCallback onToggle;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final month = _months[local.month - 1];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$month ${local.day}, ${local.year} · $hh:$mm';
  }

  String _formatDuration(int? seconds) {
    if (seconds == null || seconds <= 0) return '00:00';
    final hrs = seconds ~/ 3600;
    final mins = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    final mm = mins.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    if (hrs > 0) return '${hrs.toString().padLeft(2, '0')}:$mm:$ss';
    return '$mm:$ss';
  }

  String _formatWeight(double? w) {
    if (w == null) return 'BW';
    return w % 1 == 0 ? '${w.toStringAsFixed(0)} kg' : '${w.toStringAsFixed(1)} kg';
  }

  List<List<SessionLogModel>> _groupExercises(List<SessionLogModel> logs) {
    final Map<String, List<SessionLogModel>> byEx = {};
    final List<String> order = [];
    for (final log in logs) {
      final key = '${log.workoutBlockId ?? ''}:${log.exerciseId}';
      if (!byEx.containsKey(key)) {
        byEx[key] = [];
        order.add(key);
      }
      byEx[key]!.add(log);
    }
    return [for (final k in order) byEx[k]!];
  }

  String _exerciseRangeSummary(List<SessionLogModel> logs) {
    final count = logs.length;
    final reps = logs.map((l) => l.repsCompleted).whereType<int>().toList();
    String repsPart;
    if (reps.isEmpty) {
      repsPart = '$count sets';
    } else {
      final minR = reps.reduce((a, b) => a < b ? a : b);
      final maxR = reps.reduce((a, b) => a > b ? a : b);
      repsPart = minR == maxR ? '$count × $minR' : '$count × $minR-$maxR';
    }

    final weights = logs.map((l) => l.weightKg).whereType<double>().toList();
    if (weights.isEmpty || weights.every((w) => w <= 0)) return repsPart;
    final minW = weights.reduce((a, b) => a < b ? a : b);
    final maxW = weights.reduce((a, b) => a > b ? a : b);
    String fmt(double v) =>
        v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    final weightPart =
        minW == maxW ? '${fmt(minW)} kg' : '${fmt(minW)}-${fmt(maxW)} kg';
    return '$repsPart · $weightPart';
  }

  @override
  Widget build(BuildContext context) {
    final exerciseGroups = _groupExercises(session.logs);

    return Container(
      key: Key('session_card_${session.id}'),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: expanded
              ? AppColors.brand.withValues(alpha: 0.55)
              : tokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              key: Key('session_header_${session.id}'),
              onTap: onToggle,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.name,
                            style: AppTypography.title.copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _formatDate(
                                      session.completedAt ?? session.startedAt,
                                    ),
                                    style: AppTypography.body.copyWith(
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              _MetaBadge(
                                label: _formatDuration(session.durationSeconds),
                                color: tokens.info,
                              ),
                              _MetaBadge(
                                label:
                                    '${session.logs.length} ${AppStrings.setsProgressSuffix}',
                                color: AppColors.brand,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(color: tokens.border, height: 1),
                  const SizedBox(height: 14),
                  if (exerciseGroups.isEmpty)
                    Text(
                      AppStrings.noLoggedSetsHint,
                      style: AppTypography.body.copyWith(fontSize: 13),
                    )
                  else
                    for (var i = 0; i < exerciseGroups.length; i++) ...[
                      _buildReadOnlyExercise(exerciseGroups[i]),
                      if (i < exerciseGroups.length - 1)
                        const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyExercise(List<SessionLogModel> logs) {
    final first = logs.first;
    final summary = first.exercise;
    final thumb = summary?.thumbnailUrl;

    return Container(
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
              Container(
                width: 38,
                height: 38,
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
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : const Icon(
                        Icons.fitness_center_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary?.name ?? first.exerciseId,
                      style: AppTypography.title.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (summary != null)
                          Text(
                            summary.muscleGroupLabel,
                            style: AppTypography.body.copyWith(fontSize: 11),
                          ),
                        Text(
                          _exerciseRangeSummary(logs),
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: AppColors.brand,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  AppStrings.setColumnLabel,
                  style: AppTypography.mono.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  AppStrings.repsColumnLabel,
                  style: AppTypography.mono.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  AppStrings.weightColumnLabel,
                  style: AppTypography.mono.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var idx = 0; idx < logs.length; idx++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${idx + 1}',
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      logs[idx].repsCompleted?.toString() ?? '—',
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _formatWeight(logs[idx].weightKg),
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: AppTypography.mono.copyWith(fontSize: 10, color: color),
      ),
    );
  }
}
