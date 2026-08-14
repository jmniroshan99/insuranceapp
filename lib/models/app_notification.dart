class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    this.policyId,
    this.vehicleId,
    this.type = 'general',
    this.priority = 'normal',
    this.ownerId,
    this.reminderDays,
    this.deliveryCount = 0,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final DateTime createdAt;
  final String? policyId;
  final String? vehicleId;
  final String type;
  final String priority;
  final String? ownerId;
  final int? reminderDays;
  final int deliveryCount;
  final bool isRead;

  AppNotification copyWith({bool? isRead, int? deliveryCount}) => AppNotification(
        id: id,
        title: title,
        message: message,
        createdAt: createdAt,
        policyId: policyId,
        vehicleId: vehicleId,
        type: type,
        priority: priority,
        ownerId: ownerId,
        reminderDays: reminderDays,
        deliveryCount: deliveryCount ?? this.deliveryCount,
        isRead: isRead ?? this.isRead,
      );
}
