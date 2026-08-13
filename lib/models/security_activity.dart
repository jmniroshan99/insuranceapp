class LoginActivity {
  const LoginActivity({
    required this.id,
    required this.eventType,
    required this.success,
    required this.occurredAt,
    this.userId,
    this.email,
    this.platform,
    this.deviceType,
    this.browser,
    this.userAgent,
    this.ipAddress,
    this.failureReason,
  });

  final String id;
  final String? userId;
  final String? email;
  final String eventType;
  final bool success;
  final DateTime occurredAt;
  final String? platform;
  final String? deviceType;
  final String? browser;
  final String? userAgent;
  final String? ipAddress;
  final String? failureReason;

  String get title => switch (eventType) {
        'login_success' => 'Successful login',
        'login_failed' => 'Failed login',
        'logout' => 'Logout',
        'session_restored' => 'Session restored',
        'password_reset_requested' => 'Password reset requested',
        'account_suspended_login_attempt' => 'Suspended account login attempt',
        _ => eventType.replaceAll('_', ' '),
      };
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.createdAt,
    this.actorUserId,
    this.actorEmail,
    this.targetUserId,
    this.targetEmail,
    this.entityType,
    this.entityId,
    this.metadata = const <String, dynamic>{},
  });

  final String id;
  final String? actorUserId;
  final String? actorEmail;
  final String? targetUserId;
  final String? targetEmail;
  final String action;
  final String? entityType;
  final String? entityId;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  String get displayAction => action
      .toLowerCase()
      .split('_')
      .map((part) => part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
