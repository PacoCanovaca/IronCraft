import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/trainer/trainer_models.dart';
import 'package:ironcraft/features/trainer/trainer_provider.dart';
import 'package:material_ui/material_ui.dart';

class ActiveSessionLaunchArgs {
  const ActiveSessionLaunchArgs({
    this.routine,
    this.sessionMode = 'normal',
    this.clientId,
    this.clientName,
    this.groupId,
    this.groupName,
  });

  final RoutineModel? routine;
  final String sessionMode;
  final String? clientId;
  final String? clientName;
  final String? groupId;
  final String? groupName;
}

/// Launches a routine directly in Normal mode for standard users,
/// or opens the 3-mode selector modal for trainers and admins.
Future<void> launchWorkoutForRoutine(
  BuildContext context,
  WidgetRef ref,
  RoutineModel routine,
) async {
  final role = ref.read(authProvider).user?.role ?? 'user';
  if (role != 'trainer' && role != 'admin') {
    context.go(
      '/sessions/active/${routine.id}',
      extra: ActiveSessionLaunchArgs(routine: routine),
    );
    return;
  }

  final tokens =
      Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
  final selection = await showDialog<ActiveSessionLaunchArgs>(
    context: context,
    builder: (_) => StartWorkoutModeDialog(routine: routine, tokens: tokens),
  );
  if (selection == null || !context.mounted) return;

  if (selection.sessionMode == 'group_training') {
    context.go('/sessions/tv/${routine.id}', extra: selection);
  } else {
    context.go('/sessions/active/${routine.id}', extra: selection);
  }
}

class StartWorkoutModeDialog extends ConsumerStatefulWidget {
  const StartWorkoutModeDialog({
    super.key,
    required this.routine,
    required this.tokens,
  });

  final RoutineModel routine;
  final AppThemeTokens tokens;

  @override
  ConsumerState<StartWorkoutModeDialog> createState() =>
      _StartWorkoutModeDialogState();
}

class _StartWorkoutModeDialogState
    extends ConsumerState<StartWorkoutModeDialog> {
  String _mode = 'normal';
  String? _selectedClientId;
  String? _selectedGroupId;

  bool _canConfirm(List<ClientModel> clients, List<ClientGroupModel> groups) {
    if (_mode == 'personal_training') {
      return _selectedClientId != null &&
          clients.any((c) => c.id == _selectedClientId);
    }
    if (_mode == 'group_training') {
      return _selectedGroupId != null &&
          groups.any((g) => g.id == _selectedGroupId);
    }
    return true;
  }

  void _confirm(List<ClientModel> clients, List<ClientGroupModel> groups) {
    if (!_canConfirm(clients, groups)) return;
    if (_mode == 'personal_training') {
      final client = clients.firstWhere((c) => c.id == _selectedClientId);
      Navigator.of(context).pop(
        ActiveSessionLaunchArgs(
          routine: widget.routine,
          sessionMode: 'personal_training',
          clientId: client.id,
          clientName: client.name,
        ),
      );
      return;
    }
    if (_mode == 'group_training') {
      final group = groups.firstWhere((g) => g.id == _selectedGroupId);
      Navigator.of(context).pop(
        ActiveSessionLaunchArgs(
          routine: widget.routine,
          sessionMode: 'group_training',
          groupId: group.id,
          groupName: group.name,
        ),
      );
      return;
    }
    Navigator.of(context).pop(
      ActiveSessionLaunchArgs(
        routine: widget.routine,
        sessionMode: 'normal',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final clientsAsync = ref.watch(clientsProvider);
    final groupsAsync = ref.watch(clientGroupsProvider);
    final clients = clientsAsync.value ?? const <ClientModel>[];
    final groups = groupsAsync.value ?? const <ClientGroupModel>[];

    if (_selectedClientId == null && clients.isNotEmpty) {
      _selectedClientId = clients.first.id;
    }
    if (_selectedGroupId == null && groups.isNotEmpty) {
      _selectedGroupId = groups.first.id;
    }

    final canStart = _canConfirm(clients, groups);

    return AlertDialog(
      key: const Key('start_workout_mode_dialog'),
      backgroundColor: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border),
      ),
      title: Text(AppStrings.chooseSessionModeTitle, style: AppTypography.title),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ModeOptionCard(
                optionKey: const Key('mode_option_normal'),
                title: AppStrings.modeNormalTitle,
                description: AppStrings.modeNormalDesc,
                icon: Icons.person_outline_rounded,
                accent: AppColors.brand,
                selected: _mode == 'normal',
                tokens: tokens,
                onTap: () => setState(() => _mode = 'normal'),
              ),
              const SizedBox(height: 10),
              _ModeOptionCard(
                optionKey: const Key('mode_option_personal_training'),
                title: AppStrings.modePersonalTitle,
                description: AppStrings.modePersonalDesc,
                icon: Icons.assignment_ind_outlined,
                accent: tokens.info,
                selected: _mode == 'personal_training',
                tokens: tokens,
                onTap: () => setState(() => _mode = 'personal_training'),
              ),
              if (_mode == 'personal_training') ...[
                const SizedBox(height: 10),
                if (clients.isEmpty)
                  Text(
                    AppStrings.noClientsAvailableHint,
                    style: AppTypography.body.copyWith(
                      fontSize: 12,
                      color: tokens.warning,
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: const Key('mode_client_dropdown'),
                    initialValue: _selectedClientId,
                    dropdownColor: tokens.card,
                    decoration: const InputDecoration(
                      labelText: AppStrings.selectClientLabel,
                    ),
                    items: [
                      for (final c in clients)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setState(() => _selectedClientId = v),
                  ),
              ],
              const SizedBox(height: 10),
              _ModeOptionCard(
                optionKey: const Key('mode_option_group_training'),
                title: AppStrings.modeGroupTitle,
                description: AppStrings.modeGroupDesc,
                icon: Icons.tv_rounded,
                accent: tokens.warning,
                selected: _mode == 'group_training',
                tokens: tokens,
                onTap: () => setState(() => _mode = 'group_training'),
              ),
              if (_mode == 'group_training') ...[
                const SizedBox(height: 10),
                if (groups.isEmpty)
                  Text(
                    AppStrings.noGroupsAvailableHint,
                    style: AppTypography.body.copyWith(
                      fontSize: 12,
                      color: tokens.warning,
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: const Key('mode_group_dropdown'),
                    initialValue: _selectedGroupId,
                    dropdownColor: tokens.card,
                    decoration: const InputDecoration(
                      labelText: AppStrings.selectGroupLabel,
                    ),
                    items: [
                      for (final g in groups)
                        DropdownMenuItem(value: g.id, child: Text(g.name)),
                    ],
                    onChanged: (v) => setState(() => _selectedGroupId = v),
                  ),
              ],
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
        ElevatedButton.icon(
          key: const Key('confirm_start_mode_button'),
          onPressed: canStart ? () => _confirm(clients, groups) : null,
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text(AppStrings.launchSessionButton),
          style: ElevatedButton.styleFrom(minimumSize: const Size(130, 42)),
        ),
      ],
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.optionKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final Key optionKey;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final bool selected;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: optionKey,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.12)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected ? accent : tokens.border,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.title.copyWith(
                        fontSize: 15,
                        color: selected ? accent : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: AppTypography.body.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
