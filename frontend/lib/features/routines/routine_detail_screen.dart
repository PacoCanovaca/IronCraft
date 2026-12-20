import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/dashboard/dashboard_provider.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_provider.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';
import 'package:ironcraft/features/routines/widgets/routine_block_editor.dart';
import 'package:ironcraft/features/sessions/start_workout_launcher.dart';
import 'package:material_ui/material_ui.dart';

class RoutineDetailScreen extends ConsumerStatefulWidget {
  const RoutineDetailScreen({
    super.key,
    required this.routineId,
    this.initialRoutine,
  });

  final String routineId;
  final RoutineModel? initialRoutine;

  @override
  ConsumerState<RoutineDetailScreen> createState() =>
      _RoutineDetailScreenState();
}

class _RoutineDetailScreenState extends ConsumerState<RoutineDetailScreen> {
  RoutineModel? _workingRoutine;
  final Set<String> _expandedKeys = <String>{};
  bool _saving = false;
  String? _errorBanner;

  void _startWorkout(RoutineModel routine) {
    launchWorkoutForRoutine(context, ref, routine);
  }

  void _toggleExpanded(String key) {
    setState(() {
      if (!_expandedKeys.remove(key)) {
        _expandedKeys.add(key);
      }
    });
  }

  Future<void> _persistBlocks(List<WorkoutBlockModel> updatedBlocks) async {
    final current = _workingRoutine;
    if (current == null) return;

    setState(() {
      _saving = true;
      _errorBanner = null;
      _workingRoutine = current.copyWith(blocks: updatedBlocks);
    });

    try {
      final saved = await ref
          .read(routineRepositoryProvider)
          .updateRoutineBlocks(current.id, updatedBlocks);
      if (!mounted) return;
      setState(() {
        _workingRoutine = saved;
        _saving = false;
      });
      ref.invalidate(routinesProvider);
      ref.invalidate(routineDetailProvider(widget.routineId));
      ref.invalidate(dashboardSummaryProvider);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorBanner = err.toString();
      });
    }
  }

  Future<void> _updateExercise(
    int blockIndex,
    int exerciseIndex,
    BlockExerciseModel updated,
  ) async {
    final routine = _workingRoutine;
    if (routine == null) return;
    final blocks = List<WorkoutBlockModel>.from(routine.blocks);
    final exercises =
        List<BlockExerciseModel>.from(blocks[blockIndex].exercises);
    exercises[exerciseIndex] = updated;
    blocks[blockIndex] = blocks[blockIndex].copyWith(exercises: exercises);
    await _persistBlocks(blocks);
  }

  Future<void> _removeExercise(int blockIndex, int exerciseIndex) async {
    final routine = _workingRoutine;
    if (routine == null) return;
    _expandedKeys.remove('$blockIndex:$exerciseIndex');
    final blocks = List<WorkoutBlockModel>.from(routine.blocks);
    final exercises =
        List<BlockExerciseModel>.from(blocks[blockIndex].exercises)
          ..removeAt(exerciseIndex);
    blocks[blockIndex] = blocks[blockIndex].copyWith(exercises: exercises);
    await _persistBlocks(blocks);
  }

  Future<void> _removeBlock(int blockIndex) async {
    final routine = _workingRoutine;
    if (routine == null) return;
    _expandedKeys.removeWhere((k) => k.startsWith('$blockIndex:'));
    final blocks = List<WorkoutBlockModel>.from(routine.blocks)
      ..removeAt(blockIndex);
    await _persistBlocks(blocks);
  }

  Future<void> _openEditRoutineModal() async {
    final current = _workingRoutine;
    if (current == null) return;
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final result = await showDialog<({String name, String? description})>(
      context: context,
      builder: (context) => EditRoutineDialog(
        tokens: tokens,
        initialName: current.name,
        initialDescription: current.description,
      ),
    );
    if (result == null || _workingRoutine == null) return;

    setState(() {
      _saving = true;
      _errorBanner = null;
      _workingRoutine = _workingRoutine!.copyWith(
        name: result.name,
        description: result.description,
        clearDescription: result.description == null,
      );
    });

    try {
      final saved = await ref
          .read(routineRepositoryProvider)
          .updateRoutineDetails(
            current.id,
            name: result.name,
            description: result.description,
          );
      if (!mounted) return;
      setState(() {
        _workingRoutine = saved;
        _saving = false;
      });
      ref.invalidate(routinesProvider);
      ref.invalidate(routineDetailProvider(widget.routineId));
      ref.invalidate(dashboardSummaryProvider);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorBanner = err.toString();
      });
    }
  }

  Future<void> _openEditBlockModal(int blockIndex) async {
    final current = _workingRoutine;
    if (current == null) return;
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final updatedBlock = await showDialog<WorkoutBlockModel>(
      context: context,
      builder: (context) => AddBlockDialog(
        tokens: tokens,
        initialBlock: current.blocks[blockIndex],
      ),
    );
    if (updatedBlock == null || _workingRoutine == null) return;

    final blocks = List<WorkoutBlockModel>.from(_workingRoutine!.blocks);
    blocks[blockIndex] = updatedBlock;
    await _persistBlocks(blocks);
  }

  Future<void> _openAddBlockModal() async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final newBlock = await showDialog<WorkoutBlockModel>(
      context: context,
      builder: (context) => AddBlockDialog(tokens: tokens),
    );
    if (newBlock == null || _workingRoutine == null) return;

    final blocks = List<WorkoutBlockModel>.from(_workingRoutine!.blocks)
      ..add(newBlock);
    await _persistBlocks(blocks);
  }

  Future<void> _openAddExerciseModal(int blockIndex) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final picked = await showDialog<Exercise>(
      context: context,
      builder: (context) => AddExerciseDialog(tokens: tokens),
    );
    if (picked == null || _workingRoutine == null) return;

    final blocks = List<WorkoutBlockModel>.from(_workingRoutine!.blocks);
    final remaining = blocks[blockIndex].remainingSets;
    if (remaining != null && remaining <= 0) return;
    final defaultSets = remaining == null ? 3 : remaining.clamp(1, 3);
    final exercises =
        List<BlockExerciseModel>.from(blocks[blockIndex].exercises)
          ..add(
            BlockExerciseModel(
              id: 'temp-${DateTime.now().microsecondsSinceEpoch}',
              exerciseId: picked.id,
              orderIndex: blocks[blockIndex].exercises.length,
              sets: defaultSets,
              reps: 10,
              weightKg: null,
              exercise: RoutineExerciseSummary(
                id: picked.id,
                slug: picked.slug,
                name: picked.name,
                muscleGroup: picked.muscleGroup,
                equipment: picked.equipment,
                animationUrl: picked.animationUrl,
              ),
            ),
          );
    blocks[blockIndex] = blocks[blockIndex].copyWith(exercises: exercises);
    await _persistBlocks(blocks);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final routineAsync = ref.watch(routineDetailProvider(widget.routineId));

    _workingRoutine ??= widget.initialRoutine ?? routineAsync.value;
    final routine = _workingRoutine;

    return AppNavShell(
      activeSection: NavSection.routines,
      child: routine != null
          ? _buildDetailBody(context, routine, tokens)
          : routineAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (err, _) => Center(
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
                _workingRoutine = loaded;
                return _buildDetailBody(context, loaded, tokens);
              },
            ),
    );
  }

  Widget _buildDetailBody(
    BuildContext context,
    RoutineModel routine,
    AppThemeTokens tokens,
  ) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        isCompact ? 16 : 28,
        horizontalPadding,
        screenWidth < 500 ? 104 : 36,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    identifier: 'back-to-routines-button',
                    child: TextButton.icon(
                      key: const Key('back_to_routines_button'),
                      onPressed: () => context.go('/routines'),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(AppStrings.backToRoutines),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_saving) ...[
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.brand,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Semantics(
                        identifier: 'start-workout-detail-button',
                        child: ElevatedButton.icon(
                          key: const Key('start_workout_detail_button'),
                          onPressed: _saving ? null : () => _startWorkout(routine),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text(AppStrings.startWorkoutButton),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(
                        routine.name,
                        style: isCompact
                            ? theme.textTheme.headlineMedium
                            : theme.textTheme.displaySmall,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: AppStrings.editRoutineTooltip,
                    child: Semantics(
                      identifier: 'edit-routine-button',
                      label: AppStrings.editRoutineTooltip,
                      button: true,
                      child: IconButton(
                        key: const Key('edit_routine_button'),
                        onPressed: _saving ? null : _openEditRoutineModal,
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        hoverColor: AppColors.brand.withValues(alpha: 0.12),
                        style: IconButton.styleFrom(
                          backgroundColor: tokens.card,
                          side: BorderSide(color: tokens.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (routine.description != null &&
                  routine.description!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  routine.description!,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (_errorBanner != null) ...[
                const SizedBox(height: AppSpacing.md),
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
                    style: AppTypography.label.copyWith(color: AppColors.error),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              for (var bIdx = 0; bIdx < routine.blocks.length; bIdx++) ...[
                WorkoutBlockCard(
                  blockIndex: bIdx,
                  block: routine.blocks[bIdx],
                  tokens: tokens,
                  expandedKeys: _expandedKeys,
                  saving: _saving,
                  onToggleExpanded: _toggleExpanded,
                  onUpdateExercise: (exIdx, updated) =>
                      _updateExercise(bIdx, exIdx, updated),
                  onRemoveExercise: (exIdx) => _removeExercise(bIdx, exIdx),
                  onAddExercise: () => _openAddExerciseModal(bIdx),
                  onEditBlock: () => _openEditBlockModal(bIdx),
                  onRemoveBlock: () => _removeBlock(bIdx),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  identifier: 'add-block-button',
                  child: OutlinedButton.icon(
                    key: const Key('add_block_button'),
                    onPressed: _saving ? null : _openAddBlockModal,
                    icon: const Icon(Icons.layers_outlined, size: 18),
                    label: Text(AppStrings.addBlockButton),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brand,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      side: BorderSide(
                        color: AppColors.brand.withValues(alpha: 0.6),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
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
