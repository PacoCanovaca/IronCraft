import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/config/app_config.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/health/health_provider.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final authState = ref.watch(authProvider);
    final healthAsync = ref.watch(healthProvider);
    final user = authState.user;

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
                  if (user != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: tokens.card,
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        border: Border.all(color: tokens.border),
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
                                user.fullName ?? user.email,
                                style: theme.textTheme.titleMedium,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.info.withValues(alpha: 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(color: tokens.info),
                                ),
                                child: Text(
                                  '${AppStrings.roleLabel}: ${user.role.toUpperCase()}',
                                  style: AppTypography.mono.copyWith(
                                    color: tokens.info,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${AppStrings.signedInAs} ${user.email}',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Semantics(
                            identifier: 'sign-out-button',
                            child: OutlinedButton.icon(
                              key: const Key('sign_out_button'),
                              onPressed: () =>
                                  ref.read(authProvider.notifier).logout(),
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: Text(AppStrings.signOutButton),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: BorderSide(color: tokens.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: tokens.card,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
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
                            _StatusBadge(healthAsync: healthAsync),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          AppConfig.apiBaseUrl,
                          style: AppTypography.mono.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(
                          width: double.infinity,
                          child: Semantics(
                            identifier: 'refresh-health-button',
                            child: ElevatedButton(
                              key: const Key('refresh_health_button'),
                              onPressed: () => ref.invalidate(healthProvider),
                              child: Text(AppStrings.checkApiButton),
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
  const _StatusBadge({required this.healthAsync});

  final AsyncValue<HealthStatus> healthAsync;

  @override
  Widget build(BuildContext context) {
    final (label, color) = healthAsync.when(
      data: (health) => (
        '${AppStrings.apiStatusOnline} (${health.environment})',
        AppColors.brand,
      ),
      loading: () => (AppStrings.apiStatusChecking, AppColors.textSecondary),
      error: (_, _) => (AppStrings.apiStatusOffline, AppColors.error),
    );

    return Semantics(
      identifier: 'api-status-badge',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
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
