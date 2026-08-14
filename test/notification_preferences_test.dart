import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_insurance_manager/models/notification_preferences.dart';

void main() {
  test('notification preferences default to enabled', () {
    const preferences = NotificationPreferences();
    expect(preferences.insuranceReminders, isTrue);
    expect(preferences.vehicleUpdates, isTrue);
    expect(preferences.policyUpdates, isTrue);
    expect(preferences.securityAlerts, isTrue);
    expect(preferences.generalNotifications, isTrue);
  });

  test('notification preferences map round-trip preserves disabled categories', () {
    final preferences = NotificationPreferences.fromMap({
      'insurance_reminders': true,
      'vehicle_updates': false,
      'policy_updates': true,
      'security_alerts': false,
      'general_notifications': true,
    });

    expect(preferences.vehicleUpdates, isFalse);
    expect(preferences.securityAlerts, isFalse);
    expect(preferences.toMap()['vehicle_updates'], isFalse);
    expect(preferences.toMap()['security_alerts'], isFalse);
  });

  test('authorized and provisional notification permission states are allowed', () {
    expect(NotificationPermissionState.authorized.allowed, isTrue);
    expect(NotificationPermissionState.provisional.allowed, isTrue);
    expect(NotificationPermissionState.denied.allowed, isFalse);
    expect(NotificationPermissionState.notDetermined.allowed, isFalse);
  });
}
