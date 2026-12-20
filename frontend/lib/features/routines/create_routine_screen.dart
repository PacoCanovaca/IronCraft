import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/dashboard/dashboard_provider.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_provider.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';
import 'package:ironcraft/features/routines/widgets/routine_block_editor.dart';
import 'package:material_ui/material_ui.dart';

class CreateRoutineScreen extends ConsumerStatefulWidget {
  const CreateRoutineScreen({super.key});

  @override
  ConsumerState<CreateRoutineScreen> createState() =>
      _CreateRoutineScreenState();
}

class _CreateRoutineScreenState extends ConsumerState<CreateRoutineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<WorkoutBlockModel> _blocks = [];
  final Set<String> _expandedKeys = <String>{};
  bool _submitting = false;
  String? _errorBanner;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _toggleExpanded(String key) {
    setState(() {
      if (!_expandedKeys.remove(key)) {
        _expandedKeys.add(key);
      }
    });
  }

  void _updateExercise(
    int blockIndex,
    int exerciseIndex,
    BlockExerciseModel updated,
  ) {
    setState(() {
      final exercises =
          List<BlockExerciseModel>.from(_blocks[blockIndex].exercises);
      exercises[exerciseIndex] = updated;
      _blocks[blockIndex] = _blocks[blockIndex].copyWith(exercises: exercises);
    });
  }

  void _removeExercise(int blockIndex, int exerciseIndex) {
    setState(() {
      _expandedKeys.remove('$blockIndex:$exerciseIndex');
      final exercises =
          List<BlockExerciseModel>.from(_blocks[blockIndex].exercises)
            ..removeAt(exerciseIndex);
      _blocks[blockIndex] = _blocks[blockIndex].copyWith(exercises: exercises);
    });
  }

  void _removeBlock(int blockIndex) {
    setState(() {
      _expandedKeys.removeWhere((k) => k.startsWith('$blockIndex:'));
      _blocks.removeAt(blockIndex);
    });
  }

  Future<void> _openEditBlockModal(int blockIndex) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final updatedBlock = await showDialog<WorkoutBlockModel>(
      context: context,
      builder: (context) => AddBlockDialog(
        tokens: tokens,
        initialBlock: _blocks[blockIndex],
      ),
    );
    if (updatedBlock == null) return;
    setState(() => _blocks[blockIndex] = updatedBlock);
  }

  Future<void> _openAddBlockModal() async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final newBlock = await showDialog<WorkoutBlockModel>(
      context: context,
      builder: (context) => AddBlockDialog(tokens: tokens),
    );
    if (newBlock == null) return;
    setState(() => _blocks.add(newBlock));
  }

  Future<void> _openAddExerciseModal(int blockIndex) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final picked = await showDialog<Exercise>(
      context: context,
      builder: (context) => AddExerciseDialog(tokens: tokens),
    );
    if (picked == null) return;

    setState(() {
      final remaining = _blocks[blockIndex].remainingSets;
      if (remaining != null && remaining <= 0) return;
      final defaultSets = remaining == null ? 3 : remaining.clamp(1, 3);
      final exercises =
          List<BlockExerciseModel>.from(_blocks[blockIndex].exercises)
            ..add(
              BlockExerciseModel(
                id: 'temp-${DateTime.now().microsecondsSinceEpoch}',
                exerciseId: picked.id,
                orderIndex: _blocks[blockIndex].exercises.length,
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
      _blocks[blockIndex] = _blocks[blockIndex].copyWith(exercises: exercises);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorBanner = null;
    });

    try {
      await ref.read(routineRepositoryProvider).createRoutine(
            name: _nameController.text,
            description: _descriptionController.text,
            blocks: _blocks,
          );
      ref.invalidate(routinesProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (!mounted) return;
      context.go('/routines');
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorBanner = err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorBanner = AppStrings.unexpectedError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    return AppNavShell(
      activeSection: NavSection.routines,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          isCompact ? 16 : 28,
          horizontalPadding,
          screenWidth < 500 ? 104 : 40,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      identifier: 'back-to-routines-button',
                      child: TextButton.icon(
                        key: const Key('back_to_routines_button'),
                        onPressed:
                            _submitting ? null : () => context.go('/routines'),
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
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    header: true,
                    child: Text(
                      AppStrings.createRoutineTitle,
                      style: isCompact
                          ? theme.textTheme.headlineMedium
                          : theme.textTheme.displaySmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppStrings.createRoutineSubtitle,
                    style: theme.textTheme.bodyMedium,
                  ),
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
                        style: AppTypography.label
                            .copyWith(color: AppColors.error),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: tokens.card,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          identifier: 'create-routine-name-field',
                          child: TextFormField(
                            key: const Key('create_routine_name_field'),
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            validator: (val) =>
                                (val == null || val.trim().isEmpty)
                                    ? AppStrings.routineNameRequired
                                    : null,
                            decoration: InputDecoration(
                              labelText: AppStrings.routineNameLabel,
                              hintText: AppStrings.routineNameHint,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          identifier: 'create-routine-description-field',
                          child: TextFormField(
                            key: const Key('create_routine_description_field'),
                            controller: _descriptionController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: AppStrings.routineDescriptionLabel,
                              hintText: AppStrings.routineDescriptionHint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_blocks.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: tokens.card,
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Text(
                        AppStrings.noBlocksYetHint,
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    for (var bIdx = 0; bIdx < _blocks.length; bIdx++) ...[
                      WorkoutBlockCard(
                        blockIndex: bIdx,
                        block: _blocks[bIdx],
                        tokens: tokens,
                        expandedKeys: _expandedKeys,
                        saving: _submitting,
                        showPerExerciseSave: false,
                        onToggleExpanded: _toggleExpanded,
                        onUpdateExercise: (exIdx, updated) =>
                            _updateExercise(bIdx, exIdx, updated),
                        onRemoveExercise: (exIdx) =>
                            _removeExercise(bIdx, exIdx),
                        onAddExercise: () => _openAddExerciseModal(bIdx),
                        onEditBlock: () => _openEditBlockModal(bIdx),
                        onRemoveBlock: () => _removeBlock(bIdx),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      Semantics(
                        identifier: 'add-block-button',
                        child: OutlinedButton.icon(
                          key: const Key('add_block_button'),
                          onPressed: _submitting ? null : _openAddBlockModal,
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
                      Semantics(
                        identifier: 'create-routine-submit-button',
                        child: ElevatedButton.icon(
                          key: const Key('create_routine_submit_button'),
                          onPressed: _submitting ? null : _submit,
                          icon: _submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.onBrand,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 18),
                          label: Text(AppStrings.createRoutineButton),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(180, 48),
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
