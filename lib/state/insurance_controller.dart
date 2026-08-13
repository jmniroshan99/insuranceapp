import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../data/supabase_repository.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/insurance_policy.dart';
import '../models/security_activity.dart';
import '../models/vehicle.dart';
import '../security/permissions.dart';

class InsuranceController extends ChangeNotifier {
  InsuranceController({SupabaseRepository? repository})
      : _repository = repository ?? SupabaseRepository();

  static const int pageSize = 50;

  final SupabaseRepository _repository;
  final List<Vehicle> _vehicles = [];
  final List<InsurancePolicy> _policies = [];
  final List<AppNotification> _notifications = [];
  final List<AppUser> _directoryUsers = [];
  final List<LoginActivity> _loginActivities = [];
  final List<AuditLogEntry> _auditLogs = [];
  Set<AppPermission> _effectivePermissions = <AppPermission>{};
  Map<String, int> _metrics = const {};

  AppUser? _currentUser;
  bool _loading = true;
  bool _authLoading = false;
  bool _actionLoading = false;
  bool _compactMode = false;
  bool _animationsEnabled = true;
  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.dark;
  bool _hasMoreVehicles = false;
  bool _hasMorePolicies = false;
  bool _hasMoreUsers = false;
  bool _hasMoreLoginActivities = false;
  bool _hasMoreAuditLogs = false;
  String? _loginError;
  String? _actionError;
  StreamSubscription<AuthState>? _authSubscription;
  bool _disposed = false;

  bool get loading => _loading;
  bool get authLoading => _authLoading;
  bool get actionLoading => _actionLoading;
  bool get compactMode => _compactMode;
  bool get animationsEnabled => _animationsEnabled;
  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  bool get isSinhala => _locale.languageCode == 'si';
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isAuthenticated => _currentUser != null;
  AppUser? get currentUser => _currentUser;
  String? get loginError => _loginError;
  String? get actionError => _actionError;
  List<AppUser> get directoryUsers => List.unmodifiable(_directoryUsers);
  List<LoginActivity> get loginActivities => List.unmodifiable(_loginActivities);
  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);
  List<AppUser> get customerOwners => List.unmodifiable(
        _directoryUsers.where((u) => u.role == UserRole.vehicleOwner && u.isActive),
      );

  UserRole? get role => _currentUser?.role;
  bool get isOwner => role == UserRole.vehicleOwner;
  bool get isOfficer => role == UserRole.insuranceOfficer;
  bool get isAdmin => role == UserRole.administrator;

  bool can(AppPermission permission) {
    if (role == null) return false;
    if (permission.administratorOnly && !isAdmin) return false;
    if (_effectivePermissions.isNotEmpty) {
      return _effectivePermissions.contains(permission);
    }
    return RoleAccess.can(role, permission);
  }
  bool get canViewAllCustomers => can(AppPermission.viewCustomerOwners);
  bool get canManageUsers => can(AppPermission.viewAllUsers);
  bool get canAddVehicle => isAdmin && can(AppPermission.addCustomerVehicle);
  bool get canAddPolicy => can(AppPermission.createPolicies) && _vehicles.isNotEmpty;

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);
  List<InsurancePolicy> get policies => List.unmodifiable(_policies);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  Map<String, int> get metrics => Map.unmodifiable(_metrics);
  bool get hasMoreVehicles => _hasMoreVehicles;
  bool get hasMorePolicies => _hasMorePolicies;
  bool get hasMoreUsers => _hasMoreUsers;
  bool get hasMoreLoginActivities => _hasMoreLoginActivities;
  bool get hasMoreAuditLogs => _hasMoreAuditLogs;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  int metric(String key, int fallback) => _metrics[key] ?? fallback;
  int get ownerCount => metric(
        'vehicle_owners',
        _directoryUsers.where((u) => u.role == UserRole.vehicleOwner).length,
      );
  int get officerCount => metric(
        'insurance_officers',
        _directoryUsers.where((u) => u.role == UserRole.insuranceOfficer).length,
      );

  String get dashboardHeadline => switch (role) {
        UserRole.vehicleOwner => 'Your insurance, under control',
        UserRole.insuranceOfficer => 'Motor portfolio at a glance',
        UserRole.administrator => 'InsureDrive system overview',
        null => 'Vehicle insurance, simplified',
      };

  String get dashboardDescription => switch (role) {
        UserRole.vehicleOwner =>
          'Track your vehicles, policies, renewal requests and expiry alerts.',
        UserRole.insuranceOfficer =>
          'Manage customer vehicles and policies that need operational attention.',
        UserRole.administrator =>
          'Monitor users, access privileges, vehicles, policies and notification delivery.',
        null => 'Track vehicles and insurance policies.',
      };

  Future<void> initialize() async {
    await _loadUiPreferences();
    _loading = true;
    _loginError = null;
    _safeNotify();
    _listenToAuth();

    try {
      _currentUser = await _repository.restoreUser();
      if (_currentUser != null) {
        await _loadPermissions();
        if (!_currentUser!.isActive) {
          final status = _currentUser!.accountStatus;
          await _repository.signOut();
          _currentUser = null;
          _loginError = _accountStatusMessage(status);
          _clearData();
        } else {
          await _repository.recordSessionRestored();
          await _loadRemoteData();
        }
      } else {
        _clearData();
      }
    } catch (error) {
      _clearData();
      _loginError = _friendlyError(error);
    } finally {
      _loading = false;
      _safeNotify();
    }
  }

  void _listenToAuth() {
    _authSubscription ??= _repository.authStateChanges.listen(
      (state) async {
        if (_disposed) return;

        if (state.event == AuthChangeEvent.signedOut || state.session == null) {
          _currentUser = null;
          _clearData();
          _safeNotify();
          return;
        }

        final shouldRestore = state.event == AuthChangeEvent.initialSession ||
            state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.tokenRefreshed ||
            state.event == AuthChangeEvent.userUpdated;
        if (!shouldRestore || _authLoading) return;

        try {
          final restored = await _repository.restoreUser();
          if (restored == null || !restored.isActive) {
            await _repository.signOut();
            final status = restored?.accountStatus ?? AccountStatus.inactive;
            _currentUser = null;
            _clearData();
            _loginError = _accountStatusMessage(status);
            _safeNotify();
            return;
          }

          final identityChanged = _currentUser?.id != restored.id ||
              _currentUser?.role != restored.role;
          _currentUser = restored;
          await _loadPermissions();

          // initialize() owns the first data load. A later token refresh/sign-in
          // can recover an expired startup session without leaving the user stuck
          // on the login screen.
          if (!_loading &&
              (identityChanged || (_vehicles.isEmpty && _policies.isEmpty))) {
            await _loadRemoteData();
          }
          _safeNotify();
        } catch (error) {
          if (_disposed) return;
          _actionError = _friendlyError(error);
          _safeNotify();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_disposed) return;
        _actionError =
            'Unable to refresh your session. Check your internet connection.';
        _safeNotify();
      },
    );
  }

  Future<void> refreshData() async {
    if (_currentUser == null) return;
    try {
      await _loadRemoteData();
      _actionError = null;
    } catch (error) {
      _actionError = _friendlyError(error);
    }
    _safeNotify();
  }

  Future<bool> login(String email, String password) async {
    _authLoading = true;
    _loginError = null;
    _safeNotify();
    try {
      _currentUser = await _repository.signIn(email, password);
      await _loadPermissions();
      await _loadRemoteData();
      _loginError = null;
      return true;
    } catch (error) {
      _currentUser = null;
      _clearData();
      _loginError = _friendlyError(error);
      return false;
    } finally {
      _authLoading = false;
      _safeNotify();
    }
  }

  Future<void> logout() async {
    try {
      await _repository.signOut();
    } finally {
      _currentUser = null;
      _loginError = null;
      _actionError = null;
      _clearData();
      _safeNotify();
    }
  }

  void clearLoginError() {
    if (_loginError == null) return;
    _loginError = null;
    _safeNotify();
  }

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    _safeNotify();
  }

  Future<void> _loadPermissions() async {
    if (_currentUser == null) {
      _effectivePermissions = <AppPermission>{};
      return;
    }
    final remote = await _repository.loadEffectivePermissions();
    _effectivePermissions = remote == null
        ? RoleAccess.permissionsFor(_currentUser!.role)
        : remote;
  }

  Future<void> _loadRemoteData() async {
    _vehicles.clear();
    _policies.clear();
    _notifications.clear();
    _directoryUsers.clear();

    final futures = <Future<dynamic>>[
      _repository.loadVehicles(limit: pageSize),
      _repository.loadPolicies(limit: pageSize),
      _repository.loadNotificationHistory(),
      _repository.loadDashboardMetrics(),
    ];
    if (can(AppPermission.viewCustomerOwners) || can(AppPermission.viewAllUsers)) {
      futures.add(_repository.loadProfiles(limit: pageSize));
    }

    final results = await Future.wait(futures);
    final vehicles = results[0] as List<Vehicle>;
    final policies = results[1] as List<InsurancePolicy>;
    final notifications = results[2] as List<AppNotification>;
    _metrics = results[3] as Map<String, int>;

    _vehicles.addAll(vehicles);
    _policies.addAll(policies);
    _notifications.addAll(notifications);
    _hasMoreVehicles = vehicles.length == pageSize;
    _hasMorePolicies = policies.length == pageSize;

    if (results.length > 4) {
      final users = results[4] as List<AppUser>;
      _directoryUsers.addAll(users);
      _hasMoreUsers = users.length == pageSize;
    } else {
      _hasMoreUsers = false;
    }

    _generateExpiryNotifications(DateTime.now());
  }

  Future<void> loadMoreVehicles() async {
    if (!_hasMoreVehicles || _actionLoading) return;
    _actionLoading = true;
    _safeNotify();
    try {
      final next = await _repository.loadVehicles(
        offset: _vehicles.length,
        limit: pageSize,
      );
      _vehicles.addAll(next);
      _hasMoreVehicles = next.length == pageSize;
      _actionError = null;
    } catch (error) {
      _actionError = _friendlyError(error);
    } finally {
      _actionLoading = false;
      _safeNotify();
    }
  }

  Future<void> loadMorePolicies() async {
    if (!_hasMorePolicies || _actionLoading) return;
    _actionLoading = true;
    _safeNotify();
    try {
      final next = await _repository.loadPolicies(
        offset: _policies.length,
        limit: pageSize,
      );
      _policies.addAll(next);
      _hasMorePolicies = next.length == pageSize;
      _generateExpiryNotifications(DateTime.now());
      _actionError = null;
    } catch (error) {
      _actionError = _friendlyError(error);
    } finally {
      _actionLoading = false;
      _safeNotify();
    }
  }

  Future<void> loadMoreUsers() async {
    if (!_hasMoreUsers ||
        _actionLoading ||
        !(can(AppPermission.viewCustomerOwners) || can(AppPermission.viewAllUsers))) {
      return;
    }
    _actionLoading = true;
    _safeNotify();
    try {
      final next = await _repository.loadProfiles(
        offset: _directoryUsers.length,
        limit: pageSize,
      );
      _directoryUsers.addAll(next);
      _hasMoreUsers = next.length == pageSize;
      _actionError = null;
    } catch (error) {
      _actionError = _friendlyError(error);
    } finally {
      _actionLoading = false;
      _safeNotify();
    }
  }

  void _clearData() {
    _vehicles.clear();
    _policies.clear();
    _notifications.clear();
    _directoryUsers.clear();
    _loginActivities.clear();
    _auditLogs.clear();
    _effectivePermissions = <AppPermission>{};
    _metrics = const {};
    _hasMoreVehicles = false;
    _hasMorePolicies = false;
    _hasMoreUsers = false;
    _hasMoreLoginActivities = false;
    _hasMoreAuditLogs = false;
  }

  void _generateExpiryNotifications(DateTime now) {
    for (final policy in _policies) {
      if (policy.state != PolicyState.active) continue;
      final days = policy.daysRemaining(now);
      if (days >= 0 && days <= AppConfig.reminderDays) {
        final exists = _notifications.any(
          (n) => n.policyId == policy.id && n.reminderDays == days,
        );
        if (!exists) {
          final vehicle = vehicleForOrNull(policy.vehicleId);
          if (vehicle == null) continue;
          _notifications.add(
            AppNotification(
              id: 'local-expiry-${policy.id}-$days',
              title: days == 0 ? 'Insurance expires today' : 'Insurance expiring soon',
              message: days == 0
                  ? '${vehicle.registrationNumber} insurance expires today.'
                  : '${vehicle.registrationNumber} insurance expires in $days day${days == 1 ? '' : 's'}.',
              createdAt: now,
              policyId: policy.id,
              ownerId: policy.ownerId,
              reminderDays: days,
            ),
          );
        }
      }
    }
    _notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Vehicle vehicleFor(String id) => _vehicles.firstWhere((v) => v.id == id);
  Vehicle? vehicleForOrNull(String id) {
    for (final vehicle in _vehicles) {
      if (vehicle.id == id) return vehicle;
    }
    return null;
  }

  InsurancePolicy? currentPolicyForVehicle(String vehicleId) {
    final matches = _policies
        .where((p) => p.vehicleId == vehicleId && p.state != PolicyState.voided)
        .toList()
      ..sort((a, b) => b.expiryDate.compareTo(a.expiryDate));
    return matches.isEmpty ? null : matches.first;
  }

  List<InsurancePolicy> get expiringSoon {
    final now = DateTime.now();
    final result = _policies
        .where((p) => p.status(now) == PolicyStatus.expiringSoon)
        .toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return result;
  }

  int get activeCount => metric(
        'active_policies',
        _policies.where((p) => p.status(DateTime.now()) == PolicyStatus.active).length,
      );
  int get expiredCount => metric(
        'expired_policies',
        _policies.where((p) => p.status(DateTime.now()) == PolicyStatus.expired).length,
      );
  int get expiringCount => metric('expiring_policies', expiringSoon.length);
  int get totalVehicleCount => metric('vehicles', _vehicles.length);
  int get totalPolicyCount => metric('policies', _policies.length);
  int get notificationCount => metric('notifications', _notifications.length);
  int get successfulLoginsToday => metric('successful_logins_today', 0);
  int get failedLoginsToday => metric('failed_logins_today', 0);

  DateTime? get nextExpiry {
    final active = _policies
        .where((p) => p.state == PolicyState.active && p.daysRemaining(DateTime.now()) >= 0)
        .toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return active.isEmpty ? null : active.first.expiryDate;
  }

  Future<bool> addVehicle(Vehicle draft) async {
    if (!isAdmin || !can(AppPermission.addCustomerVehicle)) {
      return _deny(message: 'You do not have permission to add vehicles.');
    }
    if (!_directoryUsers.any((u) =>
        u.id == draft.ownerId && u.role == UserRole.vehicleOwner && u.isActive)) {
      _actionError = 'Select an active Vehicle Owner before registering the vehicle.';
      _safeNotify();
      return false;
    }
    return _runAction(() async {
      final created = await _repository.addVehicle(draft);
      _vehicles.insert(0, created);
    });
  }

  Future<bool> updateVehicle(Vehicle vehicle) async {
    if (!isAdmin || !can(AppPermission.editAllVehicles)) return _deny();
    return _runAction(() async {
      final updated = await _repository.updateVehicle(vehicle);
      final index = _vehicles.indexWhere((item) => item.id == updated.id);
      if (index >= 0) _vehicles[index] = updated;
    });
  }

  Future<bool> setVehicleActive(String vehicleId, bool active) async {
    if (!can(AppPermission.deactivateVehicles)) return _deny();
    return _runAction(() async {
      await _repository.setVehicleActive(vehicleId, active);
      await refreshData();
    });
  }

  Future<bool> addPolicy(InsurancePolicy draft) async {
    if (!can(AppPermission.createPolicies)) return _deny();
    final vehicle = vehicleForOrNull(draft.vehicleId);
    if (vehicle == null) {
      _actionError = 'Select a valid customer vehicle.';
      _safeNotify();
      return false;
    }
    return _runAction(() async {
      final created = await _repository.addPolicy(draft, ownerId: vehicle.ownerId);
      _policies.insert(0, created);
      _generateExpiryNotifications(DateTime.now());
    });
  }

  Future<bool> updatePolicy(InsurancePolicy policy) async {
    if (!can(AppPermission.editPolicies)) return _deny();
    return _runAction(() async {
      final updated = await _repository.updatePolicy(policy);
      final index = _policies.indexWhere((item) => item.id == updated.id);
      if (index >= 0) _policies[index] = updated;
    });
  }

  Future<bool> renewPolicy(
    InsurancePolicy policy, {
    required String newPolicyNumber,
    required DateTime startDate,
    required DateTime expiryDate,
    required double premium,
  }) async {
    if (!can(AppPermission.renewPolicies)) return _deny();
    return _runAction(() async {
      await _repository.renewPolicy(
        policyId: policy.id,
        newPolicyNumber: newPolicyNumber,
        startDate: startDate,
        expiryDate: expiryDate,
        premium: premium,
      );
      await _loadRemoteData();
    });
  }

  Future<bool> requestRenewal(InsurancePolicy policy, {String? note}) async {
    if (!can(AppPermission.requestRenewal)) return _deny();
    return _runAction(() => _repository.requestRenewal(policy.id, note: note));
  }

  Future<bool> voidPolicy(String policyId) async {
    if (!can(AppPermission.voidPolicies)) return _deny();
    return _runAction(() async {
      await _repository.voidPolicy(policyId);
      await _loadRemoteData();
    });
  }

  Future<bool> createManagedUser({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
    required String province,
    required String district,
  }) async {
    if (!can(AppPermission.createUsers)) return _deny();
    return _runAction(() async {
      await _repository.createManagedUser(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        role: role,
        province: province,
        district: district,
      );
      await _loadRemoteData();
    });
  }

  Future<bool> updateManagedProfile({required AppUser profile}) async {
    if (!can(AppPermission.viewAllUsers)) return _deny();
    return _runAction(() async {
      final updated = await _repository.updateManagedProfile(profile: profile);
      final index = _directoryUsers.indexWhere((item) => item.id == profile.id);
      if (index >= 0) _directoryUsers[index] = updated;
      if (_currentUser?.id == profile.id) _currentUser = updated;
    });
  }

  Future<bool> setUserRole(AppUser user, UserRole role) async {
    if (!can(AppPermission.manageRoles)) return _deny();
    return _runAction(() async {
      await _repository.setUserRole(user.id, role);
      final index = _directoryUsers.indexWhere((item) => item.id == user.id);
      if (index >= 0) _directoryUsers[index] = user.copyWith(role: role);
    });
  }

  Future<bool> setUserStatus(AppUser user, AccountStatus status) async {
    if (!can(AppPermission.manageUserStatus)) return _deny();
    if (user.id == _currentUser?.id && status != AccountStatus.active) {
      _actionError = 'You cannot disable your own administrator account.';
      _safeNotify();
      return false;
    }
    return _runAction(() async {
      await _repository.setUserStatus(user.id, status);
      final index = _directoryUsers.indexWhere((item) => item.id == user.id);
      if (index >= 0) {
        _directoryUsers[index] = user.copyWith(accountStatus: status);
      }
    });
  }

  Future<bool> setUserActive(AppUser user, bool active) => setUserStatus(
        user,
        active ? AccountStatus.active : AccountStatus.inactive,
      );

  Future<bool> updateOwnProfile({required AppUser profile}) async {
    if (!can(AppPermission.editOwnProfile)) return _deny();
    if (profile.id != _currentUser?.id) return _deny();
    return _runAction(() async {
      _currentUser = await _repository.updateOwnProfile(profile: profile);
    });
  }

  Future<Map<AppPermission, bool>> loadPermissionOverridesForUser(AppUser user) async {
    if (!can(AppPermission.manageAccessPrivileges)) return const {};
    try {
      return await _repository.loadUserPermissionOverrides(user.id);
    } catch (error) {
      _actionError = _friendlyError(error);
      _safeNotify();
      return const {};
    }
  }

  Future<bool> setUserPermission(
    AppUser user,
    AppPermission permission,
    bool allowed,
  ) async {
    if (!can(AppPermission.manageAccessPrivileges)) return _deny();
    if (!permission.allowedForRole(user.role)) {
      _actionError = 'This permission cannot be assigned to the selected role.';
      _safeNotify();
      return false;
    }
    return _runAction(() async {
      await _repository.setUserPermission(user.id, permission, allowed);
      if (user.id == _currentUser?.id) await _loadPermissions();
    });
  }

  Future<bool> clearUserPermission(AppUser user, AppPermission permission) async {
    if (!can(AppPermission.manageAccessPrivileges)) return _deny();
    return _runAction(() async {
      await _repository.clearUserPermission(user.id, permission);
      if (user.id == _currentUser?.id) await _loadPermissions();
    });
  }

  Future<void> loadLoginActivities({bool reset = true}) async {
    if (!can(AppPermission.viewLoginActivities)) return;
    if (_actionLoading) return;
    _actionLoading = true;
    _safeNotify();
    try {
      if (reset) _loginActivities.clear();
      final next = await _repository.loadLoginActivities(
        offset: _loginActivities.length,
        limit: pageSize,
      );
      _loginActivities.addAll(next);
      _hasMoreLoginActivities = next.length == pageSize;
      _actionError = null;
    } catch (error) {
      _actionError = _friendlyError(error);
    } finally {
      _actionLoading = false;
      _safeNotify();
    }
  }

  Future<void> loadAuditLogs({bool reset = true}) async {
    if (!can(AppPermission.viewAuditLogs)) return;
    if (_actionLoading) return;
    _actionLoading = true;
    _safeNotify();
    try {
      if (reset) _auditLogs.clear();
      final next = await _repository.loadAuditLogs(
        offset: _auditLogs.length,
        limit: pageSize,
      );
      _auditLogs.addAll(next);
      _hasMoreAuditLogs = next.length == pageSize;
      _actionError = null;
    } catch (error) {
      _actionError = _friendlyError(error);
    } finally {
      _actionLoading = false;
      _safeNotify();
    }
  }

  Future<bool> resendReminder(String policyId) async {
    if (!can(AppPermission.resendNotifications)) return _deny();
    return _runAction(() async {
      await _repository.resendPolicyReminder(policyId);
      _notifications
        ..clear()
        ..addAll(await _repository.loadNotificationHistory());
    });
  }

  Future<void> markAllRead() async {
    final unread = _notifications.where((n) => !n.isRead).toList();
    if (unread.isEmpty) return;
    if (isOwner) {
      try {
        await _repository.markNotificationsRead(
          unread.where((n) => !n.id.startsWith('local-')).map((n) => n.id),
        );
      } catch (error) {
        _actionError = _friendlyError(error);
      }
    }
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _safeNotify();
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    _actionLoading = true;
    _actionError = null;
    _safeNotify();
    try {
      await action();
      _actionError = null;
      return true;
    } catch (error) {
      _actionError = _friendlyError(error);
      return false;
    } finally {
      _actionLoading = false;
      _safeNotify();
    }
  }

  bool _deny({String message = 'You do not have permission to perform this action.'}) {
    _actionError = message;
    _safeNotify();
    return false;
  }


  Future<void> _loadUiPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('ui_language') ?? 'en';
      _locale = languageCode == 'si' ? const Locale('si') : const Locale('en');
      final savedTheme = prefs.getString('ui_theme') ?? 'dark';
      _themeMode = savedTheme == 'light' ? ThemeMode.light : ThemeMode.dark;
      _compactMode = prefs.getBool('compact_mode') ?? _compactMode;
      _animationsEnabled = prefs.getBool('animations_enabled') ?? _animationsEnabled;
    } catch (_) {
      // UI preferences are optional. Safe defaults remain available if storage
      // is unavailable on a platform.
    }
  }

  Future<void> setLanguage(Locale locale) async {
    final normalized = locale.languageCode == 'si'
        ? const Locale('si')
        : const Locale('en');
    if (_locale == normalized) return;
    _locale = normalized;
    _safeNotify();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ui_language', normalized.languageCode);
    } catch (_) {}
  }

  Future<void> toggleLanguage() async {
    await setLanguage(isSinhala ? const Locale('en') : const Locale('si'));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final normalized = mode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark;
    if (_themeMode == normalized) return;
    _themeMode = normalized;
    _safeNotify();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ui_theme', normalized == ThemeMode.light ? 'light' : 'dark');
    } catch (_) {}
  }

  Future<void> toggleThemeMode() async {
    await setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  void toggleCompactMode(bool value) {
    _compactMode = value;
    _safeNotify();
    SharedPreferences.getInstance().then((prefs) => prefs.setBool('compact_mode', value));
  }

  void toggleAnimations(bool value) {
    _animationsEnabled = value;
    _safeNotify();
    SharedPreferences.getInstance().then((prefs) => prefs.setBool('animations_enabled', value));
  }

  String _accountStatusMessage(AccountStatus status) => switch (status) {
        AccountStatus.suspended =>
          'Your account has been suspended. Please contact the system administrator.',
        AccountStatus.inactive => 'Your account is currently inactive.',
        AccountStatus.active => '',
      };

  String _friendlyError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('invalid login credentials')) return 'Invalid email or password.';
    if (text.contains('email not confirmed')) return 'Please confirm your email before signing in.';
    if (text.contains('account suspended')) {
      return 'Your account has been suspended. Please contact the system administrator.';
    }
    if (text.contains('account inactive') || text.contains('banned')) {
      return 'Your account is currently inactive.';
    }
    if (text.contains('failed host lookup') ||
        text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('network')) {
      return 'Unable to connect. Please check your internet connection.';
    }
    if (text.contains('duplicate key') || text.contains('23505')) {
      if (text.contains('registration')) return 'This vehicle registration number already exists for the owner.';
      if (text.contains('policy')) return 'This policy number already exists for the owner.';
      return 'This record already exists.';
    }
    if (text.contains('valid_policy_dates') || text.contains('expiry')) {
      return 'The policy expiry date must be on or after the start date.';
    }
    if (text.contains('row-level security') ||
        text.contains('permission') ||
        text.contains('administrator access required')) {
      return 'You do not have permission to perform this action.';
    }
    return 'Unable to complete the request. Please try again.';
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}
