import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_insurance_manager/models/app_notification.dart';

void main() {
  test('non-policy notification may omit policy id', () {
    final notification = AppNotification(
      id: 'n1',
      title: 'Vehicle Assigned',
      message: 'Vehicle assigned.',
      createdAt: DateTime(2026, 8, 13),
      vehicleId: 'vehicle-1',
      type: 'vehicle_assigned',
    );

    expect(notification.policyId, isNull);
    expect(notification.vehicleId, 'vehicle-1');
    expect(notification.type, 'vehicle_assigned');
  });
}
