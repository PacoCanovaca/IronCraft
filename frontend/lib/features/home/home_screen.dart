import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/config/app_config.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/health/health_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final healthAsync = ref.watch(healthProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(tokens.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    identifier: 'app-title',
                    header: true,
                    child: Text(
                      AppStrings.appTitle,
                      style: theme.textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    AppStrings.tagline,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.surfaceBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            Text(
                              AppStrings.apiStatusLabel,
                              style: theme.textTheme.titleMedium,
                            ),
                            _StatusBadge(healthAsync: healthAsync, tokens: tokens),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          AppConfig.apiBaseUrl,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(
                          width: double.infinity,
                          child: Semantics(
                            identifier: 'refresh-health-button',
                            label: AppStrings.checkApiButton,
                            button: true,
                            child: ElevatedButton(
                              key: const Key('refresh_health_button'),
                              onPressed: () => ref.invalidate(healthProvider),
                              child: const Text(AppStrings.checkApiButton),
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
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.healthAsync, required this.tokens});

  final AsyncValue<HealthStatus> healthAsync;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final (label, color) = healthAsync.when(
      data: (health) => (
        '${AppStrings.apiStatusOnline} (${health.environment})',
        tokens.success,
      ),
      loading: () => (AppStrings.apiStatusChecking, AppColors.textSecondary),
      error: (_, _) => (AppStrings.apiStatusOffline, AppColors.error),
    );

    return Semantics(
      identifier: 'api-status-badge',
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: AppTypography.label.copyWith(color: color),
        ),
      ),
    );
  }
}
