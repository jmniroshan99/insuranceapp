import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../data/sri_lanka_defaults.dart';
import '../models/app_user.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../utils/formatters.dart';
import 'access_privileges_screen.dart';
import 'login_activity_screen.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  UserRole? _roleFilter;
  AccountStatus? _statusFilter;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.can(AppPermission.viewAllUsers)) {
      return const Center(
        child: LText('You do not have permission to perform this action.'),
      );
    }

    final allUsers = c.directoryUsers;
    final users = allUsers.where((user) {
      if (_roleFilter != null && user.role != _roleFilter) return false;
      if (_statusFilter != null && user.accountStatus != _statusFilter) return false;
      if (_query.isEmpty) return true;
      final text = '${user.fullName} ${user.email} ${user.phone} ${user.nicNumber ?? ''} '
              '${user.role.label} ${user.province} ${user.district}'
          .toLowerCase();
      return text.contains(_query);
    }).toList();

    return RefreshIndicator(
      onRefresh: c.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          _SummaryStrip(users: allUsers),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 280), () {
                      if (mounted) setState(() => _query = value.trim().toLowerCase());
                    });
                  },
                  decoration: InputDecoration(
                    labelText: context.tr('Search name, email, phone or NIC'),
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: c.can(AppPermission.createUsers)
                    ? () => _showCreateUser(context)
                    : null,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const LText('Create'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                DropdownButton<UserRole?>(
                  value: _roleFilter,
                  hint: const LText('Role'),
                  items: [
                    const DropdownMenuItem<UserRole?>(value: null, child: LText('All roles')),
                    for (final role in UserRole.values)
                      DropdownMenuItem<UserRole?>(value: role, child: LText(role.label)),
                  ],
                  onChanged: (value) => setState(() => _roleFilter = value),
                ),
                const SizedBox(width: 16),
                DropdownButton<AccountStatus?>(
                  value: _statusFilter,
                  hint: const LText('Status'),
                  items: [
                    const DropdownMenuItem<AccountStatus?>(value: null, child: LText('All statuses')),
                    for (final status in AccountStatus.values)
                      DropdownMenuItem<AccountStatus?>(value: status, child: LText(status.label)),
                  ],
                  onChanged: (value) => setState(() => _statusFilter = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LText(
            '${users.length} visible users',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          if (users.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: LText('No users match the selected filters.')),
            )
          else
            for (final user in users) ...[
              _UserCard(
                controller: c,
                user: user,
                onView: () => _showUserDetails(context, user),
                onEdit: () => _showEditUser(context, user),
                onAccess: () => _openAccess(context, user),
                onRole: (role) => _confirmRole(context, user, role),
                onStatus: (status) => _confirmStatus(context, user, status),
              ),
              const SizedBox(height: 10),
            ],
          if (c.hasMoreUsers)
            Center(
              child: OutlinedButton.icon(
                onPressed: c.actionLoading ? null : c.loadMoreUsers,
                icon: const Icon(Icons.expand_more_rounded),
                label: const LText('Load more users'),
              ),
            ),
        ],
      ),
    );
  }

  void _openAccess(BuildContext context, AppUser user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const LText('Access Privileges')),
          body: AccessPrivilegesScreen(controller: widget.controller, initialUser: user),
        ),
      ),
    );
  }

  Future<void> _showUserDetails(BuildContext context, AppUser user) async {
    if (widget.controller.can(AppPermission.viewLoginActivities) &&
        widget.controller.loginActivities.isEmpty) {
      await widget.controller.loadLoginActivities();
    }
    if (!context.mounted) return;

    final vehicles = widget.controller.vehicles.where((v) => v.ownerId == user.id).length;
    final policies = widget.controller.policies.where((p) => p.ownerId == user.id).toList();
    final activePolicies = policies.where((p) => p.daysRemaining(DateTime.now()) >= 0).length;
    final expiredPolicies = policies.length - activePolicies;
    final notifications = widget.controller.notifications.where((n) => n.ownerId == user.id).length;
    final activities = widget.controller.loginActivities.where((a) => a.userId == user.id || a.email == user.email).toList();
    final lastSuccess = activities.where((a) => a.eventType == 'login_success' && a.success).firstOrNull;
    final failed = activities.where((a) => a.eventType == 'login_failed').length;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.95,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  child: Icon(_iconFor(user.role)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LText(user.fullName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                      LText('${user.role.label} • ${user.accountStatus.label}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _DetailSection(
              title: 'Personal',
              rows: {
                'Email': user.email,
                'Phone': user.phone,
                'NIC': user.nicNumber ?? 'Not set',
                'Province': user.province,
                'District': user.district,
              },
            ),
            _DetailSection(
              title: 'Account',
              rows: {
                'User ID': user.id,
                'Role': user.role.label,
                'Status': user.accountStatus.label,
                'Created At': user.createdAt == null ? 'Unknown' : formatDate(user.createdAt!),
                'Last Activity': user.lastActivityAt == null ? 'Not recorded' : formatDate(user.lastActivityAt!),
              },
            ),
            _DetailSection(
              title: 'Resources',
              rows: {
                'Vehicles': '$vehicles',
                'Policies': '${policies.length}',
                'Active Policies': '$activePolicies',
                'Expired Policies': '$expiredPolicies',
                'Notifications': '$notifications',
              },
            ),
            _DetailSection(
              title: 'Security',
              rows: {
                'Failed Login Attempts': '$failed',
                'Last Successful Login': lastSuccess == null ? 'Not recorded' : '${formatDate(lastSuccess.occurredAt)} ${_clock(lastSuccess.occurredAt)}',
                'Last Platform': lastSuccess?.platform ?? 'Not recorded',
                'Last Browser': lastSuccess?.browser ?? 'Not recorded',
                'Last Device': lastSuccess?.deviceType ?? 'Not recorded',
                'Last Login IP': lastSuccess?.ipAddress ?? 'Not recorded',
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _showEditUser(context, user);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const LText('Edit User'),
                ),
                FilledButton.tonalIcon(
                  onPressed: widget.controller.can(AppPermission.manageAccessPrivileges)
                      ? () {
                          Navigator.pop(sheetContext);
                          _openAccess(context, user);
                        }
                      : null,
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const LText('Manage Access'),
                ),
                FilledButton.tonalIcon(
                  onPressed: widget.controller.can(AppPermission.viewLoginActivities)
                      ? () {
                          Navigator.pop(sheetContext);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => Scaffold(
                                appBar: AppBar(title: LText('Login Activity • ${user.fullName}')),
                                body: LoginActivityScreen(
                                  controller: widget.controller,
                                  initialQuery: user.email.isNotEmpty ? user.email : user.id,
                                ),
                              ),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.history_rounded),
                  label: const LText('View Activity'),
                ),
                if (widget.controller.can(AppPermission.manageUserStatus))
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _confirmStatus(
                        context,
                        user,
                        user.accountStatus == AccountStatus.active
                            ? AccountStatus.inactive
                            : AccountStatus.active,
                      );
                    },
                    icon: Icon(
                      user.accountStatus == AccountStatus.active
                          ? Icons.person_off_outlined
                          : Icons.person_add_alt_rounded,
                    ),
                    label: LText(
                      user.accountStatus == AccountStatus.active
                          ? 'Disable Account'
                          : 'Activate Account',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRole(BuildContext context, AppUser user, UserRole role) async {
    if (role == user.role) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('Change access role?'),
        content: LText('Change ${user.fullName} from ${user.role.label} to ${role.label}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const LText('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const LText('Change role')),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await widget.controller.setUserRole(user, role);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText(widget.controller.actionError ?? 'Unable to change role.')),
      );
    }
  }

  Future<void> _confirmStatus(
    BuildContext context,
    AppUser user,
    AccountStatus status,
  ) async {
    if (status == user.accountStatus) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: LText('${status.label} account?'),
        content: LText(
          status == AccountStatus.active
              ? '${user.fullName} will be allowed to sign in again.'
              : '${user.fullName} will be prevented from normal application access.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const LText('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: LText(status.label)),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await widget.controller.setUserStatus(user, status);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText(widget.controller.actionError ?? 'Unable to change account status.')),
      );
    }
  }

  void _showEditUser(BuildContext context, AppUser user) {
    final fullName = TextEditingController(text: user.fullName);
    final phone = TextEditingController(text: user.phone);
    final nic = TextEditingController(text: user.nicNumber ?? '');
    final city = TextEditingController(text: user.city ?? '');
    final address1 = TextEditingController(text: user.addressLine1 ?? '');
    var province = user.province;
    var district = user.district;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final districts = SriLankaDefaults.districtsByProvince[province] ?? const <String>[];
          if (!districts.contains(district) && districts.isNotEmpty) district = districts.first;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText('Edit User Profile', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  const LText('Role and account status are managed through protected administrator actions.'),
                  const SizedBox(height: 18),
                  TextField(controller: fullName, decoration: InputDecoration(labelText: context.tr('Full Name'))),
                  const SizedBox(height: 12),
                  TextField(controller: nic, decoration: InputDecoration(labelText: context.tr('NIC Number'))),
                  const SizedBox(height: 12),
                  TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: context.tr('Phone'), prefixText: '+94 ')),
                  const SizedBox(height: 12),
                  TextField(controller: address1, decoration: InputDecoration(labelText: context.tr('Address Line 1'))),
                  const SizedBox(height: 12),
                  TextField(controller: city, decoration: InputDecoration(labelText: context.tr('City / Town'))),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: province,
                    decoration: InputDecoration(labelText: context.tr('Province')),
                    items: SriLankaDefaults.provinces.map((e) => DropdownMenuItem(value: e, child: LText(e))).toList(),
                    onChanged: (value) => setSheetState(() {
                      province = value ?? province;
                      district = (SriLankaDefaults.districtsByProvince[province] ?? const <String>[]).firstOrNull ?? district;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: district,
                    decoration: InputDecoration(labelText: context.tr('District')),
                    items: districts.map((e) => DropdownMenuItem(value: e, child: LText(e))).toList(),
                    onChanged: (value) => setSheetState(() => district = value ?? district),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final updated = user.copyWith(
                          fullName: fullName.text.trim(),
                          phone: phone.text.trim(),
                          nicNumber: nic.text.trim(),
                          addressLine1: address1.text.trim(),
                          city: city.text.trim(),
                          province: province,
                          district: district,
                        );
                        final ok = await widget.controller.updateManagedProfile(profile: updated);
                        if (ok && sheetContext.mounted) Navigator.pop(sheetContext);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: LText(widget.controller.actionError ?? 'Unable to update profile.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 13),
                        child: LText('Save Changes'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCreateUser(BuildContext context) {
    final email = TextEditingController();
    final password = TextEditingController();
    final fullName = TextEditingController();
    final phone = TextEditingController();
    var role = UserRole.vehicleOwner;
    var province = SriLankaDefaults.defaultProvince;
    var district = SriLankaDefaults.defaultDistrict;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final districts = SriLankaDefaults.districtsByProvince[province] ?? const <String>[];
          if (!districts.contains(district) && districts.isNotEmpty) district = districts.first;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText('Create User', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  const LText('New accounts may be created as Vehicle Owner or Insurance Officer. Administrator promotion is a separate protected action.'),
                  const SizedBox(height: 18),
                  TextField(controller: fullName, decoration: InputDecoration(labelText: context.tr('Full Name'))),
                  const SizedBox(height: 12),
                  TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: context.tr('Email'))),
                  const SizedBox(height: 12),
                  TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: context.tr('Phone'), prefixText: '+94 ')),
                  const SizedBox(height: 12),
                  TextField(controller: password, obscureText: true, decoration: InputDecoration(labelText: context.tr('Temporary Password'))),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<UserRole>(
                    initialValue: role,
                    decoration: InputDecoration(labelText: context.tr('Initial Role')),
                    items: const [UserRole.vehicleOwner, UserRole.insuranceOfficer]
                        .map((item) => DropdownMenuItem(value: item, child: LText(item.label)))
                        .toList(),
                    onChanged: (value) => setSheetState(() => role = value ?? role),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: province,
                    decoration: InputDecoration(labelText: context.tr('Province')),
                    items: SriLankaDefaults.provinces.map((item) => DropdownMenuItem(value: item, child: LText(item))).toList(),
                    onChanged: (value) => setSheetState(() {
                      province = value ?? province;
                      district = (SriLankaDefaults.districtsByProvince[province] ?? const <String>[]).firstOrNull ?? district;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: district,
                    decoration: InputDecoration(labelText: context.tr('District')),
                    items: districts.map((item) => DropdownMenuItem(value: item, child: LText(item))).toList(),
                    onChanged: (value) => setSheetState(() => district = value ?? district),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.controller.actionLoading
                          ? null
                          : () async {
                              if (!email.text.contains('@') ||
                                  password.text.length < 8 ||
                                  fullName.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: LText('Enter a name, valid email and password of at least 8 characters.'),
                                  ),
                                );
                                return;
                              }
                              final ok = await widget.controller.createManagedUser(
                                email: email.text,
                                password: password.text,
                                fullName: fullName.text,
                                phone: phone.text,
                                role: role,
                                province: province,
                                district: district,
                              );
                              if (ok && sheetContext.mounted) Navigator.pop(sheetContext);
                              if (!ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: LText(widget.controller.actionError ?? 'Unable to create user.')),
                                );
                              }
                            },
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 13),
                        child: LText('Create Account'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.users});
  final List<AppUser> users;

  @override
  Widget build(BuildContext context) {
    final active = users.where((u) => u.accountStatus == AccountStatus.active).length;
    final inactive = users.length - active;
    final owners = users.where((u) => u.role == UserRole.vehicleOwner).length;
    final officers = users.where((u) => u.role == UserRole.insuranceOfficer).length;
    final admins = users.where((u) => u.role == UserRole.administrator).length;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _MiniMetric(label: 'Total Users', value: users.length),
          _MiniMetric(label: 'Vehicle Owners', value: owners),
          _MiniMetric(label: 'Officers', value: officers),
          _MiniMetric(label: 'Admins', value: admins),
          _MiniMetric(label: 'Active', value: active),
          _MiniMetric(label: 'Inactive / Suspended', value: inactive),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
        width: 140,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LText('$value', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
            LText(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.controller,
    required this.user,
    required this.onView,
    required this.onEdit,
    required this.onAccess,
    required this.onRole,
    required this.onStatus,
  });

  final InsuranceController controller;
  final AppUser user;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onAccess;
  final ValueChanged<UserRole> onRole;
  final ValueChanged<AccountStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: user.isActive
            ? scheme.surfaceContainerLow
            : scheme.errorContainer.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: scheme.primaryContainer,
                child: Icon(_iconFor(user.role), color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(user.fullName, style: const TextStyle(fontWeight: FontWeight.w900)),
                    if (user.email.isNotEmpty) LText(user.email, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 3),
                    LText('${user.role.label} • ${user.accountStatus.label}', style: Theme.of(context).textTheme.bodySmall),
                    LText('${user.district}, ${user.province}', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') onEdit();
                  if (action.startsWith('role:')) {
                    final value = action.substring(5);
                    onRole(UserRoleX.fromDatabase(value));
                  }
                  if (action.startsWith('status:')) {
                    final value = action.substring(7);
                    onStatus(AccountStatusX.fromDatabase(value));
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: LText('Edit profile')),
                  if (controller.can(AppPermission.manageRoles)) ...[
                    const PopupMenuDivider(),
                    for (final role in UserRole.values)
                      PopupMenuItem(value: 'role:${role.databaseValue}', child: LText('Role: ${role.label}')),
                  ],
                  if (controller.can(AppPermission.manageUserStatus)) ...[
                    const PopupMenuDivider(),
                    for (final status in AccountStatus.values)
                      PopupMenuItem(value: 'status:${status.databaseValue}', child: LText('Status: ${status.label}')),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(onPressed: onView, icon: const Icon(Icons.visibility_outlined), label: const LText('View')),
              if (controller.can(AppPermission.manageAccessPrivileges))
                TextButton.icon(onPressed: onAccess, icon: const Icon(Icons.admin_panel_settings_outlined), label: const LText('Manage Access')),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.rows});
  final String title;
  final Map<String, String> rows;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LText(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            for (final row in rows.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 145, child: LText(row.key, style: Theme.of(context).textTheme.bodySmall)),
                    Expanded(child: SelectableText(row.value)),
                  ],
                ),
              ),
          ],
        ),
      );
}

IconData _iconFor(UserRole role) => switch (role) {
      UserRole.vehicleOwner => Icons.person_rounded,
      UserRole.insuranceOfficer => Icons.badge_rounded,
      UserRole.administrator => Icons.admin_panel_settings_rounded,
    };

String _clock(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
