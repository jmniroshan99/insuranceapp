import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    final canView = controller.can(
      controller.isOwner
          ? AppPermission.viewOwnNotifications
          : AppPermission.viewAllNotifications,
    );
    if (!canView) {
      return const Center(
        child: LText('You do not have permission to perform this action.'),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: LText(
                  controller.isOwner
                      ? '${controller.unreadCount} unread'
                      : '${controller.notifications.length} notification records',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (controller.isOwner)
                TextButton.icon(
                  onPressed: controller.notifications.isEmpty
                      ? null
                      : controller.markAllRead,
                  icon: const Icon(Icons.done_all_rounded),
                  label: const LText('Mark all read'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (controller.notifications.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: LText('No notifications yet.')),
            ),
          for (final item in controller.notifications) ...[
            Builder(
              builder: (context) {
                final scheme = Theme.of(context).colorScheme;
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: item.isRead
                        ? scheme.surfaceContainerLow
                        : scheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _notificationColor(item.type).withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          _notificationIcon(item.type),
                          color: _notificationColor(item.type),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LText(
                              item.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 5),
                            LText(item.message),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 10,
                              runSpacing: 5,
                              children: [
                                LText(
                                  formatDate(item.createdAt),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                                if (!controller.isOwner)
                                  LText(
                                    'Delivered: ${item.deliveryCount}',
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                if (item.reminderDays != null)
                                  LText(
                                    item.reminderDays! < 0
                                        ? 'Expired alert'
                                        : '${item.reminderDays} day reminder',
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (controller.isOwner && !item.isRead)
                            IconButton(
                              tooltip: context.tr('Mark as read'),
                              onPressed: () => controller.markNotificationRead(item),
                              icon: const Icon(Icons.done_rounded),
                            ),
                          if (controller.can(AppPermission.resendNotifications) &&
                              item.policyId != null &&
                              item.reminderDays != null)
                            IconButton(
                              tooltip: context.tr('Resend reminder'),
                              onPressed: () async {
                                final ok = await controller.resendReminder(item.policyId!);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: LText(
                                        ok
                                            ? 'Reminder resend requested.'
                                            : (controller.actionError ??
                                                'Unable to resend reminder.'),
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.send_rounded),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}


IconData _notificationIcon(String type) {
  if (type == 'insurance_expiry') return Icons.schedule_rounded;
  if (type.startsWith('vehicle_')) return Icons.directions_car_rounded;
  if (type.startsWith('policy_')) return Icons.policy_rounded;
  if (type.contains('security') || type.contains('account') || type.contains('access')) {
    return Icons.security_rounded;
  }
  return Icons.notifications_active_rounded;
}

Color _notificationColor(String type) {
  if (type.contains('security') || type.contains('account') || type.contains('access')) {
    return AppColors.danger;
  }
  if (type == 'insurance_expiry') return AppColors.warning;
  return AppColors.electricBlue;
}
