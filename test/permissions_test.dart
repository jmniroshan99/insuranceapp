import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_insurance_manager/models/app_user.dart';
import 'package:vehicle_insurance_manager/security/permissions.dart';

void main() {
  test('vehicle creation is Administrator-only', () {
    expect(RoleAccess.can(UserRole.vehicleOwner, AppPermission.addCustomerVehicle), isFalse);
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.addCustomerVehicle), isFalse);
    expect(RoleAccess.can(UserRole.administrator, AppPermission.addCustomerVehicle), isTrue);
    expect(AppPermission.addCustomerVehicle.allowedForRole(UserRole.vehicleOwner), isFalse);
    expect(AppPermission.addCustomerVehicle.allowedForRole(UserRole.insuranceOfficer), isFalse);
  });

  test('vehicle owner has only own-data and profile defaults', () {
    expect(RoleAccess.can(UserRole.vehicleOwner, AppPermission.viewOwnVehicles), isTrue);
    expect(RoleAccess.can(UserRole.vehicleOwner, AppPermission.viewOwnPolicies), isTrue);
    expect(RoleAccess.can(UserRole.vehicleOwner, AppPermission.editOwnProfile), isTrue);
    expect(RoleAccess.can(UserRole.vehicleOwner, AppPermission.createPolicies), isFalse);
    expect(AppPermission.createPolicies.allowedForRole(UserRole.vehicleOwner), isFalse);
    expect(RoleAccess.can(UserRole.vehicleOwner, AppPermission.manageAccessPrivileges), isFalse);
  });

  test('insurance officer is operational but cannot manage vehicles or security', () {
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.viewAllVehicles), isTrue);
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.createPolicies), isTrue);
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.renewPolicies), isTrue);
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.editAllVehicles), isFalse);
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.manageRoles), isFalse);
    expect(RoleAccess.can(UserRole.insuranceOfficer, AppPermission.viewAuditLogs), isFalse);
  });

  test('administrator has user, security, vehicle and report management access', () {
    expect(RoleAccess.can(UserRole.administrator, AppPermission.manageRoles), isTrue);
    expect(RoleAccess.can(UserRole.administrator, AppPermission.manageAccessPrivileges), isTrue);
    expect(RoleAccess.can(UserRole.administrator, AppPermission.viewLoginActivities), isTrue);
    expect(RoleAccess.can(UserRole.administrator, AppPermission.viewAuditLogs), isTrue);
    expect(RoleAccess.can(UserRole.administrator, AppPermission.viewReports), isTrue);
  });
}
