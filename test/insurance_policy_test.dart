import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_insurance_manager/models/insurance_policy.dart';

void main() {
  test('policy becomes expiring soon within 10 days', () {
    final now = DateTime(2026, 8, 12);
    final policy = InsurancePolicy(
      id: 'p',
      vehicleId: 'v',
      provider: 'Test',
      policyNumber: '1',
      insuranceType: 'Comprehensive',
      startDate: DateTime(2025, 8, 20),
      expiryDate: DateTime(2026, 8, 20),
      premium: 100,
    );

    expect(policy.daysRemaining(now), 8);
    expect(policy.status(now), PolicyStatus.expiringSoon);
  });
}
