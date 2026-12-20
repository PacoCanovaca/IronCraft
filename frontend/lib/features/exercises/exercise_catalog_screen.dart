import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/exercises/exercise_provider.dart';
import 'package:material_ui/material_ui.dart';

int catalogCrossAxisCount(double width) {
  if (width >= 1200) return 5;
  if (width >= 900) return 4;
  if (width >= 600) return 3;
  return 2;
}

/// Minimum width matches a small mobile viewport (340px); expands up to 50% of
/// the screen width only once 50% >= minimum width (minimum always wins).
double filterPanelWidth(double screenWidth, double availableWidth) {
  const minWidth = 340.0;
  final halfScreen = screenWidth * 0.5;
  final target = halfScreen >= minWidth ? halfScreen : minWidth;
  return target.clamp(0.0, availableWidth);
}

/// 16 frames * 85 ms = 1360 ms per loop -> 3 loops = 4080 ms.
const Duration _kHoverGifThreeLoops = Duration(milliseconds: 4080);

class ExerciseCatalogScreen extends ConsumerStatefulWidget {
  const ExerciseCatalogScreen({super.key});

  @override
  ConsumerState<ExerciseCatalogScreen> createState() =>
      _ExerciseCatalogScreenState();
}

class _ExerciseCatalogScreenState extends ConsumerState<ExerciseCatalogScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final exercisesAsync = ref.watch(exercisesProvider);
    final filters = ref.watch(exerciseFiltersProvider);

    return AppNavShell(
      activeSection: NavSection.exercises,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final screenWidth = MediaQuery.sizeOf(context).width;
          final isCompact = width < 600;
          final horizontalPadding = isCompact ? 16.0 : 32.0;
          final contentWidth =
              (width - horizontalPadding * 2).clamp(0.0, 1360.0);
          final crossAxisCount = catalogCrossAxisCount(contentWidth);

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
                        16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeaderSection(
                            exercisesAsync: exercisesAsync,
                            filters: filters,
                            isCompact: isCompact,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _FilterToolbar(
                            searchController: _searchController,
                            filters: filters,
                            exercisesAsync: exercisesAsync,
                            isCompact: isCompact,
                            screenWidth: screenWidth,
                            availableWidth: contentWidth,
                            tokens: tokens,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ...exercisesAsync.when(
                loading: () => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                ],
                error: (err, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _ErrorState(
                      message: err.toString(),
                      onRetry: () => ref.invalidate(exercisesProvider),
                      tokens: tokens,
                    ),
                  ),
                ],
                data: (allExercises) {
                  final filtered = applyExerciseFilters(allExercises, filters);
                  if (filtered.isEmpty) {
                    return [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(
                          onClear: () {
                            _searchController.clear();
                            ref
                                .read(exerciseFiltersProvider.notifier)
                                .clearAll();
                          },
                          tokens: tokens,
                        ),
                      ),
                    ];
                  }

                  final spacing = isCompact ? 12.0 : 16.0;
                  final aspectRatio = isCompact ? 0.72 : 0.78;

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
                            child: GridView.builder(
                              key: const Key('exercise_catalog_grid'),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filtered.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: spacing,
                                mainAxisSpacing: spacing,
                                childAspectRatio: aspectRatio,
                              ),
                              itemBuilder: (context, index) {
                                final exercise = filtered[index];
                                return _ExerciseCard(
                                  exercise: exercise,
                                  tokens: tokens,
                                  onTap: () => context.go(
                                    '/exercises/${exercise.slug}',
                                    extra: exercise,
                                  ),
                                );
                              },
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

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({
    required this.exercisesAsync,
    required this.filters,
    required this.isCompact,
  });

  final AsyncValue<List<Exercise>> exercisesAsync;
  final ExerciseFiltersState filters;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = exercisesAsync.whenOrNull(
      data: (list) => applyExerciseFilters(list, filters).length,
    );

    return Wrap(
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
                AppStrings.catalogTitle,
                style: isCompact
                    ? theme.textTheme.headlineMedium
                    : theme.textTheme.displaySmall,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.catalogSubtitle,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: AppColors.brand.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              '$count ${AppStrings.exercisesCountSuffix}',
              style: AppTypography.mono.copyWith(
                color: AppColors.brand,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterToolbar extends ConsumerStatefulWidget {
  const _FilterToolbar({
    required this.searchController,
    required this.filters,
    required this.exercisesAsync,
    required this.isCompact,
    required this.screenWidth,
    required this.availableWidth,
    required this.tokens,
  });

  final TextEditingController searchController;
  final ExerciseFiltersState filters;
  final AsyncValue<List<Exercise>> exercisesAsync;
  final bool isCompact;
  final double screenWidth;
  final double availableWidth;
  final AppThemeTokens tokens;

  @override
  ConsumerState<_FilterToolbar> createState() => _FilterToolbarState();
}

class _FilterToolbarState extends ConsumerState<_FilterToolbar> {
  final _overlayController = OverlayPortalController();
  final _layerLink = LayerLink();
  bool _typeExpanded = false;
  bool _muscleExpanded = false;
  bool _equipmentExpanded = false;

  bool get _menuOpen => _overlayController.isShowing;

  void _toggleMenu() {
    setState(() {
      if (_overlayController.isShowing) {
        _overlayController.hide();
      } else {
        _overlayController.show();
      }
    });
  }

  void _closeMenu() {
    if (_overlayController.isShowing) {
      setState(() => _overlayController.hide());
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(exerciseFiltersProvider.notifier);
    final filters = widget.filters;
    final tokens = widget.tokens;

    final exercises = widget.exercisesAsync.value ?? const <Exercise>[];
    final typeOptions = exercises.map((e) => e.exerciseType).toSet().toList()
      ..sort();
    final muscleOptions = exercises.map((e) => e.muscleGroup).toSet().toList()
      ..sort();
    final equipmentOptions = exercises.map((e) => e.equipment).toSet().toList()
      ..sort();

    final searchField = Semantics(
      identifier: 'exercise-search-field',
      child: TextField(
        key: const Key('exercise_search_field'),
        controller: widget.searchController,
        onChanged: notifier.setSearch,
        decoration: InputDecoration(
          hintText: AppStrings.searchExercisesHint,
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: filters.search.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    widget.searchController.clear();
                    notifier.setSearch('');
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                )
              : null,
        ),
      ),
    );

    final filterButton = Semantics(
      identifier: 'filters-menu-button',
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: const Key('filters_menu_button'),
          onTap: _toggleMenu,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _menuOpen || filters.activeSelectionCount > 0
                  ? AppColors.brand.withValues(alpha: 0.14)
                  : tokens.card,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: _menuOpen || filters.activeSelectionCount > 0
                    ? AppColors.brand
                    : tokens.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: _menuOpen || filters.activeSelectionCount > 0
                      ? AppColors.brand
                      : AppColors.textPrimary,
                ),
                const SizedBox(width: 8),
                Text(
                  AppStrings.filtersButton,
                  style: AppTypography.label.copyWith(
                    color: _menuOpen || filters.activeSelectionCount > 0
                        ? AppColors.brand
                        : AppColors.textPrimary,
                  ),
                ),
                if (filters.activeSelectionCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      '${filters.activeSelectionCount}',
                      style: AppTypography.mono.copyWith(
                        fontSize: 11,
                        color: AppColors.onBrand,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _menuOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: _menuOpen || filters.activeSelectionCount > 0
                        ? AppColors.brand
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final panelWidth = filterPanelWidth(
      widget.screenWidth,
      widget.availableWidth,
    );
    final maxPanelHeight = MediaQuery.sizeOf(context).height * 0.62;

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeMenu,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 10),
              child: Material(
                type: MaterialType.transparency,
                child: SizedBox(
                  width: panelWidth,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxPanelHeight),
                    child: Container(
                      key: const Key('filters_dropdown_panel'),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.card,
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        border: Border.all(color: tokens.border),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.55),
                            blurRadius: 28,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _FilterAccordion(
                              sectionKey: const Key('filter_section_type'),
                              title: AppStrings.filterExerciseType,
                              icon: Icons.bolt_rounded,
                              accent: tokens.warning,
                              expanded: _typeExpanded,
                              onToggleExpand: () =>
                                  setState(() => _typeExpanded = !_typeExpanded),
                              options: typeOptions,
                              selectedValues: filters.exerciseTypes,
                              onToggleOption: notifier.toggleExerciseType,
                              optionKeyPrefix: 'type',
                              tokens: tokens,
                            ),
                            const SizedBox(height: 8),
                            _FilterAccordion(
                              sectionKey: const Key('filter_section_muscle'),
                              title: AppStrings.filterMuscleGroup,
                              icon: Icons.accessibility_new_rounded,
                              accent: AppColors.brand,
                              expanded: _muscleExpanded,
                              onToggleExpand: () => setState(
                                () => _muscleExpanded = !_muscleExpanded,
                              ),
                              options: muscleOptions,
                              selectedValues: filters.muscleGroups,
                              onToggleOption: notifier.toggleMuscleGroup,
                              optionKeyPrefix: 'muscle',
                              tokens: tokens,
                            ),
                            const SizedBox(height: 8),
                            _FilterAccordion(
                              sectionKey: const Key('filter_section_equipment'),
                              title: AppStrings.filterEquipment,
                              icon: Icons.fitness_center_rounded,
                              accent: tokens.info,
                              expanded: _equipmentExpanded,
                              onToggleExpand: () => setState(
                                () => _equipmentExpanded = !_equipmentExpanded,
                              ),
                              options: equipmentOptions,
                              selectedValues: filters.equipments,
                              onToggleOption: notifier.toggleEquipment,
                              optionKeyPrefix: 'equipment',
                              tokens: tokens,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Semantics(
                                identifier: 'clear-filters-button',
                                child: OutlinedButton.icon(
                                  key: const Key('clear_filters_button'),
                                  onPressed: filters.hasActiveFilters
                                      ? () {
                                          widget.searchController.clear();
                                          notifier.clearAll();
                                        }
                                      : null,
                                  icon: const Icon(
                                    Icons.filter_alt_off_rounded,
                                    size: 16,
                                  ),
                                  label: Text(AppStrings.clearFilters),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.brand,
                                    disabledForegroundColor:
                                        AppColors.textSecondary,
                                    side: BorderSide(
                                      color: filters.hasActiveFilters
                                          ? AppColors.brand
                                              .withValues(alpha: 0.6)
                                          : tokens.border,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.md),
                                    ),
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
              ),
            ),
          ],
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: widget.isCompact
            ? Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 10),
                  filterButton,
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: searchField,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  filterButton,
                ],
              ),
      ),
    );
  }
}

class _FilterAccordion extends StatelessWidget {
  const _FilterAccordion({
    required this.sectionKey,
    required this.title,
    required this.icon,
    required this.accent,
    required this.expanded,
    required this.onToggleExpand,
    required this.options,
    required this.selectedValues,
    required this.onToggleOption,
    required this.optionKeyPrefix,
    required this.tokens,
  });

  final Key sectionKey;
  final String title;
  final IconData icon;
  final Color accent;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final List<String> options;
  final Set<String> selectedValues;
  final ValueChanged<String> onToggleOption;
  final String optionKeyPrefix;
  final AppThemeTokens tokens;

  static String _formatLabel(String raw) {
    return raw
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: expanded || selectedValues.isNotEmpty
              ? accent.withValues(alpha: 0.5)
              : tokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              key: sectionKey,
              onTap: onToggleExpand,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.label.copyWith(fontSize: 14),
                      ),
                    ),
                    if (selectedValues.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          '${selectedValues.length}',
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: options.map((value) {
                  final selected = selectedValues.contains(value);
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      key: Key('filter_option_${optionKeyPrefix}_$value'),
                      onTap: () => onToggleOption(value),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.16)
                              : tokens.card,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: selected ? accent : tokens.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              selected
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: 16,
                              color:
                                  selected ? accent : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatLabel(value),
                              style: AppTypography.label.copyWith(
                                fontSize: 12,
                                color: selected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatefulWidget {
  const _ExerciseCard({
    required this.exercise,
    required this.tokens,
    required this.onTap,
  });

  final Exercise exercise;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<_ExerciseCard> {
  bool _hovered = false;
  bool _playingPreview = false;
  int _previewCycleId = 0;
  Timer? _previewTimer;

  void _onHoverEnter() {
    _previewTimer?.cancel();
    final hasGif = widget.exercise.animationUrl != null &&
        widget.exercise.animationUrl!.isNotEmpty;
    setState(() {
      _hovered = true;
      if (hasGif) {
        _playingPreview = true;
        _previewCycleId++;
      }
    });
    if (hasGif) {
      // Stop animated preview cleanly after 3 full GIF loops while keeping hover state.
      _previewTimer = Timer(_kHoverGifThreeLoops, () {
        if (!mounted) return;
        setState(() => _playingPreview = false);
      });
    }
  }

  void _onHoverExit() {
    _previewTimer?.cancel();
    _previewTimer = null;
    setState(() {
      _hovered = false;
      _playingPreview = false;
    });
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final tokens = widget.tokens;
    final badgeColor = exercise.isCompound ? AppColors.brand : tokens.info;
    final thumbUrl = exercise.thumbnailUrl;
    final gifUrl = exercise.animationUrl;

    return Semantics(
      identifier: 'exercise-card-${exercise.slug}',
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _onHoverEnter(),
        onExit: (_) => _onHoverExit(),
        child: GestureDetector(
          key: Key('exercise_card_${exercise.slug}'),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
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
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRect(
                        child: ColoredBox(
                          color: AppColors.surface,
                          child: AnimatedScale(
                            scale: _hovered ? 1.07 : 1.0,
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (thumbUrl != null)
                                  Image.network(
                                    thumbUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) =>
                                        const _MediaFallbackIcon(),
                                    loadingBuilder:
                                        (context, child, progress) {
                                      if (progress == null) return child;
                                      return const Center(
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.brand,
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                else
                                  const _MediaFallbackIcon(),
                                if (_playingPreview &&
                                    gifUrl != null &&
                                    gifUrl.isNotEmpty)
                                  Image.network(
                                    gifUrl,
                                    key: ValueKey(
                                      'gif_${exercise.slug}_$_previewCycleId',
                                    ),
                                    fit: BoxFit.contain,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            exercise.exerciseTypeLabel.toUpperCase(),
                            style: AppTypography.mono.copyWith(
                              fontSize: 10,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          fontSize: 15,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.brand,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              exercise.muscleGroupLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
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

class _MediaFallbackIcon extends StatelessWidget {
  const _MediaFallbackIcon();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.fitness_center_rounded,
        size: 36,
        color: AppColors.border,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onClear, required this.tokens});

  final VoidCallback onClear;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 42,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.noExercisesFound,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: onClear,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brand,
                side: BorderSide(color: tokens.border),
              ),
              child: Text(AppStrings.clearFilters),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.tokens,
  });

  final String message;
  final VoidCallback onRetry;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: tokens.card,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: AppColors.error,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.catalogLoadError,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: onRetry,
                  child: Text(AppStrings.retryButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
