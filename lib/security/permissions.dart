import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

import '../models/app_user.dart';

enum AppPermission {
  viewOwnProfile,
  editOwnProfile,
  viewAllUsers,
  viewCustomerOwners,
  createUsers,
  manageRoles,
  manageUserStatus,
  manageAccessPrivileges,
  viewAllVehicles,
  viewOwnVehicles,
  addOwnVehicle,
  addCustomerVehicle,
  editOwnVehicle,
  editAllVehicles,
  deactivateVehicles,
  viewAllPolicies,
  viewOwnPolicies,
  createPolicies,
  editPolicies,
  renewPolicies,
  requestRenewal,
  voidPolicies,
  viewAllNotifications,
  viewOwnNotifications,
  resendNotifications,
  viewReports,
  viewOperationalReports,
  viewLoginActivities,
  viewAuditLogs,
  manageSystemSettings,
  manageRevenueLicence,
}

extension AppPermissionX on AppPermission {
  String get key => switch (this) {
        AppPermission.viewOwnProfile => 'view_own_profile',
        AppPermission.editOwnProfile => 'edit_own_profile',
        AppPermission.viewAllUsers => 'view_all_users',
        AppPermission.viewCustomerOwners => 'view_vehicle_owners',
        AppPermission.createUsers => 'create_users',
        AppPermission.manageRoles => 'manage_roles',
        AppPermission.manageUserStatus => 'manage_user_status',
        AppPermission.manageAccessPrivileges => 'manage_access_privileges',
        AppPermission.viewAllVehicles => 'view_all_vehicles',
        AppPermission.viewOwnVehicles => 'view_own_vehicles',
        AppPermission.addOwnVehicle => 'add_own_vehicle',
        AppPermission.addCustomerVehicle => 'add_vehicle',
        AppPermission.editOwnVehicle => 'edit_own_vehicle',
        AppPermission.editAllVehicles => 'edit_all_vehicles',
        AppPermission.deactivateVehicles => 'deactivate_vehicles',
        AppPermission.viewAllPolicies => 'view_all_policies',
        AppPermission.viewOwnPolicies => 'view_own_policies',
        AppPermission.createPolicies => 'create_policies',
        AppPermission.editPolicies => 'edit_policies',
        AppPermission.renewPolicies => 'renew_policies',
        AppPermission.requestRenewal => 'request_renewal',
        AppPermission.voidPolicies => 'void_policies',
        AppPermission.viewAllNotifications => 'view_all_notifications',
        AppPermission.viewOwnNotifications => 'view_own_notifications',
        AppPermission.resendNotifications => 'resend_notifications',
        AppPermission.viewReports => 'view_reports',
        AppPermission.viewOperationalReports => 'view_operational_reports',
        AppPermission.viewLoginActivities => 'view_login_activities',
        AppPermission.viewAuditLogs => 'view_audit_logs',
        AppPermission.manageSystemSettings => 'manage_system_settings',
        AppPermission.manageRevenueLicence => 'manage_revenue_licence',
      };

  String get label => switch (this) {
        AppPermission.viewOwnProfile => 'View own profile',
        AppPermission.editOwnProfile => 'Edit own profile',
        AppPermission.viewAllUsers => 'View all users',
        AppPermission.viewCustomerOwners => 'View vehicle owners',
        AppPermission.createUsers => 'Create users',
        AppPermission.manageRoles => 'Manage roles',
        AppPermission.manageUserStatus => 'Manage account status',
        AppPermission.manageAccessPrivileges => 'Manage access privileges',
        AppPermission.viewAllVehicles => 'View all vehicles',
        AppPermission.viewOwnVehicles => 'View own vehicles',
        AppPermission.addOwnVehicle => 'Add own vehicle',
        AppPermission.addCustomerVehicle => 'Add vehicles',
        AppPermission.editOwnVehicle => 'Edit own vehicle',
        AppPermission.editAllVehicles => 'Edit vehicles',
        AppPermission.deactivateVehicles => 'Deactivate vehicles',
        AppPermission.viewAllPolicies => 'View all policies',
        AppPermission.viewOwnPolicies => 'View own policies',
        AppPermission.createPolicies => 'Create policies',
        AppPermission.editPolicies => 'Edit policies',
        AppPermission.renewPolicies => 'Renew policies',
        AppPermission.requestRenewal => 'Request renewal',
        AppPermission.voidPolicies => 'Void policies',
        AppPermission.viewAllNotifications => 'View all notifications',
        AppPermission.viewOwnNotifications => 'View own notifications',
        AppPermission.resendNotifications => 'Resend notifications',
        AppPermission.viewReports => 'View reports',
        AppPermission.viewOperationalReports => 'View operational reports',
        AppPermission.viewLoginActivities => 'View login activity',
        AppPermission.viewAuditLogs => 'View audit logs',
        AppPermission.manageSystemSettings => 'Manage system settings',
        AppPermission.manageRevenueLicence => 'Manage revenue licence',
      };

  String get category => switch (this) {
        AppPermission.viewOwnProfile || AppPermission.editOwnProfile => 'Profile',
        AppPermission.viewAllUsers ||
        AppPermission.viewCustomerOwners ||
        AppPermission.createUsers ||
        AppPermission.manageRoles ||
        AppPermission.manageUserStatus ||
        AppPermission.manageAccessPrivileges => 'Users & access',
        AppPermission.viewAllVehicles ||
        AppPermission.viewOwnVehicles ||
        AppPermission.addOwnVehicle ||
        AppPermission.addCustomerVehicle ||
        AppPermission.editOwnVehicle ||
        AppPermission.editAllVehicles ||
        AppPermission.deactivateVehicles => 'Vehicles',
        AppPermission.viewAllPolicies ||
        AppPermission.viewOwnPolicies ||
        AppPermission.createPolicies ||
        AppPermission.editPolicies ||
        AppPermission.renewPolicies ||
        AppPermission.requestRenewal ||
        AppPermission.voidPolicies => 'Policies',
        AppPermission.viewAllNotifications ||
        AppPermission.viewOwnNotifications ||
        AppPermission.resendNotifications => 'Notifications',
        AppPermission.viewReports || AppPermission.viewOperationalReports => 'Reports',
        AppPermission.viewLoginActivities || AppPermission.viewAuditLogs => 'Security',
        AppPermission.manageSystemSettings => 'System',
        AppPermission.manageRevenueLicence => 'Vehicle compliance',
      };

  bool allowedForRole(UserRole role) {
    if (role == UserRole.administrator) return true;
    if (role == UserRole.vehicleOwner) {
      return const <AppPermission>{
        AppPermission.viewOwnProfile,
        AppPermission.editOwnProfile,
        AppPermission.viewOwnVehicles,
        AppPermission.viewOwnPolicies,
        AppPermission.requestRenewal,
        AppPermission.viewOwnNotifications,
      }.contains(this);
    }
    return const <AppPermission>{
      AppPermission.viewOwnProfile,
      AppPermission.editOwnProfile,
      AppPermission.viewCustomerOwners,
      AppPermission.viewAllVehicles,
      AppPermission.viewAllPolicies,
      AppPermission.viewOwnPolicies,
      AppPermission.createPolicies,
      AppPermission.editPolicies,
      AppPermission.renewPolicies,
      AppPermission.viewAllNotifications,
      AppPermission.viewOwnNotifications,
      AppPermission.resendNotifications,
      AppPermission.viewOperationalReports,
      AppPermission.manageRevenueLicence,
    }.contains(this);
  }

  bool get administratorOnly => switch (this) {
        AppPermission.addCustomerVehicle ||
        AppPermission.editAllVehicles ||
        AppPermission.deactivateVehicles ||
        AppPermission.viewAllUsers ||
        AppPermission.createUsers ||
        AppPermission.manageRoles ||
        AppPermission.manageUserStatus ||
        AppPermission.manageAccessPrivileges ||
        AppPermission.voidPolicies ||
        AppPermission.viewReports ||
        AppPermission.viewLoginActivities ||
        AppPermission.viewAuditLogs ||
        AppPermission.manageSystemSettings => true,
        _ => false,
      };

  static AppPermission? fromKey(String key) {
    for (final permission in AppPermission.values) {
      if (permission.key == key) return permission;
    }
    return null;
  }
}

class RoleAccess {
  RoleAccess._();

  static const Map<UserRole, Set<AppPermission>> _permissions = {
    UserRole.administrator: {
      AppPermission.viewOwnProfile,
      AppPermission.editOwnProfile,
      AppPermission.viewAllUsers,
      AppPermission.viewCustomerOwners,
      AppPermission.createUsers,
      AppPermission.manageRoles,
      AppPermission.manageUserStatus,
      AppPermission.manageAccessPrivileges,
      AppPermission.viewAllVehicles,
      AppPermission.viewOwnVehicles,
      AppPermission.addCustomerVehicle,
      AppPermission.editAllVehicles,
      AppPermission.deactivateVehicles,
      AppPermission.viewAllPolicies,
      AppPermission.viewOwnPolicies,
      AppPermission.createPolicies,
      AppPermission.editPolicies,
      AppPermission.renewPolicies,
      AppPermission.requestRenewal,
      AppPermission.voidPolicies,
      AppPermission.viewAllNotifications,
      AppPermission.viewOwnNotifications,
      AppPermission.resendNotifications,
      AppPermission.viewReports,
      AppPermission.viewOperationalReports,
      AppPermission.viewLoginActivities,
      AppPermission.viewAuditLogs,
      AppPermission.manageSystemSettings,
      AppPermission.manageRevenueLicence,
    },
    UserRole.insuranceOfficer: {
      AppPermission.viewOwnProfile,
      AppPermission.editOwnProfile,
      AppPermission.viewCustomerOwners,
      AppPermission.viewAllVehicles,
      AppPermission.viewOwnVehicles,
      AppPermission.viewAllPolicies,
      AppPermission.viewOwnPolicies,
      AppPermission.createPolicies,
      AppPermission.editPolicies,
      AppPermission.renewPolicies,
      AppPermission.viewAllNotifications,
      AppPermission.viewOwnNotifications,
      AppPermission.resendNotifications,
      AppPermission.viewOperationalReports,
    },
    UserRole.vehicleOwner: {
      AppPermission.viewOwnProfile,
      AppPermission.editOwnProfile,
      AppPermission.viewOwnVehicles,
      AppPermission.viewOwnPolicies,
      AppPermission.requestRenewal,
      AppPermission.viewOwnNotifications,
    },
  };

  static bool can(UserRole? role, AppPermission permission) {
    if (role == null) return false;
    return _permissions[role]?.contains(permission) ?? false;
  }

  static Set<AppPermission> permissionsFor(UserRole role) =>
      Set.unmodifiable(_permissions[role] ?? const <AppPermission>{});
}

class PermissionGuard extends StatelessWidget {
  const PermissionGuard({
    super.key,
    required this.allowed,
    required this.child,
    this.message = 'You do not have permission to perform this action.',
  });

  final bool allowed;
  final Widget child;
  final String message;

  @override
  Widget build(BuildContext context) {
    if (allowed) return child;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 44,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            LText(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
