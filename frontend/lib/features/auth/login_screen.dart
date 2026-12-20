import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/auth/widgets/auth_shell.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = true;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);

    return AuthShell(
      title: AppStrings.loginTitle,
      subtitle: AppStrings.loginSubtitle,
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            AppStrings.noAccountPrompt,
            style: theme.textTheme.bodyMedium,
          ),
          Semantics(
            identifier: 'go-to-register-button',
            child: TextButton(
              key: const Key('go_to_register_button'),
              onPressed: authState.isSubmitting
                  ? null
                  : () {
                      ref.read(authProvider.notifier).clearError();
                      context.go('/register');
                    },
              child: Text(AppStrings.createAccountLink),
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (authState.errorMessage != null) ...[
                AuthErrorBanner(message: authState.errorMessage!),
                const SizedBox(height: AppSpacing.md),
              ],
              Semantics(
                identifier: 'login-email-field',
                child: TextFormField(
                  key: const Key('login_email_field'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: AuthValidators.email,
                  onChanged: (_) => ref.read(authProvider.notifier).clearError(),
                  decoration: InputDecoration(
                    labelText: AppStrings.emailLabel,
                    hintText: AppStrings.emailHint,
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                identifier: 'login-password-field',
                child: TextFormField(
                  key: const Key('login_password_field'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: AuthValidators.loginPassword,
                  onChanged: (_) => ref.read(authProvider.notifier).clearError(),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: AppStrings.passwordLabel,
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? AppStrings.showPasswordTooltip
                          : AppStrings.hidePasswordTooltip,
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  identifier: 'forgot-password-link',
                  child: TextButton(
                    key: const Key('forgot_password_link'),
                    onPressed: authState.isSubmitting
                        ? null
                        : () {
                            ref.read(authProvider.notifier).clearError();
                            context.go('/forgot-password');
                          },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xs,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(AppStrings.forgotPasswordLink),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                identifier: 'login-remember-me',
                child: InkWell(
                  onTap: authState.isSubmitting
                      ? null
                      : () => setState(() => _rememberMe = !_rememberMe),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Checkbox(
                          key: const Key('login_remember_me'),
                          value: _rememberMe,
                          onChanged: authState.isSubmitting
                              ? null
                              : (val) =>
                                  setState(() => _rememberMe = val ?? false),
                        ),
                        Expanded(
                          child: Text(
                            AppStrings.rememberMeLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                identifier: 'login-submit-button',
                child: ElevatedButton(
                  key: const Key('login_submit_button'),
                  onPressed: authState.isSubmitting ? null : _submit,
                  child: authState.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.onBrand,
                          ),
                        )
                      : Text(AppStrings.loginButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
