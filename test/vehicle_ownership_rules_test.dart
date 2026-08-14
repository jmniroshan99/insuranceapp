import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_insurance_manager/models/app_user.dart';
import 'package:vehicle_insurance_manager/security/vehicle_ownership_rules.dart';

void main() {
  test('only Administrator can assign vehicle ownership', () {
    expect(VehicleOwnershipRules.canAssign(UserRole.administrator), isTrue);
    expect(VehicleOwnershipRules.canAssign(UserRole.insuranceOfficer), isFalse);
    expect(VehicleOwnershipRules.canAssign(UserRole.vehicleOwner), isFalse);
    expect(VehicleOwnershipRules.canAssign(null), isFalse);
  });

  test('only active Vehicle Owner profiles are assignable', () {
    AppUser owner(AccountStatus status) => AppUser(
          id: 'owner-1',
          fullName: 'Nimal Perera',
          email: 'nimal@example.com',
          phone: '0771234567',
          role: UserRole.vehicleOwner,
          province: 'Western',
          district: 'Colombo',
          accountStatus: status,
        );

    expect(VehicleOwnershipRules.isAssignableOwner(owner(AccountStatus.active)), isTrue);
    expect(VehicleOwnershipRules.isAssignableOwner(owner(AccountStatus.inactive)), isFalse);
    expect(VehicleOwnershipRules.isAssignableOwner(owner(AccountStatus.suspended)), isFalse);

    final officer = owner(AccountStatus.active).copyWith(
      role: UserRole.insuranceOfficer,
    );
    expect(VehicleOwnershipRules.isAssignableOwner(officer), isFalse);
  });
}
