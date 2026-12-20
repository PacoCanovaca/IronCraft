import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/app_nav_shell.dart';
import 'package:ironcraft/features/sessions/sessions_screen.dart';
import 'package:ironcraft/features/sessions/workout_session_provider.dart';
import 'package:ironcraft/features/trainer/trainer_models.dart';
import 'package:ironcraft/features/trainer/trainer_provider.dart';
import 'package:ironcraft/features/trainer/trainer_repository.dart';
import 'package:material_ui/material_ui.dart';

class ClientsGroupsScreen extends ConsumerStatefulWidget {
  const ClientsGroupsScreen({super.key});

  @override
  ConsumerState<ClientsGroupsScreen> createState() =>
      _ClientsGroupsScreenState();
}

class _ClientsGroupsScreenState extends ConsumerState<ClientsGroupsScreen> {
  int _tabIndex = 0; // 0 = Clients, 1 = Groups
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openClientDialog({ClientModel? initial}) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final res = await showDialog<({String name, String? email, String? notes})>(
      context: context,
      builder: (_) => _ClientFormDialog(tokens: tokens, initial: initial),
    );
    if (res == null) return;
    final repo = ref.read(trainerRepositoryProvider);
    if (initial == null) {
      await repo.createClient(
        name: res.name,
        email: res.email,
        notes: res.notes,
      );
    } else {
      await repo.updateClient(
        initial.id,
        name: res.name,
        email: res.email,
        notes: res.notes,
      );
    }
    ref.invalidate(clientsProvider);
    ref.invalidate(clientGroupsProvider);
  }

  Future<void> _confirmDeleteClient(ClientModel client) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final ok = await _confirmDelete(
      tokens: tokens,
      title: AppStrings.deleteClientDialogTitle,
      name: client.name,
      body: AppStrings.deleteClientDialogBody,
    );
    if (ok == true) {
      await ref.read(trainerRepositoryProvider).deleteClient(client.id);
      ref.invalidate(clientsProvider);
      ref.invalidate(clientGroupsProvider);
    }
  }

  Future<void> _openGroupDialog({
    ClientGroupModel? initial,
    required List<ClientModel> allClients,
  }) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final res = await showDialog<
        ({String name, String? description, List<String> clientIds})>(
      context: context,
      builder: (_) => _GroupFormDialog(
        tokens: tokens,
        initial: initial,
        allClients: allClients,
      ),
    );
    if (res == null) return;
    final repo = ref.read(trainerRepositoryProvider);
    if (initial == null) {
      await repo.createGroup(
        name: res.name,
        description: res.description,
        clientIds: res.clientIds,
      );
    } else {
      await repo.updateGroup(
        initial.id,
        name: res.name,
        description: res.description,
        clientIds: res.clientIds,
      );
    }
    ref.invalidate(clientGroupsProvider);
  }

  Future<void> _confirmDeleteGroup(ClientGroupModel group) async {
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final ok = await _confirmDelete(
      tokens: tokens,
      title: AppStrings.deleteGroupDialogTitle,
      name: group.name,
      body: AppStrings.deleteGroupDialogBody,
    );
    if (ok == true) {
      await ref.read(trainerRepositoryProvider).deleteGroup(group.id);
      ref.invalidate(clientGroupsProvider);
    }
  }

  Future<bool?> _confirmDelete({
    required AppThemeTokens tokens,
    required String title,
    required String name,
    required String body,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: tokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border),
        ),
        title: Text(title, style: AppTypography.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: AppTypography.bodyPrimary),
            const SizedBox(height: 6),
            Text(body, style: AppTypography.body),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: Text(AppStrings.cancelButton),
          ),
          ElevatedButton(
            key: const Key('confirm_delete_trainer_entity_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textPrimary,
              minimumSize: const Size(96, 42),
            ),
            child: Text(AppStrings.deleteButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final clientsAsync = ref.watch(clientsProvider);
    final groupsAsync = ref.watch(clientGroupsProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    return AppNavShell(
      activeSection: NavSection.clients,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          isCompact ? 20 : 28,
          horizontalPadding,
          screenWidth < 500 ? 104 : 40,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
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
                            AppStrings.clientsGroupsTitle,
                            style: isCompact
                                ? theme.textTheme.headlineMedium
                                : theme.textTheme.displaySmall,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          AppStrings.clientsGroupsSubtitle,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      key: Key(
                        _tabIndex == 0
                            ? 'new_client_button'
                            : 'new_group_button',
                      ),
                      onPressed: () {
                        if (_tabIndex == 0) {
                          _openClientDialog();
                        } else {
                          _openGroupDialog(
                            allClients: clientsAsync.value ?? const [],
                          );
                        }
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        _tabIndex == 0
                            ? AppStrings.newClientButton
                            : AppStrings.newGroupButton,
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Tabs + Search bar
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tokens.card,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _TabPill(
                            tabKey: const Key('tab_clients'),
                            label: AppStrings.clientsTabLabel,
                            selected: _tabIndex == 0,
                            onTap: () => setState(() => _tabIndex = 0),
                          ),
                          const SizedBox(width: 4),
                          _TabPill(
                            tabKey: const Key('tab_groups'),
                            label: AppStrings.groupsTabLabel,
                            selected: _tabIndex == 1,
                            onTap: () => setState(() => _tabIndex = 1),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: isCompact ? double.infinity : 300,
                      child: TextField(
                        key: const Key('clients_search_field'),
                        controller: _searchController,
                        onChanged: (val) =>
                            setState(() => _query = val.trim().toLowerCase()),
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.search_rounded, size: 18),
                          hintText: AppStrings.searchClientsHint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                if (_tabIndex == 0)
                  _buildClientsTab(clientsAsync, tokens)
                else
                  _buildGroupsTab(
                    groupsAsync,
                    clientsAsync.value ?? const [],
                    tokens,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClientsTab(
    AsyncValue<List<ClientModel>> clientsAsync,
    AppThemeTokens tokens,
  ) {
    return clientsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      ),
      error: (_, _) => Center(
        child: ElevatedButton(
          onPressed: () => ref.invalidate(clientsProvider),
          child: Text(AppStrings.retryButton),
        ),
      ),
      data: (clients) {
        final filtered = clients.where((c) {
          if (_query.isEmpty) return true;
          return c.name.toLowerCase().contains(_query) ||
              (c.email?.toLowerCase().contains(_query) ?? false) ||
              (c.notes?.toLowerCase().contains(_query) ?? false);
        }).toList();

        if (filtered.isEmpty) {
          return _EmptyBox(
            icon: Icons.person_outline_rounded,
            title: AppStrings.noClientsYet,
            subtitle: AppStrings.noClientsHint,
            tokens: tokens,
          );
        }

        return Column(
          key: const Key('clients_list'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < filtered.length; i++) ...[
              _EntityCard(
                cardKey: Key('client_card_${filtered[i].id}'),
                title: filtered[i].name,
                subtitle: filtered[i].email,
                notes: filtered[i].notes,
                badgeLabel: 'CLIENT',
                badgeColor: tokens.info,
                tokens: tokens,
                onTap: () => context.go(
                  '/clients/${filtered[i].id}',
                  extra: filtered[i],
                ),
                onEdit: () => _openClientDialog(initial: filtered[i]),
                onDelete: () => _confirmDeleteClient(filtered[i]),
              ),
              if (i < filtered.length - 1) const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }

  Widget _buildGroupsTab(
    AsyncValue<List<ClientGroupModel>> groupsAsync,
    List<ClientModel> allClients,
    AppThemeTokens tokens,
  ) {
    return groupsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      ),
      error: (_, _) => Center(
        child: ElevatedButton(
          onPressed: () => ref.invalidate(clientGroupsProvider),
          child: Text(AppStrings.retryButton),
        ),
      ),
      data: (groups) {
        final filtered = groups.where((g) {
          if (_query.isEmpty) return true;
          return g.name.toLowerCase().contains(_query) ||
              (g.description?.toLowerCase().contains(_query) ?? false);
        }).toList();

        if (filtered.isEmpty) {
          return _EmptyBox(
            icon: Icons.groups_outlined,
            title: AppStrings.noGroupsYet,
            subtitle: AppStrings.noGroupsHint,
            tokens: tokens,
          );
        }

        return Column(
          key: const Key('groups_list'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < filtered.length; i++) ...[
              _EntityCard(
                cardKey: Key('group_card_${filtered[i].id}'),
                title: filtered[i].name,
                subtitle: filtered[i].description,
                badgeLabel:
                    '${filtered[i].clients.length} ${AppStrings.membersLabel}',
                badgeColor: tokens.warning,
                tokens: tokens,
                onTap: () => context.go(
                  '/client-groups/${filtered[i].id}',
                  extra: filtered[i],
                ),
                onEdit: () => _openGroupDialog(
                  initial: filtered[i],
                  allClients: allClients,
                ),
                onDelete: () => _confirmDeleteGroup(filtered[i]),
              ),
              if (i < filtered.length - 1) const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class ClientOrGroupDetailScreen extends ConsumerStatefulWidget {
  const ClientOrGroupDetailScreen({
    super.key,
    required this.isGroup,
    required this.entityId,
    this.initialClient,
    this.initialGroup,
  });

  final bool isGroup;
  final String entityId;
  final ClientModel? initialClient;
  final ClientGroupModel? initialGroup;

  @override
  ConsumerState<ClientOrGroupDetailScreen> createState() =>
      _ClientOrGroupDetailScreenState();
}

class _ClientOrGroupDetailScreenState
    extends ConsumerState<ClientOrGroupDetailScreen> {
  final Set<String> _expandedSessionIds = <String>{};

  void _toggle(String id) {
    setState(() {
      if (!_expandedSessionIds.remove(id)) {
        _expandedSessionIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final sessionsAsync = ref.watch(workoutSessionsProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final horizontalPadding = isCompact ? 16.0 : 32.0;

    String title = widget.isGroup
        ? (AppStrings.isEs ? 'Grupo' : 'Group')
        : (AppStrings.isEs ? 'Cliente' : 'Client');
    String? subtitle;
    List<ClientModel> members = const [];

    if (widget.isGroup) {
      final group = widget.initialGroup ??
          ref
              .watch(clientGroupsProvider)
              .value
              ?.where((g) => g.id == widget.entityId)
              .firstOrNull;
      if (group != null) {
        title = group.name;
        subtitle = group.description;
        members = group.clients;
      }
    } else {
      final client = widget.initialClient ??
          ref
              .watch(clientsProvider)
              .value
              ?.where((c) => c.id == widget.entityId)
              .firstOrNull;
      if (client != null) {
        title = client.name;
        subtitle = [client.email, client.notes]
            .where((s) => s != null && s.trim().isNotEmpty)
            .join(' · ');
      }
    }

    return AppNavShell(
      activeSection: NavSection.clients,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          isCompact ? 16 : 28,
          horizontalPadding,
          screenWidth < 500 ? 104 : 40,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go('/clients'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(AppStrings.backToClients),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: isCompact
                      ? theme.textTheme.headlineMedium
                      : theme.textTheme.displaySmall,
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(subtitle, style: theme.textTheme.bodyMedium),
                ],
                if (widget.isGroup && members.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in members)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.card,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Text(
                            m.name,
                            style: AppTypography.label.copyWith(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  AppStrings.sessionHistoryTitle,
                  style: AppTypography.title.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 12),
                sessionsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  ),
                  error: (_, _) => Text(
                    AppStrings.sessionsLoadError,
                    style: theme.textTheme.bodyMedium,
                  ),
                  data: (all) {
                    final filtered = all.where((s) {
                      if (s.status != 'completed') return false;
                      return widget.isGroup
                          ? s.groupId == widget.entityId
                          : s.clientId == widget.entityId;
                    }).toList();

                    if (filtered.isEmpty) {
                      return _EmptyBox(
                        icon: Icons.history_rounded,
                        title: AppStrings.noSessionsYet,
                        subtitle: AppStrings.noSessionsHint,
                        tokens: tokens,
                      );
                    }
                    return Column(
                      key: const Key('entity_sessions_list'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < filtered.length; i++) ...[
                          SessionHistoryCard(
                            session: filtered[i],
                            tokens: tokens,
                            expanded:
                                _expandedSessionIds.contains(filtered[i].id),
                            onToggle: () => _toggle(filtered[i].id),
                          ),
                          if (i < filtered.length - 1)
                            const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.tabKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key tabKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: tabKey,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.brand : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: AppTypography.label.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.onBrand : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EntityCard extends StatelessWidget {
  const _EntityCard({
    required this.cardKey,
    required this.title,
    this.subtitle,
    this.notes,
    required this.badgeLabel,
    required this.badgeColor,
    required this.tokens,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Key cardKey;
  final String title;
  final String? subtitle;
  final String? notes;
  final String badgeLabel;
  final Color badgeColor;
  final AppThemeTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: tokens.card,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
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
                          title,
                          style: AppTypography.title.copyWith(fontSize: 17),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            badgeLabel,
                            style: AppTypography.mono.copyWith(
                              fontSize: 10,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: AppTypography.body.copyWith(fontSize: 13),
                      ),
                    ],
                    if (notes != null && notes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        notes!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tokens,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.textSecondary),
          const SizedBox(height: 10),
          Text(title, style: AppTypography.title.copyWith(fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.body.copyWith(fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ClientFormDialog extends StatefulWidget {
  const _ClientFormDialog({required this.tokens, this.initial});

  final AppThemeTokens tokens;
  final ClientModel? initial;

  @override
  State<_ClientFormDialog> createState() => _ClientFormDialogState();
}

class _ClientFormDialogState extends State<_ClientFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _emailController = TextEditingController(text: widget.initial?.email ?? '');
    _notesController = TextEditingController(text: widget.initial?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((
      name: _nameController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final editing = widget.initial != null;

    return AlertDialog(
      key: const Key('client_form_dialog'),
      backgroundColor: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border),
      ),
      title: Text(
        editing
            ? AppStrings.editClientDialogTitle
            : AppStrings.createClientDialogTitle,
        style: AppTypography.title,
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('client_name_field'),
                controller: _nameController,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.clientNameRequired
                    : null,
                decoration:
                    InputDecoration(labelText: AppStrings.clientNameLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('client_email_field'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: AppStrings.clientEmailLabel,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('client_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: AppStrings.clientNotesLabel,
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
          child: Text(AppStrings.cancelButton),
        ),
        ElevatedButton(
          key: const Key('save_client_button'),
          onPressed: _submit,
          style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
          child: Text(AppStrings.saveChangesButton),
        ),
      ],
    );
  }
}

class _GroupFormDialog extends StatefulWidget {
  const _GroupFormDialog({
    required this.tokens,
    this.initial,
    required this.allClients,
  });

  final AppThemeTokens tokens;
  final ClientGroupModel? initial;
  final List<ClientModel> allClients;

  @override
  State<_GroupFormDialog> createState() => _GroupFormDialogState();
}

class _GroupFormDialogState extends State<_GroupFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final Set<String> _selectedIds;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _descController =
        TextEditingController(text: widget.initial?.description ?? '');
    _selectedIds = {
      for (final c in widget.initial?.clients ?? const <ClientModel>[]) c.id,
    };
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((
      name: _nameController.text.trim(),
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      clientIds: _selectedIds.toList(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final editing = widget.initial != null;

    return AlertDialog(
      key: const Key('group_form_dialog'),
      backgroundColor: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border),
      ),
      title: Text(
        editing
            ? AppStrings.editGroupDialogTitle
            : AppStrings.createGroupDialogTitle,
        style: AppTypography.title,
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('group_name_field'),
                  controller: _nameController,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.groupNameRequired
                      : null,
                  decoration: InputDecoration(
                    labelText: AppStrings.groupNameLabel,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('group_desc_field'),
                  controller: _descController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: AppStrings.routineDescriptionLabel,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.groupMembersLabel,
                  style: AppTypography.label.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.allClients.isEmpty)
                  Text(
                    AppStrings.noClientsAvailableHint,
                    style: AppTypography.body.copyWith(fontSize: 12),
                  )
                else
                  for (final c in widget.allClients)
                    CheckboxListTile(
                      key: Key('group_member_checkbox_${c.id}'),
                      value: _selectedIds.contains(c.id),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.brand,
                      checkColor: AppColors.onBrand,
                      title: Text(c.name, style: AppTypography.bodyPrimary),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedIds.add(c.id);
                          } else {
                            _selectedIds.remove(c.id);
                          }
                        });
                      },
                    ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: Text(AppStrings.cancelButton),
        ),
        ElevatedButton(
          key: const Key('save_group_button'),
          onPressed: _submit,
          style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
          child: Text(AppStrings.saveChangesButton),
        ),
      ],
    );
  }
}
