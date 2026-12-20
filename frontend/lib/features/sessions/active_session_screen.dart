import 'dart:async';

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
import 'package:ironcraft/features/sessions/before_unload_guard.dart';
import 'package:ironcraft/features/sessions/workout_session_models.dart';
import 'package:ironcraft/features/sessions/workout_session_provider.dart';
import 'package:ironcraft/features/sessions/workout_session_repository.dart';
import 'package:material_ui/material_ui.dart';

class ActiveSessionScreen extends ConsumerStatefulWidget {
  const ActiveSessionScreen({
    super.key,
    required this.routineId,
    this.initialRoutine,
    this.sessionMode = 'normal',
    this.clientId,
    this.clientName,
  });

  final String routineId;
  final RoutineModel? initialRoutine;
  final String sessionMode;
  final String? clientId;
  final String? clientName;

  @override
  ConsumerState<ActiveSessionScreen> createState() =>
      _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends ConsumerState<ActiveSessionScreen> {
  RoutineModel? _routine;
  List<SessionLogModel> _logs = [];
  bool _initializedFromRoutine = false;
  late final DateTime _startedAt;
  Timer? _clockTimer;
  int _elapsedSeconds = 0;

  int? _restRemainingSeconds;
  int _restTotalSeconds = 0;
  int _localIdSeq = 0;

  bool _finishing = false;
  String? _errorBanner;
  VoidCallback? _removeBeforeUnloadGuard;

  final Map<String, TextEditingController> _repsControllers = {};
  final Map<String, TextEditingController> _weightControllers = {};

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _removeBeforeUnloadGuard =
        registerBeforeUnloadGuard(AppStrings.leaveSessionWarning);
    if (widget.initialRoutine != null) {
      _initFromRoutine(widget.initialRoutine!);
    }
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        final diff = DateTime.now().toUtc().difference(_startedAt);
        _elapsedSeconds = diff.inSeconds < 0 ? 0 : diff.inSeconds;
        if (_restRemainingSeconds != null && _restRemainingSeconds! > 0) {
          _restRemainingSeconds = _restRemainingSeconds! - 1;
        }
      });
    });
  }

  @override
  void dispose() {
    _removeBeforeUnloadGuard?.call();
    _removeBeforeUnloadGuard = null;
    _clockTimer?.cancel();
    for (final c in _repsControllers.values) {
      c.dispose();
    }
    for (final c in _weightControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _initFromRoutine(RoutineModel routine) {
    if (_initializedFromRoutine) return;
    _initializedFromRoutine = true;
    _routine = routine;
    final draft = <SessionLogModel>[];
    var orderIdx = 0;
    for (final block in routine.blocks) {
      final restSecs = _restSecondsForBlock(block);
      for (final ex in block.exercises) {
        final details = ex.resolvedSetDetails;
        for (var i = 0; i < details.length; i++) {
          final id = 'draft-${_localIdSeq++}';
          draft.add(
            SessionLogModel(
              id: id,
              sessionId: 'draft',
              workoutBlockId: block.id,
              exerciseId: ex.exerciseId,
              orderIndex: orderIdx,
              setNumber: i + 1,
              repsCompleted: details[i].reps,
              weightKg: details[i].weightKg,
              restSeconds: restSecs,
              completed: false,
              exercise: ex.exercise,
            ),
          );
        }
        orderIdx++;
      }
    }
    _logs = draft;
    _syncControllers(_logs);
  }

  int? _restSecondsForBlock(WorkoutBlockModel block) {
    if (block.timingProtocol != 'fixed_rest' &&
        block.timingProtocol != 'tabata') {
      return null;
    }
    final rest = (block.timingConfig['rest_seconds'] as num?)?.toInt();
    return (rest != null && rest > 0) ? rest : null;
  }

  String _formatWeight(double? weight) {
    if (weight == null) return '';
    return weight % 1 == 0
        ? weight.toStringAsFixed(0)
        : weight.toStringAsFixed(1);
  }

  void _syncControllers(List<SessionLogModel> logs) {
    final ids = logs.map((l) => l.id).toSet();
    final staleReps =
        _repsControllers.keys.where((k) => !ids.contains(k)).toList();
    for (final key in staleReps) {
      _repsControllers.remove(key)?.dispose();
    }
    final staleWeight =
        _weightControllers.keys.where((k) => !ids.contains(k)).toList();
    for (final key in staleWeight) {
      _weightControllers.remove(key)?.dispose();
    }
    for (final log in logs) {
      _repsControllers.putIfAbsent(
        log.id,
        () => TextEditingController(text: log.repsCompleted?.toString() ?? ''),
      );
      _weightControllers.putIfAbsent(
        log.id,
        () => TextEditingController(text: _formatWeight(log.weightKg)),
      );
    }
  }

  String _formatClock(int totalSeconds) {
    final hrs = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    final mm = mins.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    if (hrs > 0) {
      return '${hrs.toString().padLeft(2, '0')}:$mm:$ss';
    }
    return '$mm:$ss';
  }

  WorkoutBlockModel? _findBlock(String? blockId) {
    if (blockId == null || _routine == null) return null;
    for (final b in _routine!.blocks) {
      if (b.id == blockId) return b;
    }
    return null;
  }

  int? _restSecondsForLog(SessionLogModel log) {
    final block = _findBlock(log.workoutBlockId);
    if (block != null) return _restSecondsForBlock(block);
    return (log.restSeconds != null && log.restSeconds! > 0)
        ? log.restSeconds
        : null;
  }

  void _startRestTimer(int seconds) {
    _restTotalSeconds = seconds;
    _restRemainingSeconds = seconds;
  }

  void _toggleComplete(SessionLogModel log) {
    final nextCompleted = !log.completed;
    final parsedReps = int.tryParse(_repsControllers[log.id]?.text.trim() ?? '');
    final parsedWeight = double.tryParse(
      (_weightControllers[log.id]?.text.trim() ?? '').replaceAll(',', '.'),
    );

    final updated = log.copyWith(
      repsCompleted: parsedReps,
      clearReps: parsedReps == null,
      weightKg: parsedWeight,
      clearWeight: parsedWeight == null,
      completed: nextCompleted,
    );

    setState(() {
      _errorBanner = null;
      _logs = [
        for (final item in _logs)
          if (item.id == log.id) updated else item,
      ];
      if (nextCompleted) {
        final restSecs = _restSecondsForLog(updated);
        if (restSecs != null) {
          _startRestTimer(restSecs);
        }
      }
    });
  }

  void _addSetForExercise(List<SessionLogModel> exerciseLogs) {
    if (exerciseLogs.isEmpty) return;
    final last = exerciseLogs.last;
    final parsedReps =
        int.tryParse(_repsControllers[last.id]?.text.trim() ?? '') ??
            last.repsCompleted;
    final parsedWeight = double.tryParse(
          (_weightControllers[last.id]?.text.trim() ?? '').replaceAll(',', '.'),
        ) ??
        last.weightKg;

    final created = SessionLogModel(
      id: 'draft-${_localIdSeq++}',
      sessionId: 'draft',
      workoutBlockId: last.workoutBlockId,
      exerciseId: last.exerciseId,
      orderIndex: last.orderIndex,
      setNumber: exerciseLogs.length + 1,
      repsCompleted: parsedReps,
      weightKg: parsedWeight,
      restSeconds: _restSecondsForLog(last),
      completed: false,
      exercise: last.exercise,
    );

    final nextLogs = List<SessionLogModel>.from(_logs)..add(created);
    nextLogs.sort((a, b) {
      final byOrder = a.orderIndex.compareTo(b.orderIndex);
      return byOrder != 0 ? byOrder : a.setNumber.compareTo(b.setNumber);
    });
    _syncControllers(nextLogs);
    setState(() => _logs = nextLogs);
  }

  void _deleteSetLog(SessionLogModel log) {
    if (log.completed) return;
    final nextLogs = _logs.where((item) => item.id != log.id).toList();
    _syncControllers(nextLogs);
    setState(() => _logs = nextLogs);
  }

  /// Builds updated routine blocks containing ONLY completed sets.
  /// Unchecked sets are excluded (and exercises with 0 completed sets removed).
  List<WorkoutBlockModel> _buildSyncedRoutineBlocks(RoutineModel routine) {
    final completedLogs = _logs.where((l) => l.completed).toList();
    final updatedBlocks = <WorkoutBlockModel>[];
    for (final block in routine.blocks) {
      final blockLogs =
          completedLogs.where((l) => l.workoutBlockId == block.id).toList();
      final updatedExercises = <BlockExerciseModel>[];
      for (final ex in block.exercises) {
        final exLogs =
            blockLogs.where((l) => l.exerciseId == ex.exerciseId).toList();
        if (exLogs.isEmpty) continue;
        final details = exLogs.map((l) {
          final reps = int.tryParse(_repsControllers[l.id]?.text.trim() ?? '') ??
              l.repsCompleted;
          final weight = double.tryParse(
                (_weightControllers[l.id]?.text.trim() ?? '')
                    .replaceAll(',', '.'),
              ) ??
              l.weightKg;
          return SetDetailModel(reps: reps, weightKg: weight);
        }).toList();
        updatedExercises.add(ex.copyWith(setDetails: details));
      }
      if (updatedExercises.isNotEmpty) {
        updatedBlocks.add(block.copyWith(exercises: updatedExercises));
      }
    }
    return updatedBlocks;
  }

  List<Map<String, dynamic>> _buildCompletedLogsPayload() {
    final completed = _logs.where((l) => l.completed).toList();
    final Map<String, int> setCounterByExercise = {};
    final payload = <Map<String, dynamic>>[];

    for (final log in completed) {
      final key = '${log.orderIndex}:${log.exerciseId}';
      final nextSetNum = (setCounterByExercise[key] ?? 0) + 1;
      setCounterByExercise[key] = nextSetNum;
      final reps = int.tryParse(_repsControllers[log.id]?.text.trim() ?? '') ??
          log.repsCompleted;
      final weight = double.tryParse(
            (_weightControllers[log.id]?.text.trim() ?? '')
                .replaceAll(',', '.'),
          ) ??
          log.weightKg;
      payload.add({
        if (log.workoutBlockId != null) 'workout_block_id': log.workoutBlockId,
        'exercise_id': log.exerciseId,
        'order_index': log.orderIndex,
        'set_number': nextSetNum,
        'reps_completed': reps,
        'weight_kg': weight,
        'rest_seconds': log.restSeconds,
        'completed': true,
      });
    }
    return payload;
  }

  Future<void> _handleFinishFlow() async {
    final routine = _routine;
    if (routine == null || _finishing) return;
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;

    final completedCount = _logs.where((l) => l.completed).length;
    final uncompletedCount = _logs.length - completedCount;
    final hasUncompleted = uncompletedCount > 0;

    // 1) Confirm finish (or warn about uncompleted sets)
    final confirmFinish = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: Key(
          hasUncompleted ? 'uncompleted_sets_dialog' : 'finish_workout_dialog',
        ),
        backgroundColor: tokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(
            color: hasUncompleted
                ? tokens.warning.withValues(alpha: 0.65)
                : tokens.border,
          ),
        ),
        title: Row(
          children: [
            if (hasUncompleted) ...[
              Icon(
                Icons.warning_amber_rounded,
                color: tokens.warning,
                size: 22,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                hasUncompleted
                    ? AppStrings.uncompletedSetsDialogTitle
                    : AppStrings.finishDialogTitle,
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
              hasUncompleted
                  ? '$uncompletedCount ${AppStrings.uncompletedSetsDialogBodySuffix}'
                  : AppStrings.finishDialogBody,
              style: AppTypography.body,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: tokens.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$completedCount/${_logs.length} ${AppStrings.setsProgressSuffix}',
                    style: AppTypography.mono.copyWith(
                      color: hasUncompleted ? tokens.warning : AppColors.brand,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    _formatClock(_elapsedSeconds),
                    style: AppTypography.mono.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('cancel_finish_workout_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: Text(AppStrings.cancelButton),
          ),
          ElevatedButton(
            key: const Key('confirm_finish_workout_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
            child: Text(
              hasUncompleted
                  ? AppStrings.finishAnywayButton
                  : AppStrings.finishConfirmButton,
            ),
          ),
        ],
      ),
    );

    if (confirmFinish != true || !mounted) return;

    // 2) Ask if completed sets should permanently update the routine
    //    (skip for personal_training: client logs never mutate generic routines)
    bool syncChoice = false;
    if (widget.sessionMode != 'personal_training') {
      final choice = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('sync_routine_dialog'),
          backgroundColor: tokens.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border),
          ),
          title: Text(
            AppStrings.syncRoutineDialogTitle,
            style: AppTypography.title,
          ),
          content: Text(
            AppStrings.syncRoutineDialogBody,
            style: AppTypography.body,
          ),
          actions: [
            TextButton(
              key: const Key('keep_original_routine_button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style:
                  TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
              child: Text(AppStrings.keepOriginalRoutineButton),
            ),
            ElevatedButton(
              key: const Key('update_routine_changes_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(minimumSize: const Size(130, 42)),
              child: Text(AppStrings.updateRoutineButton),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      syncChoice = choice;
    }

    setState(() {
      _finishing = true;
      _errorBanner = null;
    });

    try {
      // Persist finished session (with ONLY completed sets) in one atomic POST
      await ref.read(workoutSessionRepositoryProvider).createSession(
            routineId: routine.id,
            name: routine.name,
            sessionMode: widget.sessionMode,
            clientId: widget.clientId,
            status: 'completed',
            startedAt: _startedAt,
            durationSeconds: _elapsedSeconds,
            logs: _buildCompletedLogsPayload(),
          );

      if (syncChoice) {
        final syncedBlocks = _buildSyncedRoutineBlocks(routine);
        await ref
            .read(routineRepositoryProvider)
            .updateRoutineBlocks(routine.id, syncedBlocks);
        ref.invalidate(routinesProvider);
        ref.invalidate(routineDetailProvider(routine.id));
      }

      ref.invalidate(workoutSessionsProvider);
      ref.invalidate(dashboardSummaryProvider);
      _removeBeforeUnloadGuard?.call();
      _removeBeforeUnloadGuard = null;
      if (!mounted) return;
      context.go('/sessions');
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _finishing = false;
        _errorBanner = err.toString();
      });
    }
  }

  Future<void> _handleCancelWorkout() async {
    if (_finishing) return;
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;

    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('cancel_workout_dialog'),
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
            key: const Key('keep_training_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style:
                TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: Text(AppStrings.keepTrainingButton),
          ),
          ElevatedButton(
            key: const Key('confirm_discard_session_button'),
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
    _removeBeforeUnloadGuard?.call();
    _removeBeforeUnloadGuard = null;
    context.go('/routines');
  }

  List<_SessionBlockGroup> _groupLogs() {
    final Map<String, List<SessionLogModel>> byBlockId = {};
    final List<String> blockOrder = [];
    for (final log in _logs) {
      final key = log.workoutBlockId ?? 'unassigned';
      if (!byBlockId.containsKey(key)) {
        byBlockId[key] = [];
        blockOrder.add(key);
      }
      byBlockId[key]!.add(log);
    }

    final result = <_SessionBlockGroup>[];
    var blockIdx = 0;
    for (final key in blockOrder) {
      final logs = byBlockId[key]!;
      final routineBlock = key == 'unassigned' ? null : _findBlock(key);
      final Map<String, List<SessionLogModel>> byExercise = {};
      final List<String> exOrder = [];
      for (final log in logs) {
        final exKey = '${log.orderIndex}:${log.exerciseId}';
        if (!byExercise.containsKey(exKey)) {
          byExercise[exKey] = [];
          exOrder.add(exKey);
        }
        byExercise[exKey]!.add(log);
      }
      result.add(
        _SessionBlockGroup(
          blockIndex: blockIdx++,
          block: routineBlock,
          exercises: [for (final exKey in exOrder) byExercise[exKey]!],
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final routineAsync = ref.watch(routineDetailProvider(widget.routineId));

    if (!_initializedFromRoutine && routineAsync.value != null) {
      _initFromRoutine(routineAsync.value!);
    }

    final routine = _routine;

    return AppNavShell(
      activeSection: NavSection.routines,
      child: routine != null
          ? _buildActiveBody(context, routine, tokens)
          : routineAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (_, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.routineNotFoundTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context.go('/routines'),
                      child: Text(AppStrings.backToRoutines),
                    ),
                  ],
                ),
              ),
              data: (loaded) {
                _initFromRoutine(loaded);
                return _buildActiveBody(context, loaded, tokens);
              },
            ),
    );
  }

  Widget _buildActiveBody(
    BuildContext context,
    RoutineModel routine,
    AppThemeTokens tokens,
  ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;
    final groups = _groupLogs();
    final completedSets = _logs.where((l) => l.completed).length;

    return Column(
      children: [
        // Sticky global timer + rest timer HUD
        Container(
          key: const Key('session_timer_hud'),
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: isCompact ? 12 : 14,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.brand,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  AppStrings.activeSessionBadge,
                                  style: AppTypography.mono.copyWith(
                                    fontSize: 10,
                                    color: AppColors.brand,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                if (widget.sessionMode == 'personal_training' &&
                                    widget.clientName != null) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    key: const Key('pt_client_badge'),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.info.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                      border: Border.all(
                                        color:
                                            tokens.info.withValues(alpha: 0.55),
                                      ),
                                    ),
                                    child: Text(
                                      'PT · ${widget.clientName!.toUpperCase()}',
                                      style: AppTypography.mono.copyWith(
                                        fontSize: 10,
                                        color: tokens.info,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              routine.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.title.copyWith(
                                fontSize: isCompact ? 17 : 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.card,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: AppColors.brand.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 16,
                              color: AppColors.brand,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatClock(_elapsedSeconds),
                              key: const Key('global_session_timer'),
                              style: AppTypography.mono.copyWith(
                                fontSize: isCompact ? 15 : 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 1,
                              height: 16,
                              color: tokens.border,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '$completedSets/${_logs.length}',
                              key: const Key('session_sets_progress'),
                              style: AppTypography.mono.copyWith(
                                fontSize: 12,
                                color: AppColors.brand,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_restRemainingSeconds != null) ...[
                    const SizedBox(height: 10),
                    _buildRestBanner(tokens),
                  ],
                ],
              ),
            ),
          ),
        ),
        // Scrollable blocks & exercises
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              isCompact ? 16 : 24,
              horizontalPadding,
              screenWidth < 500 ? 110 : 40,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorBanner != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          _errorBanner!,
                          style: AppTypography.label
                              .copyWith(color: AppColors.error),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    for (final group in groups) ...[
                      _buildBlockSection(group, tokens, isCompact),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      identifier: 'finish-workout-button',
                      child: ElevatedButton.icon(
                        key: const Key('finish_workout_button'),
                        onPressed: _finishing ? null : _handleFinishFlow,
                        icon: _finishing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onBrand,
                                ),
                              )
                            : const Icon(Icons.flag_rounded, size: 18),
                        label: Text(AppStrings.finishWorkoutButton),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      identifier: 'cancel-workout-button',
                      child: OutlinedButton.icon(
                        key: const Key('cancel_workout_button'),
                        onPressed: _finishing ? null : _handleCancelWorkout,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: Text(AppStrings.cancelWorkoutButton),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: BorderSide(
                            color: AppColors.error.withValues(alpha: 0.55),
                          ),
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRestBanner(AppThemeTokens tokens) {
    final remaining = _restRemainingSeconds ?? 0;
    final done = remaining <= 0;
    final accent = done ? AppColors.brand : tokens.warning;
    final progress = _restTotalSeconds > 0
        ? (remaining / _restTotalSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      key: const Key('rest_timer_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                done
                    ? Icons.check_circle_outline_rounded
                    : Icons.hourglass_top_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 8),
              Text(
                done ? AppStrings.restFinishedLabel : AppStrings.restTimerLabel,
                style: AppTypography.mono.copyWith(
                  fontSize: 11,
                  color: accent,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _formatClock(remaining),
                key: const Key('rest_timer_value'),
                style: AppTypography.mono.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              TextButton(
                key: const Key('rest_add_15_button'),
                onPressed: () {
                  setState(() {
                    _restRemainingSeconds = remaining + 15;
                    if (_restRemainingSeconds! > _restTotalSeconds) {
                      _restTotalSeconds = _restRemainingSeconds!;
                    }
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(44, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(AppStrings.addRest15Button),
              ),
              const SizedBox(width: 4),
              TextButton(
                key: const Key('rest_skip_button'),
                onPressed: () => setState(() => _restRemainingSeconds = null),
                style: TextButton.styleFrom(
                  foregroundColor: accent,
                  minimumSize: const Size(44, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(AppStrings.skipRestButton),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: done ? 1.0 : progress,
              minHeight: 4,
              backgroundColor: tokens.border,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockSection(
    _SessionBlockGroup group,
    AppThemeTokens tokens,
    bool isCompact,
  ) {
    final block = group.block;
    final title = (block?.name != null && block!.name!.trim().isNotEmpty)
        ? block.name!
        : 'Block ${group.blockIndex + 1}';

    return Container(
      padding: EdgeInsets.all(isCompact ? 14 : 20),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(title, style: AppTypography.title.copyWith(fontSize: 18)),
              if (block != null)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _SessionPill(
                      label: block.groupingLabel.toUpperCase(),
                      color: tokens.info,
                    ),
                    _SessionPill(
                      label:
                          '${block.protocolLabel.toUpperCase()} · ${block.timingSummary.toUpperCase()}',
                      color: tokens.warning,
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < group.exercises.length; i++) ...[
            _buildExerciseCard(group.exercises[i], tokens),
            if (i < group.exercises.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildExerciseCard(
    List<SessionLogModel> exerciseLogs,
    AppThemeTokens tokens,
  ) {
    final first = exerciseLogs.first;
    final summary = first.exercise;
    final thumb = summary?.thumbnailUrl;

    return Container(
      padding: const EdgeInsets.all(14),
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
                width: 40,
                height: 40,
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary?.displayName ?? first.exerciseId,
                      style: AppTypography.title.copyWith(fontSize: 15),
                    ),
                    if (summary != null)
                      Text(
                        summary.muscleGroupLabel,
                        style: AppTypography.body.copyWith(fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  AppStrings.setColumnLabel,
                  style: AppTypography.mono.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  AppStrings.repsColumnLabel,
                  style: AppTypography.mono.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.weightColumnLabel,
                  style: AppTypography.mono.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 78),
            ],
          ),
          const SizedBox(height: 8),
          for (var idx = 0; idx < exerciseLogs.length; idx++)
            _buildSetRow(
              exerciseLogs[idx],
              idx + 1,
              canDelete: exerciseLogs.length > 1,
              tokens: tokens,
            ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: Key('session_add_set_${first.orderIndex}_${first.exerciseId}'),
              onPressed: () => _addSetForExercise(exerciseLogs),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(AppStrings.addSetButton),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: BorderSide(color: tokens.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetRow(
    SessionLogModel log,
    int displaySetNum, {
    required bool canDelete,
    required AppThemeTokens tokens,
  }) {
    final completed = log.completed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: completed
            ? AppColors.brand.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: completed
              ? AppColors.brand.withValues(alpha: 0.35)
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: tokens.card,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: completed ? AppColors.brand : tokens.border,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '$displaySetNum',
                style: AppTypography.mono.copyWith(
                  fontSize: 13,
                  color: AppColors.brand,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: Key('session_reps_${log.orderIndex}_$displaySetNum'),
              controller: _repsControllers[log.id],
              enabled: !completed,
              keyboardType: TextInputType.number,
              style: AppTypography.mono.copyWith(
                color: completed
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                hintText: '—',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: Key('session_weight_${log.orderIndex}_$displaySetNum'),
              controller: _weightControllers[log.id],
              enabled: !completed,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.mono.copyWith(
                color: completed
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                hintText: 'BW',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: completed
                ? AppStrings.uncompleteSetTooltip
                : AppStrings.completeSetTooltip,
            child: Semantics(
              identifier: 'toggle-set-${log.orderIndex}-$displaySetNum',
              button: true,
              checked: completed,
              label: completed
                  ? AppStrings.uncompleteSetTooltip
                  : AppStrings.completeSetTooltip,
              child: InkWell(
                key: Key('toggle_set_${log.orderIndex}_$displaySetNum'),
                onTap: () => _toggleComplete(log),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: completed ? AppColors.brand : tokens.card,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: completed ? AppColors.brand : tokens.border,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: completed
                        ? AppColors.onBrand
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            key: Key('session_delete_set_${log.orderIndex}_$displaySetNum'),
            onPressed: (!completed && canDelete)
                ? () => _deleteSetLog(log)
                : null,
            icon: const Icon(
              Icons.remove_circle_outline_rounded,
              size: 18,
            ),
            color: AppColors.error,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
          ),
        ],
      ),
    );
  }
}

class _SessionBlockGroup {
  const _SessionBlockGroup({
    required this.blockIndex,
    required this.block,
    required this.exercises,
  });

  final int blockIndex;
  final WorkoutBlockModel? block;
  final List<List<SessionLogModel>> exercises;
}

class _SessionPill extends StatelessWidget {
  const _SessionPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: AppTypography.mono.copyWith(fontSize: 11, color: color),
      ),
    );
  }
}
