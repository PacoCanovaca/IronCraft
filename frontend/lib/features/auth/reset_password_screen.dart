import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/auth/auth_repository.dart';
import 'package:ironcraft/features/auth/widgets/auth_shell.dart';
import 'package:material_ui/material_ui.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.token});

  final String? token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  bool _completed = false;
  String? _errorMessage;

  bool get _hasValidToken =>
      widget.token != null && widget.token!.trim().isNotEmpty;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validateConfirm(String? value) {
    if (value == null || value.isEmpty) return AppStrings.passwordRequired;
    if (value != _passwordController.text) return AppStrings.passwordMismatch;
    return null;
  }

  Future<void> _submit() async {
    if (!_hasValidToken || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authRepositoryProvider).resetPassword(
            token: widget.token!.trim(),
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _completed = true;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = AppStrings.unexpectedError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    return AuthShell(
      title: _completed
          ? AppStrings.passwordUpdatedTitle
          : AppStrings.resetPasswordTitle,
      subtitle: _completed
          ? AppStrings.passwordUpdatedBody
          : AppStrings.resetPasswordSubtitle,
      footer: Center(
        child: Semantics(
          identifier: 'reset-back-to-login-button',
          child: TextButton.icon(
            key: const Key('reset_back_to_login_button'),
            onPressed: _isSubmitting ? null : () => context.go('/login'),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(AppStrings.backToSignInLink),
          ),
        ),
      ),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_completed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.brand.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.brand,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(AppStrings.passwordUpdatedTitle),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            identifier: 'reset-go-to-signin-button',
            child: ElevatedButton(
              key: const Key('reset_go_to_signin_button'),
              onPressed: () => context.go('/login'),
              child: Text(AppStrings.signInLink),
            ),
          ),
        ],
      );
    }

    if (!_hasValidToken) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthErrorBanner(message: AppStrings.invalidResetLinkError),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            identifier: 'request-new-link-button',
            child: ElevatedButton(
              key: const Key('request_new_link_button'),
              onPressed: () => context.go('/forgot-password'),
              child: Text(AppStrings.requestNewLinkButton),
            ),
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null) ...[
              AuthErrorBanner(message: _errorMessage!),
              const SizedBox(height: AppSpacing.md),
            ],
            Semantics(
              identifier: 'reset-new-password-field',
              child: TextFormField(
                key: const Key('reset_new_password_field'),
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: AuthValidators.registerPassword,
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: AppStrings.newPasswordLabel,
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
              identifier: 'reset-confirm-password-field',
              child: TextFormField(
                key: const Key('reset_confirm_password_field'),
                controller: _confirmController,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                validator: _validateConfirm,
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: AppStrings.confirmNewPasswordLabel,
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
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              identifier: 'reset-submit-button',
              child: ElevatedButton(
                key: const Key('reset_submit_button'),
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.onBrand,
                        ),
                      )
                    : Text(AppStrings.updatePasswordButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
