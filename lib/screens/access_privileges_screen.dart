import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../models/app_user.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';

class AccessPrivilegesScreen extends StatefulWidget {
  const AccessPrivilegesScreen({
    super.key,
    required this.controller,
    this.initialUser,
  });

  final InsuranceController controller;
  final AppUser? initialUser;

  @override
  State<AccessPrivilegesScreen> createState() => _AccessPrivilegesScreenState();
}

class _AccessPrivilegesScreenState extends State<AccessPrivilegesScreen> {
  AppUser? _selected;
  Map<AppPermission, bool> _original = const {};
  Map<AppPermission, bool> _pending = const {};
  bool _loading = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = widget.initialUser ?? widget.controller.directoryUsers.firstOrNull;
    if (_selected != null) _loadOverrides();
  }

  Future<void> _loadOverrides() async {
    final user = _selected;
    if (user == null) return;
    setState(() => _loading = true);
    final overrides = await widget.controller.loadPermissionOverridesForUser(user);
    if (!mounted || _selected?.id != user.id) return;
    setState(() {
      _original = Map<AppPermission, bool>.from(overrides);
      _pending = Map<AppPermission, bool>.from(overrides);
      _loading = false;
    });
  }

  bool _effective(AppPermission permission) {
    final user = _selected;
    if (user == null) return false;
    if (!permission.allowedForRole(user.role)) return false;
    return _pending[permission] ?? RoleAccess.can(user.role, permission);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.can(AppPermission.manageAccessPrivileges)) {
      return const Center(
        child: LText('You do not have permission to manage access privileges.'),
      );
    }

    final users = c.directoryUsers.where((user) {
      if (_query.isEmpty) return true;
      final haystack = '${user.fullName} ${user.email} ${user.role.label}'.toLowerCase();
      return haystack.contains(_query);
    }).toList();

    final grouped = <String, List<AppPermission>>{};
    for (final permission in AppPermission.values) {
      if (permission == AppPermission.addOwnVehicle ||
          permission == AppPermission.editOwnVehicle) {
        continue;
      }
      grouped.putIfAbsent(permission.category, () => []).add(permission);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        TextField(
          decoration: InputDecoration(
            labelText: context.tr('Search user'),
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: users.any((u) => u.id == _selected?.id) ? _selected?.id : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: context.tr('Select User')),
          items: users
              .map(
                (u) => DropdownMenuItem(
                  value: u.id,
                  child: LText('${u.fullName} • ${u.role.label}', overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (id) {
            final user = c.directoryUsers.where((u) => u.id == id).firstOrNull;
            setState(() {
              _selected = user;
              _original = const {};
              _pending = const {};
            });
            _loadOverrides();
          },
        ),
        if (_selected != null) ...[
          const SizedBox(height: 16),
          _UserHeader(user: _selected!),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else ...[
            for (final entry in grouped.entries) ...[
              LText(
                entry.key.toUpperCase(),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    for (final permission in entry.value)
                      _PermissionTile(
                        permission: permission,
                        user: _selected!,
                        value: _effective(permission),
                        overridden: _pending.containsKey(permission),
                        onChanged: (value) {
                          if (!permission.allowedForRole(_selected!.role)) return;
                          setState(() {
                            _pending = Map<AppPermission, bool>.from(_pending)
                              ..[permission] = value;
                          });
                        },
                        onReset: _pending.containsKey(permission)
                            ? () => setState(() {
                                  _pending = Map<AppPermission, bool>.from(_pending)
                                    ..remove(permission);
                                })
                            : null,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _hasChanges ? _confirmSave : null,
                icon: const Icon(Icons.admin_panel_settings_rounded),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 13),
                  child: LText('Save Access Changes'),
                ),
              ),
            ),
          ],
        ] else
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: LText('Select a user to manage access privileges.')),
          ),
      ],
    );
  }

  bool get _hasChanges {
    final all = <AppPermission>{..._original.keys, ..._pending.keys};
    return all.any((p) => _original[p] != _pending[p]);
  }

  Future<void> _confirmSave() async {
    final user = _selected;
    if (user == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('Change Access Privileges?'),
        content: LText(
          'You are changing permissions for ${user.fullName}.\n\nBase role: ${user.role.label}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const LText('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const LText('Confirm Changes')),
        ],
      ),
    );
    if (confirmed != true) return;

    final all = <AppPermission>{..._original.keys, ..._pending.keys};
    for (final permission in all) {
      if (_original[permission] == _pending[permission]) continue;
      final bool ok;
      if (_pending.containsKey(permission)) {
        ok = await widget.controller.setUserPermission(
          user,
          permission,
          _pending[permission]!,
        );
      } else {
        ok = await widget.controller.clearUserPermission(user, permission);
      }
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: LText(widget.controller.actionError ?? 'Unable to update access privileges.')),
          );
        }
        return;
      }
    }
    await _loadOverrides();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('Access privileges updated successfully.')),
      );
    }
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(user.fullName, style: const TextStyle(fontWeight: FontWeight.w900)),
                  LText(user.email),
                  const SizedBox(height: 3),
                  LText('Base role: ${user.role.label}'),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.permission,
    required this.user,
    required this.value,
    required this.overridden,
    required this.onChanged,
    required this.onReset,
  });

  final AppPermission permission;
  final AppUser user;
  final bool value;
  final bool overridden;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final locked = !permission.allowedForRole(user.role);
    return SwitchListTile.adaptive(
      value: value,
      onChanged: locked ? null : onChanged,
      title: LText(permission.label),
      subtitle: LText(
        locked
            ? 'Not available for this base role'
            : overridden
                ? 'Custom override'
                : 'Inherited from ${user.role.label}',
      ),
      secondary: onReset == null
          ? Icon(locked ? Icons.lock_outline_rounded : Icons.rule_rounded)
          : IconButton(
              tooltip: context.tr('Reset to role default'),
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
