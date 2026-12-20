import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/exercises/exercise_provider.dart';
import 'package:material_ui/material_ui.dart';

class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.slug,
    this.initialExercise,
  });

  final String slug;
  final Exercise? initialExercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final exercisesAsync = ref.watch(exercisesProvider);

    Exercise? resolved = initialExercise;
    if (resolved == null) {
      exercisesAsync.whenData((items) {
        for (final item in items) {
          if (item.slug == slug) {
            resolved = item;
            break;
          }
        }
      });
    }

    return AppNavShell(
      activeSection: NavSection.exercises,
      child: resolved != null
          ? _ExerciseDetailContent(
              exercise: resolved!,
              tokens: tokens,
              onBack: () => context.go('/exercises'),
            )
          : exercisesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.brand,
                ),
              ),
              error: (err, _) => Center(
                child: Text(
                  err.toString(),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              data: (_) => _NotFoundView(
                onBack: () => context.go('/exercises'),
                tokens: tokens,
              ),
            ),
    );
  }
}

class _ExerciseDetailContent extends StatelessWidget {
  const _ExerciseDetailContent({
    required this.exercise,
    required this.tokens,
    required this.onBack,
  });

  final Exercise exercise;
  final AppThemeTokens tokens;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 32.0;

        final mediaStage = _AnimationStage(
          exercise: exercise,
          tokens: tokens,
        );
        final infoColumn = _InfoColumn(
          exercise: exercise,
          tokens: tokens,
        );

        final screenWidth = MediaQuery.sizeOf(context).width;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isWide ? 28 : 16,
            horizontalPadding,
            screenWidth < 500 ? 104 : (isWide ? 28 : 24),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    identifier: 'back-to-catalog-button',
                    child: TextButton.icon(
                      key: const Key('back_to_catalog_button'),
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(AppStrings.backToCatalog),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: mediaStage),
                        const SizedBox(width: 36),
                        Expanded(flex: 6, child: infoColumn),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        mediaStage,
                        const SizedBox(height: AppSpacing.lg),
                        infoColumn,
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnimationStage extends StatelessWidget {
  const _AnimationStage({
    required this.exercise,
    required this.tokens,
  });

  final Exercise exercise;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final gifUrl = exercise.animationUrl;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 1,
        child: (gifUrl != null && gifUrl.isNotEmpty)
            ? Image.network(
                gifUrl,
                key: const Key('exercise_detail_gif'),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.fitness_center_rounded,
                    size: 56,
                    color: AppColors.border,
                  ),
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
                },
              )
            : const Center(
                child: Icon(
                  Icons.fitness_center_rounded,
                  size: 56,
                  color: AppColors.border,
                ),
              ),
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  const _InfoColumn({
    required this.exercise,
    required this.tokens,
  });

  final Exercise exercise;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typeColor = exercise.isCompound ? AppColors.brand : tokens.info;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MetaChip(
              label: exercise.muscleGroupLabel.toUpperCase(),
              color: AppColors.brand,
            ),
            _MetaChip(
              label: exercise.exerciseTypeLabel.toUpperCase(),
              color: typeColor,
            ),
            _MetaChip(
              label: exercise.equipmentLabel.toUpperCase(),
              color: tokens.warning,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(
            exercise.displayName,
            style: theme.textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: tokens.card,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.overviewLabel,
                style: AppTypography.mono.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                (exercise.displayDescription != null &&
                        exercise.displayDescription!.trim().isNotEmpty)
                    ? exercise.displayDescription!
                    : AppStrings.noDescriptionAvailable,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = constraints.maxWidth >= 460
                ? (constraints.maxWidth - 24) / 3
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _SpecTile(
                  width: tileWidth,
                  icon: Icons.accessibility_new_rounded,
                  label: AppStrings.primaryMuscleLabel,
                  value: exercise.muscleGroupLabel,
                  accent: AppColors.brand,
                  tokens: tokens,
                ),
                _SpecTile(
                  width: tileWidth,
                  icon: Icons.fitness_center_rounded,
                  label: AppStrings.equipmentLabel,
                  value: exercise.equipmentLabel,
                  accent: tokens.info,
                  tokens: tokens,
                ),
                _SpecTile(
                  width: tileWidth,
                  icon: Icons.bolt_rounded,
                  label: AppStrings.movementTypeLabel,
                  value: exercise.exerciseTypeLabel,
                  accent: tokens.warning,
                  tokens: tokens,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: AppTypography.mono.copyWith(fontSize: 11, color: color),
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.tokens,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tokens.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 20),
            const SizedBox(height: 10),
            Text(
              label,
              style: AppTypography.body.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTypography.title.copyWith(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundView extends StatelessWidget {
  const _NotFoundView({required this.onBack, required this.tokens});

  final VoidCallback onBack;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: tokens.card,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(color: tokens.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 40,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.exerciseNotFoundTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.exerciseNotFoundBody,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: onBack,
                  child: Text(AppStrings.backToCatalog),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
