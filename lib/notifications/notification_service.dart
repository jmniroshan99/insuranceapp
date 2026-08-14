import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app_settings/app_settings.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/supabase_repository.dart';
import '../firebase_options.dart';
import '../models/notification_preferences.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {
    // FlutterFire project configuration may not have been generated yet.
  }
}

class NotificationNavigationRequest {
  const NotificationNavigationRequest({
    required this.type,
    this.policyId,
    this.vehicleId,
  });

  final String type;
  final String? policyId;
  final String? vehicleId;

  String get routeId => switch (type) {
        'insurance_expiry' ||
        'policy_created' ||
        'policy_updated' ||
        'policy_renewed' ||
        'policy_voided' =>
          'policies',
        'vehicle_assigned' || 'vehicle_updated' => 'vehicles',
        'revenue_licence_expiry' || 'emission_expiry' || 'fitness_expiry' || 'vehicle_compliance' => 'compliance',
        'security_alert' ||
        'account_status_changed' ||
        'access_changed' =>
          'profile',
        _ => 'notifications',
      };
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const _explainerSeenKey = 'notification_explainer_seen_v1';
  static const _deviceIdKey = 'insuredrive_device_id';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final StreamController<NotificationNavigationRequest> _navigationController =
      StreamController<NotificationNavigationRequest>.broadcast();
  final StreamController<void> _receivedController = StreamController<void>.broadcast();

  Stream<NotificationNavigationRequest> get navigationRequests =>
      _navigationController.stream;
  Stream<void> get receivedEvents => _receivedController.stream;

  bool _firebaseReady = false;
  bool _initialized = false;
  String? _attachedUserId;
  String? _currentToken;
  SupabaseRepository? _repository;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  NotificationNavigationRequest? _pendingInitialNavigation;

  bool get isReady => _firebaseReady && _initialized && !kIsWeb;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) {
      _initialized = true;
      return;
    }

    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _firebaseReady = true;
    } catch (error) {
      debugPrint('InsureDrive notifications: Firebase is not configured: $error');
      _initialized = true;
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const android = AndroidInitializationSettings('ic_stat_insuredrive');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: android, iOS: ios);

    await _local.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    await _createAndroidChannels();

    // A foreground push is displayed as a local notification. If the user taps
    // that notification after the app has later been terminated, recover its
    // payload here so navigation is not lost on cold start.
    try {
      final localLaunch = await _local.getNotificationAppLaunchDetails();
      final localResponse = localLaunch?.notificationResponse;
      final localPayload = localResponse?.payload;
      if (localLaunch?.didNotificationLaunchApp == true &&
          localPayload != null &&
          localPayload.isNotEmpty) {
        final decoded = jsonDecode(localPayload);
        if (decoded is Map) {
          _pendingInitialNavigation =
              _requestFromData(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {}

    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );

    _foregroundSubscription = FirebaseMessaging.onMessage.listen(_showForeground);
    _openedSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteTap);

    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null && _pendingInitialNavigation == null) {
        _pendingInitialNavigation = _requestFromData(initial.data);
      }
    } catch (_) {}

    _initialized = true;
  }

  Future<void> _createAndroidChannels() async {
    final android = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    const channels = <AndroidNotificationChannel>[
      AndroidNotificationChannel(
        'insurance_reminders',
        'Insurance Reminders',
        description: 'Insurance expiry and renewal reminders.',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'vehicle_updates',
        'Vehicle Updates',
        description: 'Vehicle assignment and important vehicle changes.',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'vehicle_compliance',
        'Vehicle Compliance',
        description: 'Revenue Licence, emission and fitness certificate reminders.',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'security_alerts',
        'Security Alerts',
        description: 'Important account and security notifications.',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'general_notifications',
        'General Notifications',
        description: 'Other InsureDrive notifications.',
        importance: Importance.defaultImportance,
      ),
    ];

    for (final channel in channels) {
      await android.createNotificationChannel(channel);
    }
  }

  Future<NotificationPermissionState> permissionState() async {
    if (!isReady) return NotificationPermissionState.unavailable;
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      return _mapAuthorization(settings.authorizationStatus);
    } catch (_) {
      return NotificationPermissionState.unavailable;
    }
  }

  Future<NotificationPermissionState> requestPermission() async {
    if (!isReady) return NotificationPermissionState.unavailable;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      await markExplainerSeen();
      if (_mapAuthorization(settings.authorizationStatus).allowed) {
        await _registerTokenIfPossible();
      }
      return _mapAuthorization(settings.authorizationStatus);
    } catch (_) {
      return NotificationPermissionState.unavailable;
    }
  }

  NotificationPermissionState _mapAuthorization(AuthorizationStatus status) =>
      switch (status) {
        AuthorizationStatus.authorized => NotificationPermissionState.authorized,
        AuthorizationStatus.provisional =>
          NotificationPermissionState.provisional,
        AuthorizationStatus.denied => NotificationPermissionState.denied,
        AuthorizationStatus.notDetermined =>
          NotificationPermissionState.notDetermined,
      };

  Future<bool> shouldShowExplainer() async {
    if (!isReady) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_explainerSeenKey) == true) return false;
    final state = await permissionState();
    return !state.allowed;
  }

  Future<void> markExplainerSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_explainerSeenKey, true);
  }

  Future<void> openNotificationSettings() async {
    if (kIsWeb) return;
    await AppSettings.openAppSettings(type: AppSettingsType.notification);
  }

  Future<void> attachAuthenticatedUser({
    required String userId,
    required SupabaseRepository repository,
  }) async {
    if (!isReady) return;
    if (_attachedUserId == userId && _repository == repository) {
      await _registerTokenIfPossible();
      return;
    }

    await detachAuthenticatedUser();
    _attachedUserId = userId;
    _repository = repository;
    await _registerTokenIfPossible();

    _tokenRefreshSubscription =
        FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      final previous = _currentToken;
      final repository = _repository;
      final userId = _attachedUserId;
      if (previous != null && previous != token && repository != null && userId != null) {
        try {
          await repository.deactivateDeviceToken(userId: userId, token: previous);
        } catch (_) {}
      }
      _currentToken = token;
      await _storeToken(token);
    });
  }

  Future<void> detachAuthenticatedUser({bool deactivateToken = true}) async {
    final repository = _repository;
    final userId = _attachedUserId;
    final token = _currentToken;

    if (deactivateToken && repository != null && userId != null && token != null) {
      try {
        // Remove the binding on logout/session switch so the same FCM token can
        // be safely associated with a different InsureDrive account later.
        await repository.deleteDeviceToken(userId: userId, token: token);
      } catch (_) {}
    }

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    _repository = null;
    _attachedUserId = null;
    _currentToken = null;
  }

  Future<void> _registerTokenIfPossible() async {
    if (_attachedUserId == null || _repository == null) return;
    final state = await permissionState();
    if (!state.allowed) return;

    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // Apple platforms may grant notification permission before APNs has
        // finished producing its token. Wait briefly; token refresh remains the
        // long-lived fallback, so this never becomes a polling loop.
        String? apnsToken;
        for (var attempt = 0; attempt < 5 && apnsToken == null; attempt++) {
          apnsToken = await FirebaseMessaging.instance.getAPNSToken();
          if (apnsToken == null) {
            await Future<void>.delayed(const Duration(milliseconds: 400));
          }
        }
        if (apnsToken == null) return;
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      _currentToken = token;
      await _storeToken(token);
    } catch (error) {
      debugPrint('InsureDrive notifications: token registration failed: $error');
    }
  }

  Future<void> _storeToken(String token) async {
    final repository = _repository;
    final userId = _attachedUserId;
    if (repository == null || userId == null) return;
    final deviceId = await _deviceId();
    await repository.upsertDeviceToken(
      userId: userId,
      token: token,
      platform: _platformName,
      deviceId: deviceId,
    );
  }

  Future<String> _deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final random = Random.secure();
    final id = 'device_${DateTime.now().microsecondsSinceEpoch}_${random.nextInt(1 << 31)}';
    await prefs.setString(_deviceIdKey, id);
    return id;
  }

  String get _platformName => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'android',
        TargetPlatform.iOS => 'ios',
        _ => 'web',
      };

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) return;

    final channelId = _channelFor(message.data);
    final high = channelId == 'insurance_reminders' ||
        channelId == 'vehicle_compliance' ||
        channelId == 'security_alerts';

    final android = AndroidNotificationDetails(
      channelId,
      _channelName(channelId),
      channelDescription: _channelDescription(channelId),
      importance: high ? Importance.high : Importance.defaultImportance,
      priority: high ? Priority.high : Priority.defaultPriority,
      icon: 'ic_stat_insuredrive',
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _local.show(
      id: _notificationId(message),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
      payload: jsonEncode(message.data),
    );
    _receivedController.add(null);
  }

  int _notificationId(RemoteMessage message) {
    final source = message.messageId ??
        '${message.data['type']}-${message.sentTime?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch}';
    return source.hashCode & 0x7fffffff;
  }

  String _channelFor(Map<String, dynamic> data) {
    final explicit = data['channel_id']?.toString();
    if (explicit == 'insurance_reminders' ||
        explicit == 'vehicle_updates' ||
        explicit == 'vehicle_compliance' ||
        explicit == 'security_alerts' ||
        explicit == 'general_notifications') {
      return explicit!;
    }
    final type = data['type']?.toString() ?? '';
    if (type == 'insurance_expiry') return 'insurance_reminders';
    if (type == 'revenue_licence_expiry' || type == 'emission_expiry' || type == 'fitness_expiry') {
      return 'vehicle_compliance';
    }
    if (type.startsWith('vehicle_')) return 'vehicle_updates';
    if (type.contains('security') ||
        type.contains('account') ||
        type.contains('access')) {
      return 'security_alerts';
    }
    return 'general_notifications';
  }

  String _channelName(String id) => switch (id) {
        'insurance_reminders' => 'Insurance Reminders',
        'vehicle_updates' => 'Vehicle Updates',
        'vehicle_compliance' => 'Vehicle Compliance',
        'security_alerts' => 'Security Alerts',
        _ => 'General Notifications',
      };

  String _channelDescription(String id) => switch (id) {
        'insurance_reminders' => 'Insurance expiry and renewal reminders.',
        'vehicle_updates' => 'Vehicle assignment and important vehicle changes.',
        'vehicle_compliance' => 'Revenue Licence, emission and fitness reminders.',
        'security_alerts' => 'Important account and security notifications.',
        _ => 'Other InsureDrive notifications.',
      };

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      _navigationController.add(const NotificationNavigationRequest(type: 'general'));
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        _emitNavigation(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      _navigationController.add(const NotificationNavigationRequest(type: 'general'));
    }
  }

  void _handleRemoteTap(RemoteMessage message) {
    _receivedController.add(null);
    _emitNavigation(message.data);
  }

  NotificationNavigationRequest? takePendingInitialNavigation() {
    final pending = _pendingInitialNavigation;
    _pendingInitialNavigation = null;
    return pending;
  }

  NotificationNavigationRequest _requestFromData(Map<String, dynamic> data) =>
      NotificationNavigationRequest(
        type: data['type']?.toString() ?? 'general',
        policyId: data['policy_id']?.toString(),
        vehicleId: data['vehicle_id']?.toString(),
      );

  void _emitNavigation(Map<String, dynamic> data) {
    _navigationController.add(_requestFromData(data));
  }

  Future<void> dispose() async {
    await detachAuthenticatedUser(deactivateToken: false);
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _receivedController.close();
    await _navigationController.close();
  }
}
