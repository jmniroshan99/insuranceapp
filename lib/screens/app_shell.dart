import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../models/app_user.dart';
import '../notifications/notification_service.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../theme/app_theme.dart';
import 'access_privileges_screen.dart';
import 'audit_logs_screen.dart';
import 'customers_screen.dart';
import 'compliance_screen.dart';
import 'dashboard_screen.dart';
import 'expiring_screen.dart';
import 'login_activity_screen.dart';
import 'notifications_screen.dart';
import 'notification_settings_screen.dart';
import 'policies_screen.dart';
import 'profile_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'users_screen.dart';
import 'vehicles_screen.dart';
import '../widgets/language_switch_button.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});
  final InsuranceController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  String _routeId = 'dashboard';
  StreamSubscription<NotificationNavigationRequest>? _notificationNavigationSubscription;
  bool _permissionPromptOpened = false;

  @override
  void initState() {
    super.initState();
    _notificationNavigationSubscription =
        NotificationService.instance.navigationRequests.listen((request) {
      if (!mounted) return;
      _go(request.routeId);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = NotificationService.instance.takePendingInitialNavigation();
      if (pending != null && mounted) _go(pending.routeId);
      _offerNotificationPermission();
    });
  }

  @override
  void dispose() {
    _notificationNavigationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _offerNotificationPermission() async {
    if (_permissionPromptOpened || !mounted) return;
    final shouldShow = await NotificationService.instance.shouldShowExplainer();
    if (!shouldShow || !mounted) return;
    _permissionPromptOpened = true;
    final allow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_active_rounded, size: 38),
        title: const LText('Enable Notifications'),
        content: const LText(
          'Allow InsureDrive to notify you about insurance expiry dates, policy renewals, vehicle updates, security events, and other important account information.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('Not Now'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.notifications_active_rounded),
            label: const LText('Allow Notifications'),
          ),
        ],
      ),
    );
    if (allow == true) {
      await widget.controller.requestNotificationPermission();
    } else {
      await widget.controller.dismissNotificationExplainer();
    }
    _permissionPromptOpened = false;
  }

  List<_AppRoute> get _routes {
    final c = widget.controller;
    final routes = <_AppRoute>[
      _route(
        'dashboard',
        'Dashboard',
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
        DashboardScreen(controller: c, onOpenPolicies: () => _go('policies')),
      ),
    ];

    if (c.isAdmin) {
      if (c.can(AppPermission.viewAllUsers)) {
        routes.add(_route('users', 'Users', Icons.manage_accounts_outlined,
            Icons.manage_accounts_rounded, UsersScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllVehicles)) {
        routes.add(_route('vehicles', 'Vehicles', Icons.directions_car_outlined,
            Icons.directions_car_rounded, VehiclesScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllVehicles)) {
        routes.add(_route('compliance', 'Vehicle Compliance', Icons.fact_check_outlined,
            Icons.fact_check_rounded, ComplianceScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllPolicies)) {
        routes.add(_route('policies', 'Policies', Icons.policy_outlined,
            Icons.policy_rounded, PoliciesScreen(controller: c)));
        routes.add(_route('expiring', 'Expiring Soon', Icons.schedule_outlined,
            Icons.schedule_rounded, ExpiringScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllNotifications)) {
        routes.add(_route('notifications', 'Notifications',
            Icons.notifications_outlined, Icons.notifications_rounded,
            NotificationsScreen(controller: c), badge: true));
      }
      if (c.can(AppPermission.viewReports)) {
        routes.add(_route('reports', 'Reports', Icons.bar_chart_outlined,
            Icons.bar_chart_rounded, ReportsScreen(controller: c)));
      }
      if (c.can(AppPermission.manageAccessPrivileges)) {
        routes.add(_route(
          'access',
          'Access Privileges',
          Icons.admin_panel_settings_outlined,
          Icons.admin_panel_settings_rounded,
          AccessPrivilegesScreen(controller: c),
        ));
      }
      if (c.can(AppPermission.viewLoginActivities)) {
        routes.add(_route(
          'login_activity',
          'Login Activity',
          Icons.login_outlined,
          Icons.login_rounded,
          LoginActivityScreen(controller: c),
        ));
      }
      if (c.can(AppPermission.viewAuditLogs)) {
        routes.add(_route(
          'audit_logs',
          'Audit Logs',
          Icons.receipt_long_outlined,
          Icons.receipt_long_rounded,
          AuditLogsScreen(controller: c),
        ));
      }
      if (c.can(AppPermission.manageSystemSettings)) {
        routes.add(_route('settings', 'Settings', Icons.settings_outlined,
            Icons.settings_rounded, SettingsScreen(controller: c)));
      }
    } else if (c.isOfficer) {
      if (c.can(AppPermission.viewCustomerOwners)) {
        routes.add(_route('customers', 'Customers', Icons.people_outline_rounded,
            Icons.people_rounded, CustomersScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllVehicles)) {
        routes.add(_route('vehicles', 'Vehicles', Icons.directions_car_outlined,
            Icons.directions_car_rounded, VehiclesScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllVehicles)) {
        routes.add(_route('compliance', 'Vehicle Compliance', Icons.fact_check_outlined,
            Icons.fact_check_rounded, ComplianceScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllPolicies)) {
        routes.add(_route('policies', 'Policies', Icons.policy_outlined,
            Icons.policy_rounded, PoliciesScreen(controller: c)));
        routes.add(_route('expiring', 'Expiring Soon', Icons.schedule_outlined,
            Icons.schedule_rounded, ExpiringScreen(controller: c)));
      }
      if (c.can(AppPermission.viewAllNotifications)) {
        routes.add(_route('notifications', 'Notifications',
            Icons.notifications_outlined, Icons.notifications_rounded,
            NotificationsScreen(controller: c), badge: true));
      }
    } else {
      if (c.can(AppPermission.viewOwnVehicles)) {
        routes.add(_route('vehicles', 'My Vehicles', Icons.directions_car_outlined,
            Icons.directions_car_rounded, VehiclesScreen(controller: c)));
      }
      if (c.can(AppPermission.viewOwnVehicles)) {
        routes.add(_route('compliance', 'Vehicle Compliance', Icons.fact_check_outlined,
            Icons.fact_check_rounded, ComplianceScreen(controller: c)));
      }
      if (c.can(AppPermission.viewOwnPolicies)) {
        routes.add(_route('policies', 'My Insurance', Icons.policy_outlined,
            Icons.policy_rounded, PoliciesScreen(controller: c)));
      }
      if (c.can(AppPermission.viewOwnNotifications)) {
        routes.add(_route('notifications', 'Notifications',
            Icons.notifications_outlined, Icons.notifications_rounded,
            NotificationsScreen(controller: c), badge: true));
      }
    }

    routes.add(_route(
      'notification_settings',
      'Notification Settings',
      Icons.notifications_active_outlined,
      Icons.notifications_active_rounded,
      NotificationSettingsScreen(controller: c),
    ));

    if (c.can(AppPermission.viewOwnProfile)) {
      routes.add(_route('profile', c.isOwner ? 'My Profile' : 'Profile',
          Icons.person_outline_rounded, Icons.person_rounded,
          ProfileScreen(controller: c)));
    }
    return routes;
  }

  _AppRoute _route(
    String id,
    String title,
    IconData icon,
    IconData selectedIcon,
    Widget screen, {
    bool badge = false,
  }) =>
      _AppRoute(
        id: id,
        title: title,
        icon: icon,
        selectedIcon: selectedIcon,
        screen: screen,
        badge: badge,
      );

  void _go(String id) {
    if (_routes.any((route) => route.id == id)) {
      setState(() => _routeId = id);
    }
  }

  List<String> get _preferredQuickRouteIds {
    if (widget.controller.isAdmin) {
      return const ['dashboard', 'users', 'vehicles', 'policies', 'profile'];
    }
    if (widget.controller.isOfficer) {
      return const ['dashboard', 'customers', 'vehicles', 'policies', 'profile'];
    }
    return const ['dashboard', 'vehicles', 'policies', 'notifications', 'profile'];
  }

  @override
  Widget build(BuildContext context) {
    final routes = _routes;
    if (!routes.any((route) => route.id == _routeId)) _routeId = 'dashboard';
    final active = routes.firstWhere((route) => route.id == _routeId);
    final user = widget.controller.currentUser!;
    final quickRoutes = _preferredQuickRouteIds
        .where((id) => routes.any((route) => route.id == id))
        .map((id) => routes.firstWhere((route) => route.id == id))
        .take(5)
        .toList(growable: false);
    final selectedQuick = quickRoutes.indexWhere((route) => route.id == _routeId);

    return Scaffold(
      drawer: _buildDrawer(context, routes, user),
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Column(
            key: ValueKey('${user.role}-${active.id}'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LText(active.title, style: const TextStyle(fontWeight: FontWeight.w900)),
              LText(
                '${user.role.label} • ${user.accountStatus.label}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: LanguageSwitchButton(
              isSinhala: widget.controller.isSinhala,
              onPressed: widget.controller.toggleLanguage,
              compact: true,
            ),
          ),
          IconButton(
            tooltip: context.tr(widget.controller.isDarkMode ? 'Light mode' : 'Dark mode'),
            onPressed: widget.controller.toggleThemeMode,
            icon: Icon(widget.controller.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          if (_routeId != 'notifications' &&
              routes.any((route) => route.id == 'notifications'))
            IconButton(
              tooltip: context.tr('Notifications'),
              onPressed: () => _go('notifications'),
              icon: Badge(
                isLabelVisible: widget.controller.unreadCount > 0,
                label: LText('${widget.controller.unreadCount}'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: AnimatedSwitcher(
        duration: widget.controller.animationsEnabled
            ? const Duration(milliseconds: 220)
            : Duration.zero,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey('${user.role}-${active.id}'),
          child: active.screen,
        ),
      ),
      bottomNavigationBar: quickRoutes.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: _ResponsiveBottomNavigation(
                routes: quickRoutes,
                selectedIndex: selectedQuick < 0 ? 0 : selectedQuick,
                controller: widget.controller,
                onSelected: (index) => _go(quickRoutes[index].id),
              ),
            ),
    );
  }

  Widget _buildDrawer(BuildContext context, List<_AppRoute> routes, AppUser user) {
    return NavigationDrawer(
      selectedIndex: routes.indexWhere((route) => route.id == _routeId),
      onDestinationSelected: (index) {
        Navigator.pop(context);
        _go(routes[index].id);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.brightBlue, AppColors.navy],
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 16,
                      color: AppColors.electricBlue.withValues(alpha: 0.24),
                    ),
                  ],
                ),
                child: const Icon(Icons.shield_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LText(
                      'InsureDrive',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                    ),
                    LText(user.role.label, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        for (final route in routes)
          NavigationDrawerDestination(
            icon: route.badge
                ? Badge(
                    isLabelVisible: widget.controller.unreadCount > 0,
                    label: LText('${widget.controller.unreadCount}'),
                    child: Icon(route.icon),
                  )
                : Icon(route.icon),
            selectedIcon: Icon(route.selectedIcon),
            label: LText(route.title),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Divider(),
        ),
        ListTile(
          leading: const Icon(Icons.translate_rounded),
          title: LText(widget.controller.isSinhala ? 'Sinhala' : 'English'),
          subtitle: LText(widget.controller.isSinhala ? 'Switch to English' : 'Switch to Sinhala'),
          onTap: widget.controller.toggleLanguage,
        ),
        ListTile(
          leading: Icon(widget.controller.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          title: LText(widget.controller.isDarkMode ? 'Dark mode' : 'Light mode'),
          subtitle: LText(widget.controller.isDarkMode ? 'Use light theme' : 'Use dark theme'),
          onTap: widget.controller.toggleThemeMode,
        ),
        ListTile(
          leading: const Icon(Icons.logout_rounded),
          title: const LText('Logout'),
          onTap: () {
            Navigator.pop(context);
            widget.controller.logout();
          },
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}


class _ResponsiveBottomNavigation extends StatelessWidget {
  const _ResponsiveBottomNavigation({
    required this.routes,
    required this.selectedIndex,
    required this.controller,
    required this.onSelected,
  });

  final List<_AppRoute> routes;
  final int selectedIndex;
  final InsuranceController controller;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSinhala = controller.isSinhala;

    // Sinhala labels need a little more vertical room because glyphs are
    // taller than Latin text. Keeping a fixed two-line label slot prevents
    // words from colliding with neighbouring destinations on narrow phones.
    final barHeight = isSinhala ? 94.0 : 88.0;
    final labelHeight = isSinhala ? 31.0 : 27.0;
    final labelFontSize = isSinhala ? 9.8 : 10.0;

    return Container(
      height: barHeight,
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: isDark ? 0.97 : 0.99),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.softBlue.withValues(alpha: 0.20),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 24,
            offset: const Offset(0, 12),
            color: AppColors.electricBlue.withValues(alpha: 0.12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < routes.length; index++)
            Expanded(
              child: _BottomNavigationItem(
                route: routes[index],
                selected: index == selectedIndex,
                unreadCount: controller.unreadCount,
                labelHeight: labelHeight,
                labelFontSize: labelFontSize,
                onTap: () => onSelected(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomNavigationItem extends StatelessWidget {
  const _BottomNavigationItem({
    required this.route,
    required this.selected,
    required this.unreadCount,
    required this.labelHeight,
    required this.labelFontSize,
    required this.onTap,
  });

  final _AppRoute route;
  final bool selected;
  final int unreadCount;
  final double labelHeight;
  final double labelFontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelKey = route.title == 'My Insurance' ? 'Insurance' : route.title;
    final label = context.tr(labelKey);
    final selectedColor = scheme.primary;
    final unselectedColor = Theme.of(context).textTheme.bodyMedium?.color
            ?.withValues(alpha: 0.72) ??
        scheme.onSurfaceVariant;

    final icon = route.badge
        ? Badge(
            isLabelVisible: unreadCount > 0,
            label: Text(
              '$unreadCount',
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800),
            ),
            child: Icon(
              selected ? route.selectedIcon : route.icon,
              size: 27,
              color: selected ? selectedColor : unselectedColor,
            ),
          )
        : Icon(
            selected ? route.selectedIcon : route.icon,
            size: 27,
            color: selected ? selectedColor : unselectedColor,
          );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 7, 2, 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: 48,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? selectedColor.withValues(alpha: 0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: icon,
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: labelHeight,
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        color: selected ? selectedColor : unselectedColor,
                        fontSize: labelFontSize,
                        height: 1.08,
                        fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                        fontFamilyFallback: AppFonts.fallback,
                      ),
                    ),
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

class _AppRoute {
  const _AppRoute({
    required this.id,
    required this.title,
    required this.icon,
    required this.selectedIcon,
    required this.screen,
    this.badge = false,
  });
  final String id;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;
  final bool badge;
}
