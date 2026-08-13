enum UserRole { vehicleOwner, insuranceOfficer, administrator }

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.vehicleOwner => 'Vehicle Owner',
        UserRole.insuranceOfficer => 'Insurance Officer',
        UserRole.administrator => 'Administrator',
      };

  String get shortLabel => switch (this) {
        UserRole.vehicleOwner => 'Owner',
        UserRole.insuranceOfficer => 'Officer',
        UserRole.administrator => 'Admin',
      };

  String get databaseValue => switch (this) {
        UserRole.vehicleOwner => 'vehicle_owner',
        UserRole.insuranceOfficer => 'insurance_officer',
        UserRole.administrator => 'administrator',
      };

  static UserRole fromDatabase(String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'administrator' => UserRole.administrator,
      'insurance_officer' => UserRole.insuranceOfficer,
      'vehicle_owner' => UserRole.vehicleOwner,
      _ => throw FormatException(
          'Unsupported InsureDrive role returned by the database: $value',
        ),
    };
  }
}

enum AccountStatus { active, inactive, suspended }

extension AccountStatusX on AccountStatus {
  String get label => switch (this) {
        AccountStatus.active => 'Active',
        AccountStatus.inactive => 'Inactive',
        AccountStatus.suspended => 'Suspended',
      };

  String get databaseValue => name;

  static AccountStatus fromDatabase(String? value, {bool? legacyActive}) {
    if (value == 'suspended') return AccountStatus.suspended;
    if (value == 'inactive' || legacyActive == false) return AccountStatus.inactive;
    return AccountStatus.active;
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.province,
    required this.district,
    this.accountStatus = AccountStatus.active,
    this.nicNumber,
    this.dateOfBirth,
    this.gender,
    this.alternativePhone,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.postalCode,
    this.preferredLanguage = 'English',
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.profilePhotoUrl,
    this.createdAt,
    this.updatedAt,
    this.lastActivityAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;
  final String province;
  final String district;
  final AccountStatus accountStatus;
  final String? nicNumber;
  final DateTime? dateOfBirth;
  final String? gender;
  final String? alternativePhone;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? postalCode;
  final String preferredLanguage;
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? profilePhotoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastActivityAt;

  bool get isActive => accountStatus == AccountStatus.active;

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    UserRole? role,
    String? province,
    String? district,
    AccountStatus? accountStatus,
    String? nicNumber,
    DateTime? dateOfBirth,
    String? gender,
    String? alternativePhone,
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? postalCode,
    String? preferredLanguage,
    String? emergencyContactName,
    String? emergencyContactNumber,
    String? profilePhotoUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastActivityAt,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      province: province ?? this.province,
      district: district ?? this.district,
      accountStatus: accountStatus ?? this.accountStatus,
      nicNumber: nicNumber ?? this.nicNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      alternativePhone: alternativePhone ?? this.alternativePhone,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactNumber: emergencyContactNumber ?? this.emergencyContactNumber,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
    );
  }
}
