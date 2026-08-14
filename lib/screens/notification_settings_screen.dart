import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/notification_preferences.dart';
import '../state/insurance_controller.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({
    super.key,
    required this.controller,
  });

  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    final prefs = controller.notificationPreferences;
    final permission = controller.notificationPermissionState;
    final allowed = permission.allowed;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        LText(
          'Notification Settings',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const LText(
          'Choose which InsureDrive alerts you want to receive on this device.',
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      allowed
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_rounded,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LText(
                            permission.label,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 3),
                          LText(
                            controller.notificationServiceReady
                                ? (allowed
                                    ? 'Important authorized notifications can be delivered to this device.'
                                    : 'Allow notifications to receive insurance, vehicle and security alerts.')
                                : 'Firebase notifications are not configured on this build yet.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: controller.notificationBusy ||
                              !controller.notificationServiceReady ||
                              allowed
                          ? null
                          : () async {
                              final result =
                                  await controller.requestNotificationPermission();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: LText(result.allowed
                                        ? 'Notifications enabled successfully.'
                                        : 'Notifications are disabled in device settings.'),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const LText('Enable Notifications'),
                    ),
                    OutlinedButton.icon(
                      onPressed: controller.notificationServiceReady
                          ? controller.openDeviceNotificationSettings
                          : null,
                      icon: const Icon(Icons.settings_rounded),
                      label: const LText('Open Settings'),
                    ),
                    IconButton(
                      tooltip: context.tr('Refresh notification status'),
                      onPressed: controller.refreshNotificationPermissionState,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        LText(
          'Notification Categories',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        _PreferenceSwitch(
          icon: Icons.policy_rounded,
          title: 'Insurance Reminders',
          subtitle: '10, 7, 3 and 1 day reminders, expiry day and expired follow-up.',
          value: prefs.insuranceReminders,
          onChanged: (value) => controller.updateNotificationPreferences(
            prefs.copyWith(insuranceReminders: value),
          ),
        ),
        _PreferenceSwitch(
          icon: Icons.directions_car_rounded,
          title: 'Vehicle Updates',
          subtitle: 'Vehicle assignment, Revenue Licence, emission and fitness reminders.',
          value: prefs.vehicleUpdates,
          onChanged: (value) => controller.updateNotificationPreferences(
            prefs.copyWith(vehicleUpdates: value),
          ),
        ),
        _PreferenceSwitch(
          icon: Icons.fact_check_rounded,
          title: 'Policy Updates',
          subtitle: 'Policy creation, renewal, update and status changes.',
          value: prefs.policyUpdates,
          onChanged: (value) => controller.updateNotificationPreferences(
            prefs.copyWith(policyUpdates: value),
          ),
        ),
        _PreferenceSwitch(
          icon: Icons.security_rounded,
          title: 'Security Alerts',
          subtitle: 'Important account, access and security changes.',
          value: prefs.securityAlerts,
          onChanged: (value) => controller.updateNotificationPreferences(
            prefs.copyWith(securityAlerts: value),
          ),
        ),
        _PreferenceSwitch(
          icon: Icons.notifications_none_rounded,
          title: 'General Notifications',
          subtitle: 'Other non-urgent InsureDrive information.',
          value: prefs.generalNotifications,
          onChanged: (value) => controller.updateNotificationPreferences(
            prefs.copyWith(generalNotifications: value),
          ),
        ),
        if (controller.isAdmin) ...[
          const Divider(height: 30),
          LText(
            'Notification Test',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const LText(
            'Tests are delivered only to the current authenticated administrator account.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: controller.notificationBusy
                    ? null
                    : () => _sendTest(context, 'insurance_expiry'),
                icon: const Icon(Icons.schedule_rounded),
                label: const LText('Test Insurance Reminder'),
              ),
              OutlinedButton.icon(
                onPressed: controller.notificationBusy
                    ? null
                    : () => _sendTest(context, 'vehicle_assigned'),
                icon: const Icon(Icons.directions_car_rounded),
                label: const LText('Test Vehicle Assignment'),
              ),
              OutlinedButton.icon(
                onPressed: controller.notificationBusy
                    ? null
                    : () => _sendTest(context, 'security_alert'),
                icon: const Icon(Icons.security_rounded),
                label: const LText('Test Security Alert'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        const Card(
          child: ListTile(
            leading: Icon(Icons.lock_outline_rounded),
            title: LText('Notification Privacy'),
            subtitle: LText(
              'Push notifications use short, privacy-conscious messages. Sensitive details are loaded only after authentication and RLS checks inside InsureDrive.',
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sendTest(BuildContext context, String type) async {
    final ok = await controller.sendNotificationTest(type);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(ok
            ? 'Test notification requested.'
            : (controller.actionError ?? 'Unable to send test notification.')),
      ),
    );
  }
}

class _PreferenceSwitch extends StatelessWidget {
  const _PreferenceSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      secondary: Icon(icon),
      value: value,
      onChanged: onChanged,
      title: LText(title),
      subtitle: LText(subtitle),
    );
  }
}
