import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/dashboard/dashboard_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_provider.dart';
import 'package:ironcraft/features/sessions/before_unload_guard.dart';
import 'package:ironcraft/features/sessions/workout_session_provider.dart';
import 'package:ironcraft/features/sessions/workout_session_repository.dart';
import 'package:material_ui/material_ui.dart';

class _TvStep {
  const _TvStep({
    required this.block,
    required this.exercise,
    required this.orderIndex,
    required this.setNumber,
    required this.totalSets,
    required this.reps,
    required this.weightKg,
    required this.workSeconds,
    required this.restSeconds,
  });

  final WorkoutBlockModel block;
  final BlockExerciseModel exercise;
  final int orderIndex;
  final int setNumber;
  final int totalSets;
  final int? reps;
  final double? weightKg;
  final int? workSeconds;
  final int? restSeconds;
}

/// Big-screen / TV read-only execution mode for Group Training sessions.
class GroupTvSessionScreen extends ConsumerStatefulWidget {
  const GroupTvSessionScreen({
    super.key,
    required this.routineId,
    required this.groupId,
    this.groupName,
    this.initialRoutine,
  });

  final String routineId;
  final String groupId;
  final String? groupName;
  final RoutineModel? initialRoutine;

  @override
  ConsumerState<GroupTvSessionScreen> createState() =>
      _GroupTvSessionScreenState();
}

class _GroupTvSessionScreenState extends ConsumerState<GroupTvSessionScreen> {
  RoutineModel? _routine;
  List<_TvStep> _steps = const [];
  bool _initialized = false;

  late final DateTime _startedAt;
  Timer? _timer;
  bool _isPlaying = true;
  bool _isRestPhase = false;
  int _stepIndex = 0;
  int _elapsedTotalSeconds = 0;
  int _phaseSeconds = 0; // counts down when protocol has duration, else counts up
  bool _phaseCountsDown = false;
  bool _finishing = false;
  VoidCallback? _removeBeforeUnload;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _removeBeforeUnload =
        registerBeforeUnloadGuard(AppStrings.leaveSessionWarning);
    if (widget.initialRoutine != null) {
      _initFromRoutine(widget.initialRoutine!);
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isPlaying || _steps.isEmpty) return;
      setState(() {
        _elapsedTotalSeconds++;
        if (_phaseCountsDown) {
          if (_phaseSeconds > 1) {
            _phaseSeconds--;
          } else {
            _advanceInternal();
          }
        } else {
          _phaseSeconds++;
        }
      });
    });
  }

  @override
  void dispose() {
    _removeBeforeUnload?.call();
    _timer?.cancel();
    super.dispose();
  }

  void _initFromRoutine(RoutineModel routine) {
    if (_initialized) return;
    _initialized = true;
    _routine = routine;
    final built = <_TvStep>[];
    var orderIdx = 0;
    for (final block in routine.blocks) {
      final cfg = block.timingConfig;
      final int? workSecs = switch (block.timingProtocol) {
        'tabata' => (cfg['work_seconds'] as num?)?.toInt() ?? 20,
        'emom' => (cfg['interval_seconds'] as num?)?.toInt() ?? 60,
        'amrap' => (cfg['duration_seconds'] as num?)?.toInt() ?? 600,
        'for_time' => (cfg['time_cap_seconds'] as num?)?.toInt() ?? 900,
        _ => null,
      };
      final int? restSecs = switch (block.timingProtocol) {
        'fixed_rest' => (cfg['rest_seconds'] as num?)?.toInt() ?? 60,
        'tabata' => (cfg['rest_seconds'] as num?)?.toInt() ?? 10,
        _ => null,
      };
      for (final ex in block.exercises) {
        final details = ex.resolvedSetDetails;
        for (var i = 0; i < details.length; i++) {
          built.add(
            _TvStep(
              block: block,
              exercise: ex,
              orderIndex: orderIdx,
              setNumber: i + 1,
              totalSets: details.length,
              reps: details[i].reps,
              weightKg: details[i].weightKg,
              workSeconds: workSecs,
              restSeconds: restSecs,
            ),
          );
        }
        orderIdx++;
      }
    }
    _steps = built;
    _configureWorkPhase();
  }

  void _configureWorkPhase() {
    _isRestPhase = false;
    if (_steps.isEmpty) {
      _phaseCountsDown = false;
      _phaseSeconds = 0;
      return;
    }
    final step = _steps[_stepIndex];
    if (step.workSeconds != null && step.workSeconds! > 0) {
      _phaseCountsDown = true;
      _phaseSeconds = step.workSeconds!;
    } else {
      _phaseCountsDown = false;
      _phaseSeconds = 0;
    }
  }

  void _advanceInternal() {
    if (_steps.isEmpty) return;
    final current = _steps[_stepIndex];
    // If finishing a work phase and this step has rest, enter rest phase first
    if (!_isRestPhase &&
        current.restSeconds != null &&
        current.restSeconds! > 0 &&
        _stepIndex < _steps.length - 1) {
      _isRestPhase = true;
      _phaseCountsDown = true;
      _phaseSeconds = current.restSeconds!;
      return;
    }
    if (_stepIndex < _steps.length - 1) {
      _stepIndex++;
      _configureWorkPhase();
    } else {
      _isPlaying = false;
    }
  }

  void _handleNext() {
    setState(_advanceInternal);
  }

  String _formatClock(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _handleFinish() async {
    final routine = _routine;
    if (routine == null || _finishing) return;
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('tv_finish_dialog'),
        backgroundColor: tokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border),
        ),
        title: Text(AppStrings.finishDialogTitle, style: AppTypography.title),
        content: Text(AppStrings.finishDialogBody, style: AppTypography.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: Text(AppStrings.cancelButton),
          ),
          ElevatedButton(
            key: const Key('confirm_tv_finish_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
            child: Text(AppStrings.finishConfirmButton),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _finishing = true);
    try {
      // Save completed group training session (up to current step)
      final completedSteps =
          _steps.isEmpty ? const <_TvStep>[] : _steps.sublist(0, _stepIndex + 1);
      final logsPayload = [
        for (final s in completedSteps)
          {
            'workout_block_id': s.block.id,
            'exercise_id': s.exercise.exerciseId,
            'order_index': s.orderIndex,
            'set_number': s.setNumber,
            'reps_completed': s.reps,
            'weight_kg': s.weightKg,
            'rest_seconds': s.restSeconds,
            'completed': true,
          },
      ];

      await ref.read(workoutSessionRepositoryProvider).createSession(
            routineId: routine.id,
            name: routine.name,
            sessionMode: 'group_training',
            groupId: widget.groupId,
            status: 'completed',
            startedAt: _startedAt,
            durationSeconds: _elapsedTotalSeconds,
            logs: logsPayload,
          );
      ref.invalidate(workoutSessionsProvider);
      ref.invalidate(dashboardSummaryProvider);
      _removeBeforeUnload?.call();
      _removeBeforeUnload = null;
      if (!mounted) return;
      context.go('/sessions');
    } catch (_) {
      if (!mounted) return;
      setState(() => _finishing = false);
    }
  }

  Future<void> _handleCancel() async {
    if (_finishing) return;
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;

    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('tv_cancel_dialog'),
        backgroundColor: tokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: AppColors.error.withValues(alpha: 0.5)),
        ),
        title: Text(
          AppStrings.cancelWorkoutDialogTitle,
          style: AppTypography.title,
        ),
        content: Text(
          AppStrings.cancelWorkoutDialogBody,
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            key: const Key('tv_keep_training_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style:
                TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: Text(AppStrings.keepTrainingButton),
          ),
          ElevatedButton(
            key: const Key('tv_confirm_discard_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(120, 42),
            ),
            child: Text(AppStrings.discardSessionButton),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) return;
    _removeBeforeUnload?.call();
    _removeBeforeUnload = null;
    context.go('/routines');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final routineAsync = ref.watch(routineDetailProvider(widget.routineId));
    if (!_initialized && routineAsync.value != null) {
      _initFromRoutine(routineAsync.value!);
    }

    final routine = _routine;
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 640;

    if (routine == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
      );
    }

    final current = _steps.isNotEmpty ? _steps[_stepIndex] : null;
    final next = (_stepIndex + 1 < _steps.length) ? _steps[_stepIndex + 1] : null;
    final isWarning =
        _isRestPhase || (_phaseCountsDown && _phaseSeconds <= 10);
    final timerColor = isWarning ? tokens.warning : AppColors.brand;

    return Scaffold(
      key: const Key('group_tv_session_screen'),
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 20 : 48,
            vertical: isCompact ? 16 : 28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top TV HUD bar
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            key: const Key('tv_group_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.warning.withValues(alpha: 0.16),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              border: Border.all(
                                color: tokens.warning.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              '${AppStrings.isEs ? 'GRUPO' : 'GROUP'} · ${(widget.groupName ?? (AppStrings.isEs ? 'GRUPO' : 'GROUP')).toUpperCase()}',
                              style: AppTypography.mono.copyWith(
                                fontSize: 12,
                                color: tokens.warning,
                              ),
                            ),
                          ),
                          Text(
                            routine.name,
                            style: AppTypography.title.copyWith(
                              fontSize: isCompact ? 17 : 22,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.card,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: tokens.border),
                        ),
                        child: Text(
                          '${AppStrings.elapsedTimeLabel} ${_formatClock(_elapsedTotalSeconds)}',
                          style: AppTypography.mono.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Phase badge + Giant Tabular Timer
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: timerColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: timerColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        _isRestPhase
                            ? AppStrings.tvModeRestPhase
                            : AppStrings.tvModeWorkPhase,
                        key: const Key('tv_phase_badge'),
                        style: AppTypography.mono.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: timerColor,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      _formatClock(_phaseSeconds),
                      key: const Key('tv_giant_timer'),
                      style: AppTypography.mono.copyWith(
                        fontSize: isCompact ? 76 : 124,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        color: timerColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Current exercise (Read-only, huge typography)
                  if (current != null)
                    Container(
                      padding: EdgeInsets.all(isCompact ? 20 : 28),
                      decoration: BoxDecoration(
                        color: tokens.card,
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        border: Border.all(
                          color: timerColor.withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${current.block.groupingLabel.toUpperCase()} · ${current.block.protocolLabel.toUpperCase()} · ${AppStrings.setColumnLabel} ${current.setNumber}/${current.totalSets}',
                            style: AppTypography.mono.copyWith(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            current.exercise.exercise?.displayName ??
                                current.exercise.exerciseId,
                            key: const Key('tv_current_exercise_name'),
                            style: AppTypography.title.copyWith(
                              fontSize: isCompact ? 30 : 48,
                              height: 1.1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (current.reps != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${current.reps} REPS',
                              style: AppTypography.mono.copyWith(
                                fontSize: isCompact ? 18 : 22,
                                color: AppColors.brand,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Up Next preview
                  Container(
                    key: const Key('tv_up_next_card'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Row(
                      children: [
                        Text(
                          AppStrings.tvModeUpNext,
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            next != null
                                ? '${next.exercise.exercise?.displayName ?? next.exercise.exerciseId} (${AppStrings.isEs ? 'Serie' : 'Set'} ${next.setNumber}/${next.totalSets})'
                                : AppStrings.tvModeLastExercise,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title.copyWith(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Minimal large controls: Play/Pause, Next (hidden on last set), Finish, Cancel
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14,
                    runSpacing: 12,
                    children: [
                      ElevatedButton.icon(
                        key: const Key('tv_play_pause_button'),
                        onPressed: () =>
                            setState(() => _isPlaying = !_isPlaying),
                        icon: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 24,
                        ),
                        label: Text(
                          _isPlaying
                              ? AppStrings.tvModePauseButton
                              : AppStrings.tvModePlayButton,
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(148, 54),
                        ),
                      ),
                      if (_steps.isNotEmpty && _stepIndex < _steps.length - 1)
                        OutlinedButton.icon(
                          key: const Key('tv_next_button'),
                          onPressed: _handleNext,
                          icon: const Icon(Icons.skip_next_rounded, size: 24),
                          label: Text(AppStrings.tvModeNextButton),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: BorderSide(color: tokens.border),
                            minimumSize: const Size(136, 54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                        ),
                      OutlinedButton.icon(
                        key: const Key('tv_finish_button'),
                        onPressed: _finishing ? null : _handleFinish,
                        icon: const Icon(Icons.flag_rounded, size: 22),
                        label: Text(AppStrings.tvModeFinishButton),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.brand,
                          side: BorderSide(
                            color: AppColors.brand.withValues(alpha: 0.65),
                          ),
                          minimumSize: const Size(136, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const Key('tv_cancel_button'),
                        onPressed: _finishing ? null : _handleCancel,
                        icon: const Icon(Icons.close_rounded, size: 22),
                        label: Text(AppStrings.cancelButton),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: BorderSide(
                            color: AppColors.error.withValues(alpha: 0.65),
                          ),
                          minimumSize: const Size(136, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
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
    );
  }
}
