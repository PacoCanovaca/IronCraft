import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/auth/auth_models.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _initializedUser = false;
  bool _savingProfile = false;
  String? _profileError;
  String? _profileSuccess;

  bool _changingPassword = false;
  String? _passwordError;
  String? _passwordSuccess;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _loggingOut = false;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _syncInitialUser(AuthUser? user) {
    if (_initializedUser || user == null) return;
    _initializedUser = true;
    _nameController.text = user.fullName ?? '';
    _emailController.text = user.email;
  }

  String _initials(AuthUser user) {
    final name = user.fullName?.trim() ?? '';
    if (name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    final local = user.email.split('@').first;
    return local.substring(0, local.length >= 2 ? 2 : 1).toUpperCase();
  }

  Color _roleAccent(String role, AppThemeTokens tokens) {
    return switch (role.toLowerCase()) {
      'admin' => tokens.warning,
      'trainer' => tokens.info,
      _ => AppColors.brand,
    };
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate() || _savingProfile) return;
    setState(() {
      _savingProfile = true;
      _profileError = null;
      _profileSuccess = null;
    });

    final error = await ref.read(authProvider.notifier).updateProfile(
          fullName: _nameController.text,
          email: _emailController.text,
        );
    if (!mounted) return;
    setState(() {
      _savingProfile = false;
      if (error != null) {
        _profileError = error;
      } else {
        _profileSuccess = AppStrings.profileUpdatedMessage;
      }
    });
  }

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate() || _changingPassword) return;
    setState(() {
      _changingPassword = true;
      _passwordError = null;
      _passwordSuccess = null;
    });

    final error = await ref.read(authProvider.notifier).changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );
    if (!mounted) return;
    setState(() {
      _changingPassword = false;
      if (error != null) {
        _passwordError = error;
      } else {
        _passwordSuccess = AppStrings.passwordChangedMessage;
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    });
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    await ref.read(authProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final user = ref.watch(authProvider).user;
    _syncInitialUser(user);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    return AppNavShell(
      activeSection: NavSection.profile,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          isCompact ? 20 : 28,
          horizontalPadding,
          screenWidth < 500 ? 104 : 40,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    AppStrings.profileTitle,
                    style: isCompact
                        ? theme.textTheme.headlineMedium
                        : theme.textTheme.displaySmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.profileSubtitle,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),

                // Block 1: Header (Avatar initials, email, role badge)
                if (user != null) _buildHeaderCard(user, tokens),
                const SizedBox(height: AppSpacing.lg),

                // Block 2: Account Details edit form
                _buildAccountDetailsCard(tokens),
                const SizedBox(height: AppSpacing.lg),

                // Block 3: Security & Session (Change Password + Log out)
                _buildSecurityCard(tokens),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(AuthUser user, AppThemeTokens tokens) {
    final roleAccent = _roleAccent(user.role, tokens);
    final displayName = (user.fullName != null && user.fullName!.trim().isNotEmpty)
        ? user.fullName!.trim()
        : user.email;

    return Container(
      key: const Key('profile_header_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.brand.withValues(alpha: 0.55),
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(user),
              key: const Key('profile_initials_avatar'),
              style: AppTypography.title.copyWith(
                fontSize: 21,
                color: AppColors.brand,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      displayName,
                      style: AppTypography.title.copyWith(fontSize: 20),
                    ),
                    Container(
                      key: const Key('profile_role_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: roleAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: roleAccent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        user.role.toUpperCase(),
                        style: AppTypography.mono.copyWith(
                          fontSize: 10,
                          color: roleAccent,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  key: const Key('profile_header_email'),
                  style: AppTypography.body.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountDetailsCard(AppThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Form(
        key: _profileFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.accountDetailsSectionTitle,
              style: AppTypography.title.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('profile_name_field'),
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: AppStrings.fullNameLabel,
                hintText: AppStrings.fullNameHint,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('profile_email_field'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                final v = val?.trim() ?? '';
                if (v.isEmpty) return AppStrings.emailRequired;
                if (!_emailRegex.hasMatch(v)) return AppStrings.emailInvalid;
                return null;
              },
              decoration: InputDecoration(
                labelText: AppStrings.emailLabel,
                hintText: AppStrings.emailHint,
              ),
            ),
            if (_profileError != null) ...[
              const SizedBox(height: 12),
              _FeedbackBanner(message: _profileError!, isError: true),
            ] else if (_profileSuccess != null) ...[
              const SizedBox(height: 12),
              _FeedbackBanner(message: _profileSuccess!, isError: false),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: Semantics(
                identifier: 'profile-save-button',
                child: ElevatedButton(
                  key: const Key('profile_save_button'),
                  onPressed: _savingProfile ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(140, 44),
                  ),
                  child: _savingProfile
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onBrand,
                          ),
                        )
                      : Text(AppStrings.saveProfileButton),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard(AppThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.securitySectionTitle,
            style: AppTypography.title.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 16),
          Form(
            key: _passwordFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('profile_current_password_field'),
                  controller: _currentPasswordController,
                  obscureText: _obscureCurrent,
                  validator: (val) => (val == null || val.isEmpty)
                      ? AppStrings.currentPasswordRequired
                      : null,
                  decoration: InputDecoration(
                    labelText: AppStrings.currentPasswordLabel,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                      icon: Icon(
                        _obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('profile_new_password_field'),
                  controller: _newPasswordController,
                  obscureText: _obscureNew,
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return AppStrings.passwordRequired;
                    }
                    if (val.length < 8) return AppStrings.passwordMinLength;
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: AppStrings.newPasswordLabel,
                    hintText: AppStrings.passwordHint,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('profile_confirm_password_field'),
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirm,
                  validator: (val) {
                    if (val != _newPasswordController.text) {
                      return AppStrings.passwordMismatch;
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: AppStrings.confirmNewPasswordLabel,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                if (_passwordError != null) ...[
                  const SizedBox(height: 12),
                  _FeedbackBanner(message: _passwordError!, isError: true),
                ] else if (_passwordSuccess != null) ...[
                  const SizedBox(height: 12),
                  _FeedbackBanner(message: _passwordSuccess!, isError: false),
                ],
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Semantics(
                    identifier: 'profile-change-password-button',
                    child: OutlinedButton(
                      key: const Key('profile_change_password_button'),
                      onPressed: _changingPassword ? null : _changePassword,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brand,
                        side: BorderSide(
                          color: AppColors.brand.withValues(alpha: 0.6),
                        ),
                        minimumSize: const Size(160, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      child: _changingPassword
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brand,
                              ),
                            )
                          : Text(AppStrings.updatePasswordButton),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Divider(color: tokens.border, height: 1),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  AppStrings.logOutHint,
                  style: AppTypography.body.copyWith(fontSize: 13),
                ),
              ),
              Semantics(
                identifier: 'profile-logout-button',
                child: OutlinedButton.icon(
                  key: const Key('profile_logout_button'),
                  onPressed: _loggingOut ? null : _logout,
                  icon: _loggingOut
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.error,
                          ),
                        )
                      : const Icon(Icons.logout_rounded, size: 18),
                  label: Text(AppStrings.logOutButton),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.6),
                    ),
                    minimumSize: const Size(124, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.error : AppColors.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        message,
        style: AppTypography.label.copyWith(fontSize: 13, color: color),
      ),
    );
  }
}
