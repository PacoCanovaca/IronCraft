import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/dashboard/dashboard_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_provider.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';
import 'package:ironcraft/features/sessions/start_workout_launcher.dart';
import 'package:material_ui/material_ui.dart';

int routinesCrossAxisCount(double width) {
  if (width >= 960) return 3;
  if (width >= 560) return 2;
  return 1;
}

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  void _startRoutine(
    BuildContext context,
    WidgetRef ref,
    RoutineModel routine,
  ) {
    launchWorkoutForRoutine(context, ref, routine);
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    WidgetRef ref,
    RoutineModel routine,
  ) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('delete_routine_dialog'),
        backgroundColor: tokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.error,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppStrings.deleteRoutineDialogTitle,
                style: AppTypography.title,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              routine.name,
              style: AppTypography.bodyPrimary,
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.deleteRoutineDialogBody,
              style: AppTypography.body,
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('cancel_delete_routine_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: Text(AppStrings.cancelButton),
          ),
          ElevatedButton(
            key: const Key('confirm_delete_routine_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textPrimary,
              minimumSize: const Size(96, 42),
            ),
            child: Text(AppStrings.deleteButton),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(routineRepositoryProvider).deleteRoutine(routine.id);
      ref.invalidate(routinesProvider);
      ref.invalidate(dashboardSummaryProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final routinesAsync = ref.watch(routinesProvider);

    return AppNavShell(
      activeSection: NavSection.routines,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final screenWidth = MediaQuery.sizeOf(context).width;
          final isCompact = width < 600;
          final horizontalPadding = isCompact ? 16.0 : 32.0;
          final contentWidth =
              (width - horizontalPadding * 2).clamp(0.0, 1360.0);
          final crossAxisCount = routinesCrossAxisCount(contentWidth);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1360),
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
                                  AppStrings.routinesTitle,
                                  style: isCompact
                                      ? theme.textTheme.headlineMedium
                                      : theme.textTheme.displaySmall,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                AppStrings.routinesSubtitle,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              if (routinesAsync.value != null)
                                Container(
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
                                      color: AppColors.brand
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Text(
                                    '${routinesAsync.value!.length} ${AppStrings.routinesCountSuffix}',
                                    style: AppTypography.mono.copyWith(
                                      color: AppColors.brand,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              Semantics(
                                identifier: 'new-routine-button',
                                child: ElevatedButton.icon(
                                  key: const Key('new_routine_button'),
                                  onPressed: () => context.go('/routines/new'),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label:
                                      Text(AppStrings.newRoutineButton),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      ),
                    ),
                  ),
                ),
              ),
              ...routinesAsync.when(
                loading: () => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.brand),
                    ),
                  ),
                ],
                error: (err, _) => [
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
                              AppStrings.routinesLoadError,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => ref.invalidate(routinesProvider),
                              child: Text(AppStrings.retryButton),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                data: (routines) {
                  if (routines.isEmpty) {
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
                                  Icons.calendar_view_week_outlined,
                                  size: 44,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  AppStrings.noRoutinesYet,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  AppStrings.noRoutinesHint,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ];
                  }

                  final spacing = isCompact ? 12.0 : 16.0;
                  final cardWidth = (contentWidth -
                          spacing * (crossAxisCount - 1)) /
                      crossAxisCount;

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
                            constraints: const BoxConstraints(maxWidth: 1360),
                            child: Wrap(
                              key: const Key('routines_grid'),
                              spacing: spacing,
                              runSpacing: spacing,
                              children: routines.map((routine) {
                                return SizedBox(
                                  width: cardWidth,
                                  child: _RoutineCard(
                                    routine: routine,
                                    tokens: tokens,
                                    onTap: () => context.go(
                                      '/routines/${routine.id}',
                                      extra: routine,
                                    ),
                                    onStart: () => _startRoutine(
                                      context,
                                      ref,
                                      routine,
                                    ),
                                    onDelete: () => _confirmAndDelete(
                                      context,
                                      ref,
                                      routine,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ];
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoutineCard extends StatefulWidget {
  const _RoutineCard({
    required this.routine,
    required this.tokens,
    required this.onTap,
    required this.onStart,
    required this.onDelete,
  });

  final RoutineModel routine;
  final AppThemeTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final VoidCallback onDelete;

  @override
  State<_RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends State<_RoutineCard> {
  bool _hovered = false;

  Color _tagColor(String tag, AppThemeTokens tokens) {
    final lower = tag.toLowerCase();
    if (lower == 'emom' || lower == 'amrap' || lower == 'tabata' || lower == 'for time') {
      return tokens.warning;
    }
    if (lower == 'superset' || lower == 'circuit') {
      return tokens.info;
    }
    return AppColors.brand;
  }

  @override
  Widget build(BuildContext context) {
    final routine = widget.routine;
    final tokens = widget.tokens;
    final tags = routine.trainingTypeTags;

    return Semantics(
      identifier: 'routine-card-${routine.id}',
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: Key('routine_card_${routine.id}'),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: tokens.card,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(
                color: _hovered ? AppColors.brand : tokens.border,
                width: _hovered ? 1.5 : 1.0,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: AppColors.brand.withValues(alpha: 0.14),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        routine.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          fontSize: 19,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      identifier: 'delete-routine-${routine.id}',
                      button: true,
                      child: Tooltip(
                        message: AppStrings.deleteRoutineTooltip,
                        child: InkWell(
                          key: Key('delete_routine_${routine.id}'),
                          onTap: widget.onDelete,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(color: tokens.border),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (routine.description != null &&
                    routine.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    routine.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(fontSize: 13),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags.map((tag) {
                    final color = _tagColor(tag, tokens);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: color.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        tag.toUpperCase(),
                        style: AppTypography.mono.copyWith(
                          fontSize: 10,
                          color: color,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.border)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${routine.blocks.length} ${AppStrings.blocksLabel} · ${routine.totalExercises} ${AppStrings.exercisesLabel}',
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        identifier: 'start-routine-${routine.id}',
                        button: true,
                        child: ElevatedButton.icon(
                          key: Key('start_routine_${routine.id}'),
                          onPressed: widget.onStart,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
