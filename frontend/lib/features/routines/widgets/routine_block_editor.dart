import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/exercises/exercise_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:material_ui/material_ui.dart';

class WorkoutBlockCard extends StatelessWidget {
  const WorkoutBlockCard({
    super.key,
    required this.blockIndex,
    required this.block,
    required this.tokens,
    required this.expandedKeys,
    required this.onToggleExpanded,
    required this.onUpdateExercise,
    required this.onRemoveExercise,
    required this.onAddExercise,
    required this.onRemoveBlock,
    this.onEditBlock,
    this.saving = false,
    this.showPerExerciseSave = true,
  });

  final int blockIndex;
  final WorkoutBlockModel block;
  final AppThemeTokens tokens;
  final Set<String> expandedKeys;
  final ValueChanged<String> onToggleExpanded;
  final void Function(int exerciseIndex, BlockExerciseModel updated)
      onUpdateExercise;
  final void Function(int exerciseIndex) onRemoveExercise;
  final VoidCallback onAddExercise;
  final VoidCallback onRemoveBlock;
  final VoidCallback? onEditBlock;
  final bool saving;
  final bool showPerExerciseSave;

  @override
  Widget build(BuildContext context) {
    final blockTitle = (block.name != null && block.name!.trim().isNotEmpty)
        ? block.name!
        : 'Block ${blockIndex + 1}';
    final maxSets = block.maxTotalSets;
    final remainingSets = block.remainingSets;
    final canAddMoreSets = remainingSets == null || remainingSets > 0;

    return Container(
      key: Key('workout_block_$blockIndex'),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            blockTitle,
                            style: AppTypography.title.copyWith(fontSize: 18),
                          ),
                        ),
                        if (onEditBlock != null) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: AppStrings.editBlockTooltip,
                            child: Semantics(
                              identifier: 'edit-block-$blockIndex',
                              label: AppStrings.editBlockTooltip,
                              button: true,
                              child: IconButton(
                                key: Key('edit_block_$blockIndex'),
                                onPressed: saving ? null : onEditBlock,
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 17,
                                  color: AppColors.textSecondary,
                                ),
                                hoverColor:
                                    AppColors.brand.withValues(alpha: 0.12),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 30,
                                  minHeight: 30,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _BlockPill(
                          label: block.groupingLabel.toUpperCase(),
                          color: tokens.info,
                        ),
                        _BlockPill(
                          label:
                              '${block.protocolLabel.toUpperCase()} · ${block.timingSummary.toUpperCase()}',
                          color: tokens.warning,
                        ),
                        if (maxSets != null)
                          _BlockPill(
                            pillKey: Key('block_set_budget_$blockIndex'),
                            label:
                                '${block.assignedSets}/$maxSets ${AppStrings.setsAssignedSuffix}',
                            color: remainingSets == 0
                                ? AppColors.brand
                                : tokens.info,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: AppStrings.removeBlockTooltip,
                child: IconButton(
                  key: Key('remove_block_$blockIndex'),
                  onPressed: saving ? null : onRemoveBlock,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.error,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (block.exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                AppStrings.emptyBlockHint,
                style: AppTypography.body.copyWith(fontSize: 13),
              ),
            )
          else
            for (var exIdx = 0; exIdx < block.exercises.length; exIdx++) ...[
              _ExpandableBlockExerciseTile(
                key: ValueKey('block_${blockIndex}_ex_$exIdx'),
                blockIndex: blockIndex,
                exerciseIndex: exIdx,
                item: block.exercises[exIdx],
                tokens: tokens,
                expanded: expandedKeys.contains('$blockIndex:$exIdx'),
                saving: saving,
                canAddSet: canAddMoreSets,
                showSaveButton: showPerExerciseSave,
                onToggleExpanded: () => onToggleExpanded('$blockIndex:$exIdx'),
                onSave: (updated) => onUpdateExercise(exIdx, updated),
                onRemove: () => onRemoveExercise(exIdx),
              ),
              if (exIdx < block.exercises.length - 1)
                const SizedBox(height: 10),
            ],
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
              message: canAddMoreSets ? '' : AppStrings.blockSetLimitReachedHint,
              child: Semantics(
                identifier: 'add-exercise-block-$blockIndex',
                child: OutlinedButton.icon(
                  key: Key('add_exercise_block_$blockIndex'),
                  onPressed: (saving || !canAddMoreSets) ? null : onAddExercise,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(AppStrings.addExerciseButton),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand,
                    side: BorderSide(
                      color: AppColors.brand.withValues(alpha: 0.55),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockPill extends StatelessWidget {
  const _BlockPill({
    this.pillKey,
    required this.label,
    required this.color,
  });

  final Key? pillKey;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: pillKey,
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

class _ExpandableBlockExerciseTile extends StatefulWidget {
  const _ExpandableBlockExerciseTile({
    super.key,
    required this.blockIndex,
    required this.exerciseIndex,
    required this.item,
    required this.tokens,
    required this.expanded,
    required this.saving,
    required this.canAddSet,
    required this.showSaveButton,
    required this.onToggleExpanded,
    required this.onSave,
    required this.onRemove,
  });

  final int blockIndex;
  final int exerciseIndex;
  final BlockExerciseModel item;
  final AppThemeTokens tokens;
  final bool expanded;
  final bool saving;
  final bool canAddSet;
  final bool showSaveButton;
  final VoidCallback onToggleExpanded;
  final ValueChanged<BlockExerciseModel> onSave;
  final VoidCallback onRemove;

  @override
  State<_ExpandableBlockExerciseTile> createState() =>
      _ExpandableBlockExerciseTileState();
}

class _ExpandableBlockExerciseTileState
    extends State<_ExpandableBlockExerciseTile> {
  final List<TextEditingController> _repsControllers = [];
  final List<TextEditingController> _weightControllers = [];

  String _formatWeight(double? weight) {
    if (weight == null) return '';
    return weight % 1 == 0
        ? weight.toStringAsFixed(0)
        : weight.toStringAsFixed(1);
  }

  void _syncControllers(List<SetDetailModel> details) {
    for (final c in _repsControllers) {
      c.dispose();
    }
    for (final c in _weightControllers) {
      c.dispose();
    }
    _repsControllers.clear();
    _weightControllers.clear();
    for (final s in details) {
      _repsControllers.add(
        TextEditingController(text: s.reps?.toString() ?? ''),
      );
      _weightControllers.add(
        TextEditingController(text: _formatWeight(s.weightKg)),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _syncControllers(widget.item.resolvedSetDetails);
  }

  @override
  void didUpdateWidget(covariant _ExpandableBlockExerciseTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.item.resolvedSetDetails;
    if (oldWidget.item.exerciseId != widget.item.exerciseId ||
        incoming.length != _repsControllers.length) {
      _syncControllers(incoming);
    }
  }

  @override
  void dispose() {
    for (final c in _repsControllers) {
      c.dispose();
    }
    for (final c in _weightControllers) {
      c.dispose();
    }
    super.dispose();
  }

  BlockExerciseModel _buildUpdated() {
    final details = <SetDetailModel>[];
    for (var i = 0; i < _repsControllers.length; i++) {
      final parsedReps = int.tryParse(_repsControllers[i].text.trim());
      final parsedWeight = double.tryParse(
        _weightControllers[i].text.trim().replaceAll(',', '.'),
      );
      details.add(SetDetailModel(reps: parsedReps, weightKg: parsedWeight));
    }
    return widget.item.copyWith(setDetails: details);
  }

  void _addSet() {
    if (!widget.canAddSet || _repsControllers.length >= 50) return;
    final lastReps = _repsControllers.isNotEmpty ? _repsControllers.last.text : '';
    final lastWeight =
        _weightControllers.isNotEmpty ? _weightControllers.last.text : '';
    setState(() {
      _repsControllers.add(TextEditingController(text: lastReps));
      _weightControllers.add(TextEditingController(text: lastWeight));
    });
    widget.onSave(_buildUpdated());
  }

  void _removeSetAt(int index) {
    if (_repsControllers.length <= 1) return;
    final repsCtrl = _repsControllers.removeAt(index);
    final weightCtrl = _weightControllers.removeAt(index);
    repsCtrl.dispose();
    weightCtrl.dispose();
    setState(() {});
    widget.onSave(_buildUpdated());
  }

  void _saveEdits() {
    widget.onSave(_buildUpdated());
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final tokens = widget.tokens;
    final summary = item.exercise;
    final thumb = summary?.thumbnailUrl;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: widget.expanded
              ? AppColors.brand.withValues(alpha: 0.55)
              : tokens.border,
        ),
      ),
      child: Column(
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              key: Key(
                'block_exercise_header_${widget.blockIndex}_${widget.exerciseIndex}',
              ),
              onTap: widget.onToggleExpanded,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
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
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : const Icon(
                              Icons.fitness_center_rounded,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary?.name ?? item.exerciseId,
                            style: AppTypography.title.copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (summary != null)
                                Text(
                                  summary.muscleGroupLabel,
                                  style: AppTypography.body.copyWith(
                                    fontSize: 12,
                                  ),
                                ),
                              Text(
                                item.compactMetrics,
                                style: AppTypography.mono.copyWith(
                                  fontSize: 12,
                                  color: AppColors.brand,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: widget.expanded ? 0.5 : 0.0,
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
            crossFadeState: widget.expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(color: tokens.border, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 54,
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.weightColumnLabel,
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 36),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _repsControllers.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 54,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.card,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                                border: Border.all(color: tokens.border),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${i + 1}',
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
                              key: i == 0
                                  ? Key(
                                      'reps_input_${widget.blockIndex}_${widget.exerciseIndex}',
                                    )
                                  : Key(
                                      'reps_input_${widget.blockIndex}_${widget.exerciseIndex}_$i',
                                    ),
                              controller: _repsControllers[i],
                              keyboardType: TextInputType.number,
                              onChanged: widget.showSaveButton
                                  ? null
                                  : (_) => _saveEdits(),
                              style: AppTypography.mono,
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              key: i == 0
                                  ? Key(
                                      'weight_input_${widget.blockIndex}_${widget.exerciseIndex}',
                                    )
                                  : Key(
                                      'weight_input_${widget.blockIndex}_${widget.exerciseIndex}_$i',
                                    ),
                              controller: _weightControllers[i],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: widget.showSaveButton
                                  ? null
                                  : (_) => _saveEdits(),
                              style: AppTypography.mono,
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
                          const SizedBox(width: 6),
                          IconButton(
                            key: i == _repsControllers.length - 1
                                ? Key(
                                    'remove_set_${widget.blockIndex}_${widget.exerciseIndex}',
                                  )
                                : Key(
                                    'remove_set_${widget.blockIndex}_${widget.exerciseIndex}_$i',
                                  ),
                            onPressed:
                                (_repsControllers.length > 1 && !widget.saving)
                                    ? () => _removeSetAt(i)
                                    : null,
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                              size: 18,
                            ),
                            color: AppColors.error,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Tooltip(
                            message: widget.canAddSet
                                ? ''
                                : AppStrings.blockSetLimitReachedHint,
                            child: OutlinedButton.icon(
                              key: Key(
                                'add_set_${widget.blockIndex}_${widget.exerciseIndex}',
                              ),
                              onPressed: (widget.saving || !widget.canAddSet)
                                  ? null
                                  : _addSet,
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text(AppStrings.addSetButton),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: BorderSide(color: tokens.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                ),
                              ),
                            ),
                          ),
                          Tooltip(
                            message: AppStrings.removeExerciseTooltip,
                            child: IconButton(
                              key: Key(
                                'remove_exercise_${widget.blockIndex}_${widget.exerciseIndex}',
                              ),
                              onPressed: widget.saving ? null : widget.onRemove,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (widget.showSaveButton)
                        ElevatedButton(
                          key: Key(
                            'save_exercise_${widget.blockIndex}_${widget.exerciseIndex}',
                          ),
                          onPressed: widget.saving ? null : _saveEdits,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(88, 38),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          child: const Text(AppStrings.saveChangesButton),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AddBlockDialog extends StatefulWidget {
  const AddBlockDialog({
    super.key,
    required this.tokens,
    this.initialBlock,
  });

  final AppThemeTokens tokens;
  final WorkoutBlockModel? initialBlock;

  @override
  State<AddBlockDialog> createState() => _AddBlockDialogState();
}

class _AddBlockDialogState extends State<AddBlockDialog> {
  final _nameController = TextEditingController();
  String _groupingType = 'straight_set';
  String _timingProtocol = 'fixed_rest';

  final _restController = TextEditingController(text: '90');
  final _intervalController = TextEditingController(text: '60');
  final _totalMinutesController = TextEditingController(text: '10');
  final _durationController = TextEditingController(text: '720');
  final _workController = TextEditingController(text: '20');
  final _tabataRestController = TextEditingController(text: '10');
  final _roundsController = TextEditingController(text: '8');
  final _timeCapController = TextEditingController(text: '900');

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBlock;
    if (initial != null) {
      _nameController.text = initial.name ?? '';
      _groupingType = initial.groupingType;
      _timingProtocol = initial.timingProtocol;
      final cfg = initial.timingConfig;
      switch (initial.timingProtocol) {
        case 'fixed_rest':
          if (cfg['rest_seconds'] != null) {
            _restController.text = '${cfg['rest_seconds']}';
          }
        case 'emom':
          if (cfg['interval_seconds'] != null) {
            _intervalController.text = '${cfg['interval_seconds']}';
          }
          if (cfg['total_minutes'] != null) {
            _totalMinutesController.text = '${cfg['total_minutes']}';
          }
        case 'amrap':
          if (cfg['duration_seconds'] != null) {
            _durationController.text = '${cfg['duration_seconds']}';
          }
        case 'tabata':
          if (cfg['work_seconds'] != null) {
            _workController.text = '${cfg['work_seconds']}';
          }
          if (cfg['rest_seconds'] != null) {
            _tabataRestController.text = '${cfg['rest_seconds']}';
          }
          if (cfg['rounds'] != null) {
            _roundsController.text = '${cfg['rounds']}';
          }
        case 'for_time':
          if (cfg['time_cap_seconds'] != null) {
            _timeCapController.text = '${cfg['time_cap_seconds']}';
          }
      }
    }
  }

  static const _groupings = [
    ('straight_set', 'Straight Set'),
    ('superset', 'Superset'),
    ('circuit', 'Circuit'),
  ];

  static const _protocols = [
    ('fixed_rest', 'Fixed Rest'),
    ('emom', 'EMOM'),
    ('amrap', 'AMRAP'),
    ('tabata', 'Tabata'),
    ('for_time', 'For Time'),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _restController.dispose();
    _intervalController.dispose();
    _totalMinutesController.dispose();
    _durationController.dispose();
    _workController.dispose();
    _tabataRestController.dispose();
    _roundsController.dispose();
    _timeCapController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildTimingConfig() {
    int parseInt(TextEditingController c, int fallback) =>
        int.tryParse(c.text.trim()) ?? fallback;

    return switch (_timingProtocol) {
      'fixed_rest' => {
          'rest_seconds': parseInt(_restController, 90).clamp(0, 3600),
        },
      'emom' => {
          'interval_seconds': parseInt(_intervalController, 60).clamp(10, 600),
          'total_minutes': parseInt(_totalMinutesController, 10).clamp(1, 180),
        },
      'amrap' => {
          'duration_seconds': parseInt(_durationController, 720).clamp(30, 7200),
        },
      'tabata' => {
          'work_seconds': parseInt(_workController, 20).clamp(5, 300),
          'rest_seconds': parseInt(_tabataRestController, 10).clamp(5, 300),
          'rounds': parseInt(_roundsController, 8).clamp(1, 50),
        },
      'for_time' => {
          'time_cap_seconds': parseInt(_timeCapController, 900).clamp(30, 7200),
        },
      _ => {'rest_seconds': 90},
    };
  }

  void _confirm() {
    final trimmedName = _nameController.text.trim();
    final initial = widget.initialBlock;
    final result = initial != null
        ? initial
            .copyWith(
              name: trimmedName.isEmpty ? null : trimmedName,
              clearName: trimmedName.isEmpty,
              groupingType: _groupingType,
              timingProtocol: _timingProtocol,
              timingConfig: _buildTimingConfig(),
            )
            .clampedToProtocolBudget()
        : WorkoutBlockModel(
            id: 'temp-block-${DateTime.now().microsecondsSinceEpoch}',
            orderIndex: 0,
            name: trimmedName.isEmpty ? null : trimmedName,
            groupingType: _groupingType,
            timingProtocol: _timingProtocol,
            timingConfig: _buildTimingConfig(),
            exercises: const [],
          );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final isEditing = widget.initialBlock != null;

    return AlertDialog(
      key: const Key('add_block_dialog'),
      backgroundColor: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border),
      ),
      title: Text(
        isEditing
            ? AppStrings.editBlockDialogTitle
            : AppStrings.addBlockDialogTitle,
        style: AppTypography.title,
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('add_block_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: AppStrings.blockNameLabel,
                  hintText: AppStrings.blockNameHint,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.groupingTypeLabel,
                style: AppTypography.label.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _groupings.map((entry) {
                  final (value, label) = entry;
                  final selected = _groupingType == value;
                  return _DialogChip(
                    chipKey: Key('block_grouping_$value'),
                    label: label,
                    selected: selected,
                    accent: tokens.info,
                    tokens: tokens,
                    onTap: () => setState(() => _groupingType = value),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.timingProtocolLabel,
                style: AppTypography.label.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _protocols.map((entry) {
                  final (value, label) = entry;
                  final selected = _timingProtocol == value;
                  return _DialogChip(
                    chipKey: Key('block_protocol_$value'),
                    label: label,
                    selected: selected,
                    accent: tokens.warning,
                    tokens: tokens,
                    onTap: () => setState(() => _timingProtocol = value),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              _buildProtocolFields(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text(AppStrings.cancelButton),
        ),
        ElevatedButton(
          key: const Key('confirm_add_block_button'),
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
          child: Text(
            isEditing
                ? AppStrings.saveChangesButton
                : AppStrings.addBlockButton,
          ),
        ),
      ],
    );
  }

  Widget _buildProtocolFields() {
    return switch (_timingProtocol) {
      'fixed_rest' => TextField(
          controller: _restController,
          keyboardType: TextInputType.number,
          style: AppTypography.mono,
          decoration: const InputDecoration(
            labelText: AppStrings.restSecondsLabel,
          ),
        ),
      'emom' => Row(
          children: [
            Expanded(
              child: TextField(
                controller: _intervalController,
                keyboardType: TextInputType.number,
                style: AppTypography.mono,
                decoration: const InputDecoration(
                  labelText: AppStrings.intervalSecondsLabel,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _totalMinutesController,
                keyboardType: TextInputType.number,
                style: AppTypography.mono,
                decoration: const InputDecoration(
                  labelText: AppStrings.totalMinutesLabel,
                ),
              ),
            ),
          ],
        ),
      'amrap' => TextField(
          controller: _durationController,
          keyboardType: TextInputType.number,
          style: AppTypography.mono,
          decoration: const InputDecoration(
            labelText: AppStrings.durationSecondsLabel,
          ),
        ),
      'tabata' => Row(
          children: [
            Expanded(
              child: TextField(
                controller: _workController,
                keyboardType: TextInputType.number,
                style: AppTypography.mono,
                decoration: const InputDecoration(
                  labelText: AppStrings.workSecondsLabel,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _tabataRestController,
                keyboardType: TextInputType.number,
                style: AppTypography.mono,
                decoration: const InputDecoration(
                  labelText: AppStrings.restSecondsLabel,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _roundsController,
                keyboardType: TextInputType.number,
                style: AppTypography.mono,
                decoration: const InputDecoration(
                  labelText: AppStrings.roundsLabel,
                ),
              ),
            ),
          ],
        ),
      'for_time' => TextField(
          controller: _timeCapController,
          keyboardType: TextInputType.number,
          style: AppTypography.mono,
          decoration: const InputDecoration(
            labelText: AppStrings.timeCapSecondsLabel,
          ),
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _DialogChip extends StatelessWidget {
  const _DialogChip({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.accent,
    required this.tokens,
    required this.onTap,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final Color accent;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: chipKey,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.16) : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: selected ? accent : tokens.border),
          ),
          child: Text(
            label,
            style: AppTypography.label.copyWith(
              fontSize: 12,
              color: selected ? accent : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class AddExerciseDialog extends ConsumerStatefulWidget {
  const AddExerciseDialog({super.key, required this.tokens});

  final AppThemeTokens tokens;

  @override
  ConsumerState<AddExerciseDialog> createState() => _AddExerciseDialogState();
}

class _AddExerciseDialogState extends ConsumerState<AddExerciseDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final exercisesAsync = ref.watch(exercisesProvider);
    final tokens = widget.tokens;

    return AlertDialog(
      key: const Key('add_exercise_dialog'),
      backgroundColor: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border),
      ),
      title: Text(
        AppStrings.addExerciseDialogTitle,
        style: AppTypography.title,
      ),
      content: SizedBox(
        width: 420,
        height: 400,
        child: Column(
          children: [
            TextField(
              key: const Key('add_exercise_search'),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: AppStrings.searchExercisesHint,
                prefixIcon: Icon(Icons.search_rounded, size: 18),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: exercisesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
                error: (err, _) => Center(child: Text(err.toString())),
                data: (items) {
                  final filtered = _query.isEmpty
                      ? items
                      : items
                          .where(
                            (e) =>
                                e.name.toLowerCase().contains(_query) ||
                                e.muscleGroupLabel
                                    .toLowerCase()
                                    .contains(_query),
                          )
                          .toList();
                  return ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final ex = filtered[index];
                      return InkWell(
                        key: Key('pick_exercise_${ex.slug}'),
                        onTap: () => Navigator.of(context).pop(ex),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ex.name,
                                      style: AppTypography.label.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${ex.muscleGroupLabel} · ${ex.equipmentLabel}',
                                      style: AppTypography.body.copyWith(
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.add_circle_outline_rounded,
                                color: AppColors.brand,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancelButton),
        ),
      ],
    );
  }
}

class EditRoutineDialog extends StatefulWidget {
  const EditRoutineDialog({
    super.key,
    required this.tokens,
    required this.initialName,
    this.initialDescription,
  });

  final AppThemeTokens tokens;
  final String initialName;
  final String? initialDescription;

  @override
  State<EditRoutineDialog> createState() => _EditRoutineDialogState();
}

class _EditRoutineDialogState extends State<EditRoutineDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _descriptionController =
        TextEditingController(text: widget.initialDescription ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;
    final trimmedDesc = _descriptionController.text.trim();
    Navigator.of(context).pop((
      name: _nameController.text.trim(),
      description: trimmedDesc.isEmpty ? null : trimmedDesc,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;

    return AlertDialog(
      key: const Key('edit_routine_dialog'),
      backgroundColor: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border),
      ),
      title: Text(AppStrings.editRoutineDialogTitle, style: AppTypography.title),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('edit_routine_name_field'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? AppStrings.routineNameRequired
                    : null,
                decoration: const InputDecoration(
                  labelText: AppStrings.routineNameLabel,
                  hintText: AppStrings.routineNameHint,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('edit_routine_description_field'),
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: AppStrings.routineDescriptionLabel,
                  hintText: AppStrings.routineDescriptionHint,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text(AppStrings.cancelButton),
        ),
        ElevatedButton(
          key: const Key('confirm_edit_routine_button'),
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
          child: const Text(AppStrings.saveChangesButton),
        ),
      ],
    );
  }
}
