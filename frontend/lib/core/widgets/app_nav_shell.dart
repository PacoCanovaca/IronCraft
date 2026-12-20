import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/core/widgets/ironcraft_logo_mark.dart';
import 'package:ironcraft/core/widgets/language_selector_button.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

enum NavSection { home, exercises, routines, sessions, clients, profile }

class AppNavShell extends ConsumerStatefulWidget {
  const AppNavShell({
    super.key,
    required this.activeSection,
    required this.child,
  });

  final NavSection activeSection;
  final Widget child;

  @override
  ConsumerState<AppNavShell> createState() => _AppNavShellState();
}

class _AppNavShellState extends ConsumerState<AppNavShell>
    with SingleTickerProviderStateMixin {
  bool _tabletMenuOpen = false;

  void _toggleTabletMenu() {
    setState(() => _tabletMenuOpen = !_tabletMenuOpen);
  }

  void _handleSectionTap(NavSection section) {
    if (_tabletMenuOpen) {
      setState(() => _tabletMenuOpen = false);
    }
    if (section == NavSection.home) {
      context.go('/');
    } else if (section == NavSection.exercises) {
      context.go('/exercises');
    } else if (section == NavSection.routines) {
      context.go('/routines');
    } else if (section == NavSection.sessions) {
      context.go('/sessions');
    } else if (section == NavSection.clients) {
      context.go('/clients');
    } else if (section == NavSection.profile) {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppThemeTokens>() ?? AppThemeTokens.dark;
    final user = ref.watch(authProvider).user;
    final showClientsNav =
        user != null && (user.role == 'trainer' || user.role == 'admin');
    final width = MediaQuery.sizeOf(context).width;

    final isDesktop = width > 768;
    final isTablet = width >= 500 && width <= 768;
    final isMobile = width < 500;

    if (!isTablet && _tabletMenuOpen) {
      _tabletMenuOpen = false;
    }

    return Scaffold(
      extendBody: isMobile,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopNavBar(
              isDesktop: isDesktop,
              isTablet: isTablet,
              isMobile: isMobile,
              activeSection: widget.activeSection,
              showClientsNav: showClientsNav,
              tabletMenuOpen: _tabletMenuOpen,
              userLabel: user?.fullName ?? user?.email,
              tokens: tokens,
              onLogoTap: () => context.go('/'),
              onSectionTap: _handleSectionTap,
              onToggleTabletMenu: _toggleTabletMenu,
              onSignOut: () => ref.read(authProvider.notifier).logout(),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: widget.child),
                  if (isTablet)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _TabletDropdownMenu(
                        isOpen: _tabletMenuOpen,
                        activeSection: widget.activeSection,
                        showClientsNav: showClientsNav,
                        tokens: tokens,
                        onSelect: _handleSectionTap,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isMobile
          ? _MobileBottomNavBar(
              activeSection: widget.activeSection,
              showClientsNav: showClientsNav,
              tokens: tokens,
              onSelect: _handleSectionTap,
            )
          : null,
    );
  }
}

class _TopNavBar extends StatelessWidget {
  const _TopNavBar({
    required this.isDesktop,
    required this.isTablet,
    required this.isMobile,
    required this.activeSection,
    required this.showClientsNav,
    required this.tabletMenuOpen,
    required this.userLabel,
    required this.tokens,
    required this.onLogoTap,
    required this.onSectionTap,
    required this.onToggleTabletMenu,
    required this.onSignOut,
  });

  final bool isDesktop;
  final bool isTablet;
  final bool isMobile;
  final NavSection activeSection;
  final bool showClientsNav;
  final bool tabletMenuOpen;
  final String? userLabel;
  final AppThemeTokens tokens;
  final VoidCallback onLogoTap;
  final ValueChanged<NavSection> onSectionTap;
  final VoidCallback onToggleTabletMenu;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final horizontalPadding = isMobile ? 16.0 : (isTablet ? 20.0 : 32.0);

    final brand = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onLogoTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IronCraftLogoMark(size: 36),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                AppStrings.appTitle,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isDesktop) ...[
          const LanguageSelectorButton(),
          const SizedBox(width: 8),
        ],
        if (!isMobile) ...[
          Semantics(
            identifier: 'navbar-profile-button',
            button: true,
            child: Tooltip(
              message: userLabel ?? AppStrings.navProfile,
              child: InkWell(
                key: const Key('navbar_profile_button'),
                onTap: () => onSectionTap(NavSection.profile),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: activeSection == NavSection.profile
                        ? AppColors.brand.withValues(alpha: 0.16)
                        : tokens.card,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: activeSection == NavSection.profile
                          ? AppColors.brand
                          : tokens.border,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 18,
                    color: AppColors.brand,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        if (isTablet || isMobile) ...[
          const LanguageSelectorButton(),
          const SizedBox(width: 8),
        ],
        Semantics(
          identifier: 'sign-out-button',
          child: Tooltip(
            message: AppStrings.signOutButton,
            child: InkWell(
              key: const Key('sign_out_button'),
              onTap: onSignOut,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tokens.card,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: tokens.border),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: isMobile
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: brand),
                    const SizedBox(width: 8),
                    actions,
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: brand,
                      ),
                    ),
                    if (isDesktop)
                      Row(
                        key: const Key('desktop_nav_links'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _DesktopNavItem(
                            itemKey: const Key('nav_item_home'),
                            label: AppStrings.navHome,
                            active: activeSection == NavSection.home,
                            onTap: () => onSectionTap(NavSection.home),
                          ),
                          const SizedBox(width: 8),
                          _DesktopNavItem(
                            itemKey: const Key('nav_item_exercises'),
                            label: AppStrings.navExercises,
                            active: activeSection == NavSection.exercises,
                            onTap: () => onSectionTap(NavSection.exercises),
                          ),
                          const SizedBox(width: 8),
                          _DesktopNavItem(
                            itemKey: const Key('nav_item_routines'),
                            label: AppStrings.navRoutines,
                            active: activeSection == NavSection.routines,
                            onTap: () => onSectionTap(NavSection.routines),
                          ),
                          const SizedBox(width: 8),
                          _DesktopNavItem(
                            itemKey: const Key('nav_item_sessions'),
                            label: AppStrings.navSessions,
                            active: activeSection == NavSection.sessions,
                            onTap: () => onSectionTap(NavSection.sessions),
                          ),
                          if (showClientsNav) ...[
                            const SizedBox(width: 8),
                            _DesktopNavItem(
                              itemKey: const Key('nav_item_clients'),
                              label: AppStrings.navClients,
                              active: activeSection == NavSection.clients,
                              onTap: () => onSectionTap(NavSection.clients),
                            ),
                          ],
                        ],
                      ),
                    if (isTablet)
                      Semantics(
                        identifier: 'tablet-menu-button',
                        button: true,
                        child: Tooltip(
                          message: AppStrings.openMenuTooltip,
                          child: InkWell(
                            key: const Key('tablet_menu_button'),
                            onTap: onToggleTabletMenu,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 40,
                              height: 38,
                              decoration: BoxDecoration(
                                color: tabletMenuOpen
                                    ? AppColors.brand.withValues(alpha: 0.16)
                                    : tokens.card,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(
                                  color: tabletMenuOpen
                                      ? AppColors.brand
                                      : tokens.border,
                                ),
                              ),
                              child: Icon(
                                tabletMenuOpen
                                    ? Icons.close_rounded
                                    : Icons.menu_rounded,
                                size: 20,
                                color: tabletMenuOpen
                                    ? AppColors.brand
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: actions,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DesktopNavItem extends StatefulWidget {
  const _DesktopNavItem({
    required this.itemKey,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final Key itemKey;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_DesktopNavItem> createState() => _DesktopNavItemState();
}

class _DesktopNavItemState extends State<_DesktopNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        key: widget.itemKey,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? AppColors.brand.withValues(alpha: 0.14)
                : (_hovered ? AppColors.card : Colors.transparent),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: active
                  ? AppColors.brand.withValues(alpha: 0.5)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            widget.label,
            style: AppTypography.label.copyWith(
              fontSize: 14,
              color: active
                  ? AppColors.brand
                  : (_hovered ? AppColors.textPrimary : AppColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabletDropdownMenu extends StatelessWidget {
  const _TabletDropdownMenu({
    required this.isOpen,
    required this.activeSection,
    required this.showClientsNav,
    required this.tokens,
    required this.onSelect,
  });

  final bool isOpen;
  final NavSection activeSection;
  final bool showClientsNav;
  final AppThemeTokens tokens;
  final ValueChanged<NavSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.only(top: 8, left: 16, right: 16),
          child: ClipRect(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              heightFactor: isOpen ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !isOpen,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: isOpen ? 1.0 : 0.0,
                  child: Container(
                    key: const Key('tablet_dropdown_menu'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tokens.card,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TabletMenuOption(
                          optionKey: const Key('tablet_nav_home'),
                          icon: Icons.home_outlined,
                          label: AppStrings.navHome,
                          active: activeSection == NavSection.home,
                          onTap: () => onSelect(NavSection.home),
                        ),
                        const SizedBox(height: 4),
                        _TabletMenuOption(
                          optionKey: const Key('tablet_nav_exercises'),
                          icon: Icons.fitness_center_rounded,
                          label: AppStrings.navExercises,
                          active: activeSection == NavSection.exercises,
                          onTap: () => onSelect(NavSection.exercises),
                        ),
                        const SizedBox(height: 4),
                        _TabletMenuOption(
                          optionKey: const Key('tablet_nav_routines'),
                          icon: Icons.calendar_view_week_outlined,
                          label: AppStrings.navRoutines,
                          active: activeSection == NavSection.routines,
                          onTap: () => onSelect(NavSection.routines),
                        ),
                        const SizedBox(height: 4),
                        _TabletMenuOption(
                          optionKey: const Key('tablet_nav_sessions'),
                          icon: Icons.history_rounded,
                          label: AppStrings.navSessions,
                          active: activeSection == NavSection.sessions,
                          onTap: () => onSelect(NavSection.sessions),
                        ),
                        if (showClientsNav) ...[
                          const SizedBox(height: 4),
                          _TabletMenuOption(
                            optionKey: const Key('tablet_nav_clients'),
                            icon: Icons.groups_outlined,
                            label: AppStrings.navClients,
                            active: activeSection == NavSection.clients,
                            onTap: () => onSelect(NavSection.clients),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabletMenuOption extends StatelessWidget {
  const _TabletMenuOption({
    required this.optionKey,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final Key optionKey;
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        key: optionKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: active
                ? AppColors.brand.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? AppColors.brand : AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: AppTypography.label.copyWith(
                  fontSize: 14,
                  color: active ? AppColors.brand : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileBottomNavBar extends StatelessWidget {
  const _MobileBottomNavBar({
    required this.activeSection,
    required this.showClientsNav,
    required this.tokens,
    required this.onSelect,
  });

  final NavSection activeSection;
  final bool showClientsNav;
  final AppThemeTokens tokens;
  final ValueChanged<NavSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Container(
          key: const Key('mobile_bottom_nav'),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MobileBottomNavItem(
                itemKey: const Key('mobile_nav_home'),
                icon: Icons.home_outlined,
                label: AppStrings.navHome,
                active: activeSection == NavSection.home,
                onTap: () => onSelect(NavSection.home),
              ),
              _MobileBottomNavItem(
                itemKey: const Key('mobile_nav_exercises'),
                icon: Icons.fitness_center_rounded,
                label: AppStrings.navExercises,
                active: activeSection == NavSection.exercises,
                onTap: () => onSelect(NavSection.exercises),
              ),
              _MobileBottomNavItem(
                itemKey: const Key('mobile_nav_routines'),
                icon: Icons.calendar_view_week_outlined,
                label: AppStrings.navRoutines,
                active: activeSection == NavSection.routines,
                onTap: () => onSelect(NavSection.routines),
              ),
              _MobileBottomNavItem(
                itemKey: const Key('mobile_nav_sessions'),
                icon: Icons.history_rounded,
                label: AppStrings.navSessions,
                active: activeSection == NavSection.sessions,
                onTap: () => onSelect(NavSection.sessions),
              ),
              if (showClientsNav)
                _MobileBottomNavItem(
                  itemKey: const Key('mobile_nav_clients'),
                  icon: Icons.groups_outlined,
                  label: AppStrings.navClients,
                  active: activeSection == NavSection.clients,
                  onTap: () => onSelect(NavSection.clients),
                ),
              _MobileBottomNavItem(
                itemKey: const Key('mobile_nav_profile'),
                icon: Icons.person_outline_rounded,
                label: AppStrings.navProfile,
                active: activeSection == NavSection.profile,
                onTap: () => onSelect(NavSection.profile),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileBottomNavItem extends StatelessWidget {
  const _MobileBottomNavItem({
    required this.itemKey,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final Key itemKey;
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.brand : AppColors.textSecondary;

    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: InkWell(
          key: itemKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    fontSize: 11,
                    color: color,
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
