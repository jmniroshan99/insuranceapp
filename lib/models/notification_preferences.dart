class NotificationPreferences {
  const NotificationPreferences({
    this.insuranceReminders = true,
    this.vehicleUpdates = true,
    this.policyUpdates = true,
    this.securityAlerts = true,
    this.generalNotifications = true,
  });

  final bool insuranceReminders;
  final bool vehicleUpdates;
  final bool policyUpdates;
  final bool securityAlerts;
  final bool generalNotifications;

  NotificationPreferences copyWith({
    bool? insuranceReminders,
    bool? vehicleUpdates,
    bool? policyUpdates,
    bool? securityAlerts,
    bool? generalNotifications,
  }) =>
      NotificationPreferences(
        insuranceReminders: insuranceReminders ?? this.insuranceReminders,
        vehicleUpdates: vehicleUpdates ?? this.vehicleUpdates,
        policyUpdates: policyUpdates ?? this.policyUpdates,
        securityAlerts: securityAlerts ?? this.securityAlerts,
        generalNotifications: generalNotifications ?? this.generalNotifications,
      );

  factory NotificationPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const NotificationPreferences();
    return NotificationPreferences(
      insuranceReminders: map['insurance_reminders'] != false,
      vehicleUpdates: map['vehicle_updates'] != false,
      policyUpdates: map['policy_updates'] != false,
      securityAlerts: map['security_alerts'] != false,
      generalNotifications: map['general_notifications'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
        'insurance_reminders': insuranceReminders,
        'vehicle_updates': vehicleUpdates,
        'policy_updates': policyUpdates,
        'security_alerts': securityAlerts,
        'general_notifications': generalNotifications,
      };
}

enum NotificationPermissionState {
  authorized,
  provisional,
  denied,
  notDetermined,
  unavailable,
}

extension NotificationPermissionStateX on NotificationPermissionState {
  bool get allowed =>
      this == NotificationPermissionState.authorized ||
      this == NotificationPermissionState.provisional;

  String get label => switch (this) {
        NotificationPermissionState.authorized => 'Notifications Allowed',
        NotificationPermissionState.provisional => 'Notifications Allowed',
        NotificationPermissionState.denied => 'Notifications Disabled',
        NotificationPermissionState.notDetermined => 'Notification permission not requested',
        NotificationPermissionState.unavailable => 'Notifications unavailable',
      };
}
