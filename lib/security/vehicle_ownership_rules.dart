import '../models/app_user.dart';

/// Hard business rules for vehicle ownership assignment.
///
/// These rules intentionally do not depend on custom permissions. Even if an
/// Officer or Vehicle Owner is accidentally granted an unrelated permission,
/// ownership assignment remains Administrator-only.
class VehicleOwnershipRules {
  VehicleOwnershipRules._();

  static bool canAssign(UserRole? role) => role == UserRole.administrator;

  static bool isAssignableOwner(AppUser user) =>
      user.role == UserRole.vehicleOwner &&
      user.accountStatus == AccountStatus.active &&
      user.isActive;
}
