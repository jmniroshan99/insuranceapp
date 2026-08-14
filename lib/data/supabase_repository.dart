import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/insurance_policy.dart';
import '../models/notification_preferences.dart';
import '../models/security_activity.dart';
import '../models/vehicle.dart';
import '../models/vehicle_compliance.dart';
import '../security/permissions.dart';

class SupabaseRepository {
  SupabaseRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  User? get authUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  static const _profileColumns =
      'id, full_name, email, phone, role, province, district, is_active, account_status, '
      'nic_number, date_of_birth, gender, alternative_phone, address_line_1, address_line_2, '
      'city, postal_code, preferred_language, emergency_contact_name, emergency_contact_number, '
      'profile_photo_url, created_at, updated_at, last_activity_at';

  static const _vehicleColumns =
      'id, user_id, owner_name, registration_number, vehicle_type, make, model, manufacture_year, '
      'chassis_number, engine_number, province, district, fuel_type, color, registration_date, '
      'is_active, owner_assigned_at, created_at';

  Future<AppUser?> restoreUser() async {
    if (_client.auth.currentSession == null) return null;
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _loadProfileForAuthUser(user);
  }

  Future<AppUser> signIn(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final response = await _client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AuthException('Unable to sign in.');
      final profile = await _loadProfileForAuthUser(user);

      if (profile.accountStatus == AccountStatus.suspended) {
        await recordAuthActivity(
          eventType: 'account_suspended_login_attempt',
          success: false,
          attemptedEmail: normalizedEmail,
          failureReason: 'Account suspended',
        );
        await _client.auth.signOut();
        throw const AuthException('Account suspended');
      }
      if (!profile.isActive) {
        await recordAuthActivity(
          eventType: 'login_failed',
          success: false,
          attemptedEmail: normalizedEmail,
          failureReason: 'Account inactive',
        );
        await _client.auth.signOut();
        throw const AuthException('Account inactive');
      }

      await recordAuthActivity(
        eventType: 'login_success',
        success: true,
        attemptedEmail: normalizedEmail,
      );
      return profile;
    } catch (error) {
      final text = error.toString().toLowerCase();
      if (!text.contains('account suspended') && !text.contains('account inactive')) {
        await recordAuthActivity(
          eventType: 'login_failed',
          success: false,
          attemptedEmail: normalizedEmail,
          failureReason: 'Authentication failed',
        );
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    await recordAuthActivity(eventType: 'logout', success: true);
    await _client.auth.signOut();
  }

  Future<void> recordSessionRestored() =>
      recordAuthActivity(eventType: 'session_restored', success: true);

  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
    required String deviceId,
  }) async {
    if (_client.auth.currentUser?.id != userId) {
      throw StateError('Device token can only be registered for the signed-in user.');
    }
    await _client.rpc('register_device_token', params: {
      'p_token': token,
      'p_platform': platform,
      'p_device_id': deviceId,
    });
  }

  Future<void> deactivateDeviceToken({
    required String userId,
    required String token,
  }) async {
    await _client
        .from('device_tokens')
        .update({
          'is_active': false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId)
        .eq('token', token);
  }

  Future<void> deleteDeviceToken({
    required String userId,
    required String token,
  }) async {
    if (_client.auth.currentUser?.id != userId) return;
    await _client.rpc('unregister_device_token', params: {'p_token': token});
  }

  Future<NotificationPreferences> loadNotificationPreferences(String userId) async {
    final row = await _client
        .from('notification_preferences')
        .select(
          'insurance_reminders, vehicle_updates, policy_updates, security_alerts, general_notifications',
        )
        .eq('user_id', userId)
        .maybeSingle();
    return NotificationPreferences.fromMap(
      row == null ? null : Map<String, dynamic>.from(row),
    );
  }

  Future<void> saveNotificationPreferences(
    String userId,
    NotificationPreferences preferences,
  ) async {
    await _client.from('notification_preferences').upsert({
      'user_id': userId,
      ...preferences.toMap(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  Future<void> sendNotificationTest(String type) async {
    final response = await _client.functions.invoke(
      'send-push-notification',
      body: {'event_type': type, 'test': true},
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> sendVehicleAssignmentNotification({
    required String ownerId,
    required String vehicleId,
  }) async {
    final response = await _client.functions.invoke(
      'send-push-notification',
      body: {
        'event_type': 'vehicle_assigned',
        'target_user_id': ownerId,
        'vehicle_id': vehicleId,
      },
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> sendPolicyEventNotification({
    required String eventType,
    required String policyId,
  }) async {
    final response = await _client.functions.invoke(
      'send-push-notification',
      body: {
        'event_type': eventType,
        'policy_id': policyId,
      },
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> sendSecurityEventNotification({
    required String eventType,
    required String targetUserId,
  }) async {
    final response = await _client.functions.invoke(
      'send-push-notification',
      body: {
        'event_type': eventType,
        'target_user_id': targetUserId,
      },
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> recordAuthActivity({
    required String eventType,
    required bool success,
    String? attemptedEmail,
    String? failureReason,
  }) async {
    try {
      await _client.functions.invoke(
        'record-login-activity',
        body: {
          'event_type': eventType,
          'success': success,
          if (attemptedEmail != null) 'attempted_email': attemptedEmail,
          if (failureReason != null) 'failure_reason': failureReason,
        },
      );
    } catch (_) {
      // Audit transport must never prevent a user from signing in or out.
    }
  }

  Future<AppUser> _loadProfileForAuthUser(User user) async {
    final row = await _client
        .from('profiles')
        .select(_profileColumns)
        .eq('id', user.id)
        .single();
    return _userFromRow(Map<String, dynamic>.from(row), authEmail: user.email);
  }

  Future<List<AppUser>> loadProfiles({int offset = 0, int limit = 50}) async {
    final rows = await _client
        .from('profiles')
        .select(_profileColumns)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return (rows as List)
        .map((row) => _userFromRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  }

  Future<List<AppUser>> searchActiveVehicleOwners({
    String query = '',
    int offset = 0,
    int limit = 20,
  }) async {
    var request = _client
        .from('profiles')
        .select(_profileColumns)
        .eq('role', 'vehicle_owner')
        .eq('is_active', true)
        .eq('account_status', 'active');

    final normalized = query.trim();
    if (normalized.isNotEmpty) {
      final safe = normalized.replaceAll(',', ' ').replaceAll('(', ' ').replaceAll(')', ' ');
      request = request.or(
        'full_name.ilike.%$safe%,nic_number.ilike.%$safe%,phone.ilike.%$safe%,email.ilike.%$safe%',
      );
    }

    final rows = await request
        .order('full_name')
        .range(offset, offset + limit - 1);
    return (rows as List)
        .map((row) => _userFromRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  }

  Future<Set<AppPermission>?> loadEffectivePermissions() async {
    try {
      final result = await _client.rpc('get_effective_permissions');
      final permissions = <AppPermission>{};
      if (result is List) {
        for (final item in result) {
          final key = item is Map
              ? item['permission_key']?.toString()
              : item?.toString();
          if (key == null) continue;
          final permission = AppPermissionX.fromKey(key);
          if (permission != null) permissions.add(permission);
        }
      }
      return permissions;
    } catch (_) {
      return null;
    }
  }

  Future<Map<AppPermission, bool>> loadUserPermissionOverrides(String userId) async {
    final rows = await _client
        .from('user_permissions')
        .select('permission_key, allowed')
        .eq('user_id', userId)
        .order('permission_key');
    final result = <AppPermission, bool>{};
    for (final row in rows as List) {
      final data = Map<String, dynamic>.from(row as Map);
      final permission = AppPermissionX.fromKey(data['permission_key'].toString());
      if (permission != null) result[permission] = data['allowed'] == true;
    }
    return result;
  }

  Future<void> setUserPermission(
    String userId,
    AppPermission permission,
    bool allowed,
  ) async {
    await _client.rpc('admin_set_user_permission', params: {
      'target_user_id': userId,
      'target_permission_key': permission.key,
      'new_allowed': allowed,
    });
  }

  Future<void> clearUserPermission(String userId, AppPermission permission) async {
    await _client.rpc('admin_remove_user_permission', params: {
      'target_user_id': userId,
      'target_permission_key': permission.key,
    });
  }

  Future<List<Vehicle>> loadVehicles({int offset = 0, int limit = 50}) async {
    final rows = await _client
        .from('vehicles')
        .select(_vehicleColumns)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return (rows as List)
        .map((row) => _vehicleFromRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  }

  Future<List<InsurancePolicy>> loadPolicies({int offset = 0, int limit = 50}) async {
    final rows = await _client
        .from('insurance_policies')
        .select(
          'id, user_id, vehicle_id, provider, policy_number, insurance_type, start_date, expiry_date, premium, document_path, renewed_from, policy_state, created_at',
        )
        .order('expiry_date')
        .range(offset, offset + limit - 1);
    return (rows as List)
        .map((row) => _policyFromRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  }

  Future<List<AppNotification>> loadNotificationHistory({int limit = 100}) async {
    final rows = await _client
        .from('notification_history')
        .select(
          'id, user_id, policy_id, vehicle_id, reminder_days, notification_type, priority, title, body, sent_at, delivery_count, read_at',
        )
        .order('sent_at', ascending: false)
        .limit(limit);
    return (rows as List).map((row) {
      final data = Map<String, dynamic>.from(row as Map);
      return AppNotification(
        id: data['id'] as String,
        title: (data['title'] ?? '').toString(),
        message: (data['body'] ?? '').toString(),
        createdAt: DateTime.parse(data['sent_at'].toString()).toLocal(),
        policyId: _nullableString(data['policy_id']),
        vehicleId: _nullableString(data['vehicle_id']),
        type: (data['notification_type'] ?? 'insurance_expiry').toString(),
        priority: (data['priority'] ?? 'normal').toString(),
        ownerId: _nullableString(data['user_id']),
        reminderDays: _toInt(data['reminder_days']),
        deliveryCount: _toInt(data['delivery_count']) ?? 0,
        isRead: data['read_at'] != null,
      );
    }).toList(growable: false);
  }

  Future<List<LoginActivity>> loadLoginActivities({
    int offset = 0,
    int limit = 50,
  }) async {
    final rows = await _client
        .from('login_activity')
        .select(
          'id, user_id, attempted_email, event_type, success, occurred_at, ip_address, user_agent, device_type, platform, browser, failure_reason',
        )
        .order('occurred_at', ascending: false)
        .range(offset, offset + limit - 1);
    return (rows as List).map((row) {
      final data = Map<String, dynamic>.from(row as Map);
      return LoginActivity(
        id: data['id'].toString(),
        userId: _nullableString(data['user_id']),
        email: _nullableString(data['attempted_email']),
        eventType: (data['event_type'] ?? '').toString(),
        success: data['success'] == true,
        occurredAt: DateTime.parse(data['occurred_at'].toString()).toLocal(),
        platform: _nullableString(data['platform']),
        deviceType: _nullableString(data['device_type']),
        browser: _nullableString(data['browser']),
        userAgent: _nullableString(data['user_agent']),
        ipAddress: _nullableString(data['ip_address']),
        failureReason: _nullableString(data['failure_reason']),
      );
    }).toList(growable: false);
  }

  Future<List<AuditLogEntry>> loadAuditLogs({int offset = 0, int limit = 50}) async {
    final rows = await _client
        .from('audit_logs')
        .select(
          'id, actor_user_id, target_user_id, action, entity_type, entity_id, metadata, created_at',
        )
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    final profiles = <String, String>{};
    for (final user in await loadProfiles(limit: 200)) {
      profiles[user.id] = user.email.isEmpty ? user.fullName : user.email;
    }

    return (rows as List).map((row) {
      final data = Map<String, dynamic>.from(row as Map);
      final actorId = _nullableString(data['actor_user_id']);
      final targetId = _nullableString(data['target_user_id']);
      final rawMetadata = data['metadata'];
      return AuditLogEntry(
        id: data['id'].toString(),
        actorUserId: actorId,
        actorEmail: actorId == null ? null : profiles[actorId],
        targetUserId: targetId,
        targetEmail: targetId == null ? null : profiles[targetId],
        action: (data['action'] ?? '').toString(),
        entityType: _nullableString(data['entity_type']),
        entityId: _nullableString(data['entity_id']),
        metadata: rawMetadata is Map
            ? Map<String, dynamic>.from(rawMetadata)
            : const <String, dynamic>{},
        createdAt: DateTime.parse(data['created_at'].toString()).toLocal(),
      );
    }).toList(growable: false);
  }

  Future<Map<String, int>> loadDashboardMetrics() async {
    try {
      final result = await _client.rpc('dashboard_metrics');
      final map = Map<String, dynamic>.from(result as Map);
      return map.map((key, value) => MapEntry(key, _toInt(value) ?? 0));
    } catch (_) {
      return const {};
    }
  }

  Future<Vehicle> addVehicle(Vehicle draft) async {
    final row = await _client
        .from('vehicles')
        .insert({
          'user_id': draft.ownerId,
          'owner_name': draft.ownerName,
          'registration_number': draft.registrationNumber,
          'vehicle_type': draft.vehicleType,
          'make': draft.make,
          'model': draft.model,
          'manufacture_year': draft.year,
          'chassis_number': draft.chassisNumber,
          'engine_number': draft.engineNumber,
          'province': draft.province,
          'district': draft.district,
          'fuel_type': draft.fuelType,
          'color': draft.color,
          'registration_date': draft.registrationDate == null
              ? null
              : _dateOnly(draft.registrationDate!),
        })
        .select(_vehicleColumns)
        .single();
    return _vehicleFromRow(Map<String, dynamic>.from(row));
  }

  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    final row = await _client
        .from('vehicles')
        .update({
          // Ownership is intentionally NOT editable through a normal table update.
          // It must go through assign_vehicle_owner(), which re-validates the
          // Administrator and target Vehicle Owner server-side.
          'registration_number': vehicle.registrationNumber,
          'vehicle_type': vehicle.vehicleType,
          'make': vehicle.make,
          'model': vehicle.model,
          'manufacture_year': vehicle.year,
          'chassis_number': vehicle.chassisNumber,
          'engine_number': vehicle.engineNumber,
          'province': vehicle.province,
          'district': vehicle.district,
          'fuel_type': vehicle.fuelType,
          'color': vehicle.color,
          'registration_date': vehicle.registrationDate == null
              ? null
              : _dateOnly(vehicle.registrationDate!),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', vehicle.id)
        .select(_vehicleColumns)
        .single();
    return _vehicleFromRow(Map<String, dynamic>.from(row));
  }

  Future<Vehicle> assignVehicleOwner({
    required String vehicleId,
    required String ownerId,
  }) async {
    final result = await _client.rpc('assign_vehicle_owner', params: {
      'target_vehicle_id': vehicleId,
      'target_owner_id': ownerId,
    });
    if (result is! Map) {
      throw StateError('Invalid vehicle assignment response.');
    }
    return _vehicleFromRow(Map<String, dynamic>.from(result));
  }

  Future<void> setVehicleActive(String vehicleId, bool active) async {
    await _client.rpc('admin_set_vehicle_active', params: {
      'target_vehicle_id': vehicleId,
      'new_active': active,
    });
  }

  Future<InsurancePolicy> addPolicy(
    InsurancePolicy draft, {
    required String ownerId,
  }) async {
    final row = await _client
        .from('insurance_policies')
        .insert({
          'user_id': ownerId,
          'vehicle_id': draft.vehicleId,
          'provider': draft.provider,
          'policy_number': draft.policyNumber,
          'insurance_type': draft.insuranceType,
          'start_date': _dateOnly(draft.startDate),
          'expiry_date': _dateOnly(draft.expiryDate),
          'premium': draft.premium,
          'currency_code': 'LKR',
          'document_path': draft.documentName,
        })
        .select()
        .single();
    return _policyFromRow(Map<String, dynamic>.from(row));
  }

  Future<InsurancePolicy> updatePolicy(InsurancePolicy policy) async {
    final row = await _client
        .from('insurance_policies')
        .update({
          'provider': policy.provider,
          'policy_number': policy.policyNumber,
          'insurance_type': policy.insuranceType,
          'start_date': _dateOnly(policy.startDate),
          'expiry_date': _dateOnly(policy.expiryDate),
          'premium': policy.premium,
          'document_path': policy.documentName,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', policy.id)
        .select()
        .single();
    return _policyFromRow(Map<String, dynamic>.from(row));
  }

  Future<void> renewPolicy({
    required String policyId,
    required String newPolicyNumber,
    required DateTime startDate,
    required DateTime expiryDate,
    required double premium,
  }) async {
    await _client.rpc('renew_policy', params: {
      'source_policy_id': policyId,
      'new_policy_number': newPolicyNumber,
      'new_start_date': _dateOnly(startDate),
      'new_expiry_date': _dateOnly(expiryDate),
      'new_premium': premium,
    });
  }

  Future<void> voidPolicy(String policyId) async {
    await _client.rpc('admin_void_policy', params: {'target_policy_id': policyId});
  }

  Future<void> requestRenewal(String policyId, {String? note}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Not authenticated');
    await _client.from('renewal_requests').insert({
      'user_id': user.id,
      'policy_id': policyId,
      'note': note,
    });
  }


  Future<List<RevenueLicence>> loadRevenueLicences({
    int offset = 0,
    int limit = 200,
  }) async {
    try {
      final rows = await _client
          .from('vehicle_revenue_licences')
          .select(
            'id, vehicle_id, licence_number, issue_date, expiry_date, source, verified_at, annual_fee, notes, created_at, updated_at',
          )
          .order('expiry_date', ascending: false)
          .range(offset, offset + limit - 1);
      return (rows as List)
          .map((row) => _revenueLicenceFromRow(
                Map<String, dynamic>.from(row as Map),
              ))
          .toList(growable: false);
    } catch (_) {
      return const <RevenueLicence>[];
    }
  }

  Future<List<EmissionCertificate>> loadEmissionCertificates({
    int offset = 0,
    int limit = 200,
  }) async {
    try {
      final rows = await _client
          .from('vehicle_emission_certificates')
          .select(
            'id, vehicle_id, certificate_number, provider, issue_date, expiry_date, is_required, created_at, updated_at',
          )
          .order('expiry_date', ascending: false)
          .range(offset, offset + limit - 1);
      return (rows as List)
          .map((row) => _emissionCertificateFromRow(
                Map<String, dynamic>.from(row as Map),
              ))
          .toList(growable: false);
    } catch (_) {
      return const <EmissionCertificate>[];
    }
  }

  Future<List<FitnessCertificate>> loadFitnessCertificates({
    int offset = 0,
    int limit = 200,
  }) async {
    try {
      final rows = await _client
          .from('vehicle_fitness_certificates')
          .select(
            'id, vehicle_id, certificate_number, issue_date, expiry_date, is_required, created_at, updated_at',
          )
          .order('expiry_date', ascending: false)
          .range(offset, offset + limit - 1);
      return (rows as List)
          .map((row) => _fitnessCertificateFromRow(
                Map<String, dynamic>.from(row as Map),
              ))
          .toList(growable: false);
    } catch (_) {
      return const <FitnessCertificate>[];
    }
  }

  Future<Set<DateTime>> loadSriLankaPublicHolidays() async {
    try {
      final rows = await _client
          .from('sri_lanka_public_holidays')
          .select('holiday_date');
      return (rows as List)
          .map((row) => DateTime.parse(
                (row as Map)['holiday_date'].toString(),
              ))
          .toSet();
    } catch (_) {
      return const <DateTime>{};
    }
  }

  Future<Map<String, double>> loadComplianceSettings() async {
    try {
      final rows = await _client
          .from('vehicle_compliance_settings')
          .select('setting_key, numeric_value');
      final result = <String, double>{};
      for (final row in rows as List) {
        final data = Map<String, dynamic>.from(row as Map);
        final key = data['setting_key']?.toString();
        if (key == null) continue;
        final raw = data['numeric_value'];
        if (raw != null) result[key] = _toDouble(raw);
      }
      return result;
    } catch (_) {
      return const <String, double>{};
    }
  }

  Future<void> saveComplianceSetting(String key, double value) async {
    await _client.from('vehicle_compliance_settings').upsert({
      'setting_key': key,
      'numeric_value': value,
      'updated_by': _client.auth.currentUser?.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'setting_key');
  }

  Future<RevenueLicence> saveRevenueLicence(RevenueLicence licence) async {
    final payload = {
      'vehicle_id': licence.vehicleId,
      'licence_number': licence.licenceNumber.trim(),
      'issue_date': _dateOnly(licence.issueDate),
      'expiry_date': _dateOnly(licence.expiryDate),
      'source': licence.source.databaseValue,
      'verified_at': licence.verifiedAt?.toUtc().toIso8601String(),
      'annual_fee': licence.annualFee,
      'notes': _nullIfEmpty(licence.notes),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final row = licence.id.isEmpty
        ? await _client
            .from('vehicle_revenue_licences')
            .insert(payload)
            .select()
            .single()
        : await _client
            .from('vehicle_revenue_licences')
            .update(payload)
            .eq('id', licence.id)
            .select()
            .single();
    return _revenueLicenceFromRow(Map<String, dynamic>.from(row));
  }

  Future<EmissionCertificate> saveEmissionCertificate(
    EmissionCertificate certificate,
  ) async {
    final payload = {
      'vehicle_id': certificate.vehicleId,
      'certificate_number': _nullIfEmpty(certificate.certificateNumber),
      'provider': _nullIfEmpty(certificate.provider),
      'issue_date': _dateOnly(certificate.issueDate),
      'expiry_date': _dateOnly(certificate.expiryDate),
      'is_required': certificate.required,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final row = certificate.id.isEmpty
        ? await _client
            .from('vehicle_emission_certificates')
            .insert(payload)
            .select()
            .single()
        : await _client
            .from('vehicle_emission_certificates')
            .update(payload)
            .eq('id', certificate.id)
            .select()
            .single();
    return _emissionCertificateFromRow(Map<String, dynamic>.from(row));
  }

  Future<FitnessCertificate> saveFitnessCertificate(
    FitnessCertificate certificate,
  ) async {
    final payload = {
      'vehicle_id': certificate.vehicleId,
      'certificate_number': _nullIfEmpty(certificate.certificateNumber),
      'issue_date': certificate.issueDate == null
          ? null
          : _dateOnly(certificate.issueDate!),
      'expiry_date': certificate.expiryDate == null
          ? null
          : _dateOnly(certificate.expiryDate!),
      'is_required': certificate.required,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final row = certificate.id.isEmpty
        ? await _client
            .from('vehicle_fitness_certificates')
            .insert(payload)
            .select()
            .single()
        : await _client
            .from('vehicle_fitness_certificates')
            .update(payload)
            .eq('id', certificate.id)
            .select()
            .single();
    return _fitnessCertificateFromRow(Map<String, dynamic>.from(row));
  }

  Future<AppUser> updateOwnProfile({
    required AppUser profile,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Not authenticated');
    final row = await _client
        .from('profiles')
        .update(_editableProfileMap(profile))
        .eq('id', user.id)
        .select(_profileColumns)
        .single();
    return _userFromRow(Map<String, dynamic>.from(row), authEmail: user.email);
  }

  Future<AppUser> updateManagedProfile({required AppUser profile}) async {
    final row = await _client
        .from('profiles')
        .update(_editableProfileMap(profile))
        .eq('id', profile.id)
        .select(_profileColumns)
        .single();
    return _userFromRow(Map<String, dynamic>.from(row), authEmail: profile.email);
  }

  Future<void> setUserRole(String userId, UserRole role) async {
    await _client.rpc('admin_set_user_role', params: {
      'target_user_id': userId,
      'new_role': role.databaseValue,
    });
  }

  Future<void> createManagedUser({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
    required String province,
    required String district,
  }) async {
    final response = await _client.functions.invoke(
      'admin-manage-users',
      body: {
        'action': 'create_user',
        'email': email.trim(),
        'password': password,
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'role': role.databaseValue,
        'province': province,
        'district': district,
      },
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> setUserStatus(String userId, AccountStatus status) async {
    final response = await _client.functions.invoke(
      'admin-manage-users',
      body: {
        'action': 'set_status',
        'user_id': userId,
        'status': status.databaseValue,
      },
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> setUserActive(String userId, bool active) => setUserStatus(
        userId,
        active ? AccountStatus.active : AccountStatus.inactive,
      );

  Future<void> resendPolicyReminder(String policyId) async {
    final response = await _client.functions.invoke(
      'send-policy-reminder',
      body: {'policy_id': policyId},
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError(_functionMessage(response.data));
    }
  }

  Future<void> markNotificationsRead(Iterable<String> ids) async {
    final now = DateTime.now().toUtc().toIso8601String();
    for (final id in ids) {
      await _client.from('notification_history').update({'read_at': now}).eq('id', id);
    }
  }

  static Map<String, dynamic> _editableProfileMap(AppUser profile) => {
        'full_name': profile.fullName.trim(),
        'phone': profile.phone.trim(),
        'nic_number': _nullIfEmpty(profile.nicNumber),
        'date_of_birth': profile.dateOfBirth == null ? null : _dateOnly(profile.dateOfBirth!),
        'gender': _nullIfEmpty(profile.gender),
        'alternative_phone': _nullIfEmpty(profile.alternativePhone),
        'address_line_1': _nullIfEmpty(profile.addressLine1),
        'address_line_2': _nullIfEmpty(profile.addressLine2),
        'city': _nullIfEmpty(profile.city),
        'province': profile.province,
        'district': profile.district,
        'postal_code': _nullIfEmpty(profile.postalCode),
        'preferred_language': profile.preferredLanguage,
        'emergency_contact_name': _nullIfEmpty(profile.emergencyContactName),
        'emergency_contact_number': _nullIfEmpty(profile.emergencyContactNumber),
        'profile_photo_url': _nullIfEmpty(profile.profilePhotoUrl),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  static String _functionMessage(dynamic data) {
    if (data is Map && data['error'] != null) return data['error'].toString();
    return 'Secure backend operation failed.';
  }

  static AppUser _userFromRow(Map<String, dynamic> data, {String? authEmail}) {
    final role = UserRoleX.fromDatabase((data['role'] ?? 'vehicle_owner').toString());
    final email = (data['email'] ?? authEmail ?? '').toString();
    final legacyActive = data['is_active'] is bool ? data['is_active'] as bool : true;
    return AppUser(
      id: data['id'] as String,
      fullName: _displayName(data['full_name'], email, fallback: role.label),
      email: email,
      phone: (data['phone'] ?? '').toString(),
      role: role,
      province: (data['province'] ?? 'Western').toString(),
      district: (data['district'] ?? 'Colombo').toString(),
      accountStatus: AccountStatusX.fromDatabase(
        _nullableString(data['account_status']),
        legacyActive: legacyActive,
      ),
      nicNumber: _nullableString(data['nic_number']),
      dateOfBirth: _dateTime(data['date_of_birth']),
      gender: _nullableString(data['gender']),
      alternativePhone: _nullableString(data['alternative_phone']),
      addressLine1: _nullableString(data['address_line_1']),
      addressLine2: _nullableString(data['address_line_2']),
      city: _nullableString(data['city']),
      postalCode: _nullableString(data['postal_code']),
      preferredLanguage: (data['preferred_language'] ?? 'English').toString(),
      emergencyContactName: _nullableString(data['emergency_contact_name']),
      emergencyContactNumber: _nullableString(data['emergency_contact_number']),
      profilePhotoUrl: _nullableString(data['profile_photo_url']),
      createdAt: _dateTime(data['created_at']),
      updatedAt: _dateTime(data['updated_at']),
      lastActivityAt: _dateTime(data['last_activity_at']),
    );
  }

  static Vehicle _vehicleFromRow(Map<String, dynamic> data) {
    return Vehicle(
      id: data['id'] as String,
      ownerId: data['user_id'] as String,
      ownerName: (data['owner_name'] ?? '').toString(),
      registrationNumber: (data['registration_number'] ?? '').toString(),
      make: (data['make'] ?? '').toString(),
      model: (data['model'] ?? '').toString(),
      year: _toInt(data['manufacture_year']) ?? DateTime.now().year,
      vehicleType: (data['vehicle_type'] ?? 'Car').toString(),
      province: (data['province'] ?? 'Western').toString(),
      district: (data['district'] ?? 'Colombo').toString(),
      chassisNumber: _nullableString(data['chassis_number']),
      engineNumber: _nullableString(data['engine_number']),
      fuelType: _nullableString(data['fuel_type']),
      color: _nullableString(data['color']),
      registrationDate: _dateTime(data['registration_date']),
      isActive: data['is_active'] is bool ? data['is_active'] as bool : true,
      ownerAssignedAt: _dateTime(data['owner_assigned_at']),
      createdAt: _dateTime(data['created_at']),
    );
  }

  static InsurancePolicy _policyFromRow(Map<String, dynamic> data) {
    return InsurancePolicy(
      id: data['id'] as String,
      ownerId: _nullableString(data['user_id']),
      vehicleId: data['vehicle_id'] as String,
      provider: (data['provider'] ?? '').toString(),
      policyNumber: (data['policy_number'] ?? '').toString(),
      insuranceType: (data['insurance_type'] ?? '').toString(),
      startDate: DateTime.parse(data['start_date'].toString()),
      expiryDate: DateTime.parse(data['expiry_date'].toString()),
      premium: _toDouble(data['premium']),
      documentName: _nullableString(data['document_path']),
      renewedFrom: _nullableString(data['renewed_from']),
      state: switch ((data['policy_state'] ?? 'active').toString()) {
        'renewed' => PolicyState.renewed,
        'void' => PolicyState.voided,
        _ => PolicyState.active,
      },
      createdAt: _dateTime(data['created_at']),
    );
  }


  static RevenueLicence _revenueLicenceFromRow(Map<String, dynamic> data) {
    return RevenueLicence(
      id: data['id'].toString(),
      vehicleId: data['vehicle_id'].toString(),
      licenceNumber: (data['licence_number'] ?? '').toString(),
      issueDate: DateTime.parse(data['issue_date'].toString()),
      expiryDate: DateTime.parse(data['expiry_date'].toString()),
      source: ComplianceSourceX.fromDatabase(
        _nullableString(data['source']),
      ),
      verifiedAt: _dateTime(data['verified_at']),
      annualFee: data['annual_fee'] == null ? null : _toDouble(data['annual_fee']),
      notes: _nullableString(data['notes']),
      createdAt: _dateTime(data['created_at']),
      updatedAt: _dateTime(data['updated_at']),
    );
  }

  static EmissionCertificate _emissionCertificateFromRow(
    Map<String, dynamic> data,
  ) {
    return EmissionCertificate(
      id: data['id'].toString(),
      vehicleId: data['vehicle_id'].toString(),
      certificateNumber: _nullableString(data['certificate_number']),
      provider: _nullableString(data['provider']),
      issueDate: DateTime.parse(data['issue_date'].toString()),
      expiryDate: DateTime.parse(data['expiry_date'].toString()),
      required: data['is_required'] is bool ? data['is_required'] as bool : true,
      createdAt: _dateTime(data['created_at']),
      updatedAt: _dateTime(data['updated_at']),
    );
  }

  static FitnessCertificate _fitnessCertificateFromRow(
    Map<String, dynamic> data,
  ) {
    return FitnessCertificate(
      id: data['id'].toString(),
      vehicleId: data['vehicle_id'].toString(),
      certificateNumber: _nullableString(data['certificate_number']),
      issueDate: _dateTime(data['issue_date']),
      expiryDate: _dateTime(data['expiry_date']),
      required: data['is_required'] is bool ? data['is_required'] as bool : true,
      createdAt: _dateTime(data['created_at']),
      updatedAt: _dateTime(data['updated_at']),
    );
  }

  static String _displayName(
    dynamic value,
    String? email, {
    String fallback = 'InsureDrive User',
  }) {
    final name = (value ?? '').toString().trim();
    if (name.isNotEmpty) return name;
    if (email != null && email.trim().isNotEmpty) return email.split('@').first;
    return fallback;
  }

  static String? _nullIfEmpty(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static String? _nullableString(dynamic value) {
    final text = (value ?? '').toString().trim();
    return text.isEmpty ? null : text;
  }

  static int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _dateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
