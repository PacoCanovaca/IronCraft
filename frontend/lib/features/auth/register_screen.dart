import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/auth/widgets/auth_shell.dart';
import 'package:material_ui/material_ui.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _rememberMe = true;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) return AppStrings.passwordRequired;
    if (value != _passwordController.text) return AppStrings.passwordMismatch;
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).register(
          fullName: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);

    return AuthShell(
      title: AppStrings.registerTitle,
      subtitle: AppStrings.registerSubtitle,
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            AppStrings.haveAccountPrompt,
            style: theme.textTheme.bodyMedium,
          ),
          Semantics(
            identifier: 'go-to-login-button',
            child: TextButton(
              key: const Key('go_to_login_button'),
              onPressed: authState.isSubmitting
                  ? null
                  : () {
                      ref.read(authProvider.notifier).clearError();
                      context.go('/login');
                    },
              child: const Text(AppStrings.signInLink),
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
                identifier: 'register-name-field',
                child: TextFormField(
                  key: const Key('register_name_field'),
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  validator: AuthValidators.fullName,
                  onChanged: (_) => ref.read(authProvider.notifier).clearError(),
                  decoration: const InputDecoration(
                    labelText: AppStrings.fullNameLabel,
                    hintText: AppStrings.fullNameHint,
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                identifier: 'register-email-field',
                child: TextFormField(
                  key: const Key('register_email_field'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: AuthValidators.email,
                  onChanged: (_) => ref.read(authProvider.notifier).clearError(),
                  decoration: const InputDecoration(
                    labelText: AppStrings.emailLabel,
                    hintText: AppStrings.emailHint,
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                identifier: 'register-password-field',
                child: TextFormField(
                  key: const Key('register_password_field'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: AuthValidators.registerPassword,
                  onChanged: (_) => ref.read(authProvider.notifier).clearError(),
                  decoration: InputDecoration(
                    labelText: AppStrings.passwordLabel,
                    hintText: AppStrings.passwordHint,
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
              const SizedBox(height: AppSpacing.md),
              Semantics(
                identifier: 'register-confirm-password-field',
                child: TextFormField(
                  key: const Key('register_confirm_password_field'),
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  validator: _validateConfirmPassword,
                  onChanged: (_) => ref.read(authProvider.notifier).clearError(),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: AppStrings.confirmPasswordLabel,
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                    suffixIcon: IconButton(
                      tooltip: _obscureConfirm
                          ? AppStrings.showPasswordTooltip
                          : AppStrings.hidePasswordTooltip,
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                identifier: 'register-remember-me',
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
                          key: const Key('register_remember_me'),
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
                identifier: 'register-submit-button',
                child: ElevatedButton(
                  key: const Key('register_submit_button'),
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
                      : const Text(AppStrings.registerButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
