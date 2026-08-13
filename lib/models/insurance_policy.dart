enum PolicyState { active, renewed, voided }
enum PolicyStatus { active, expiringSoon, expired, renewed, voided }

class InsurancePolicy {
  const InsurancePolicy({
    required this.id,
    required this.vehicleId,
    required this.provider,
    required this.policyNumber,
    required this.insuranceType,
    required this.startDate,
    required this.expiryDate,
    required this.premium,
    this.documentName,
    this.ownerId,
    this.state = PolicyState.active,
    this.renewedFrom,
    this.createdAt,
  });

  final String id;
  final String vehicleId;
  final String provider;
  final String policyNumber;
  final String insuranceType;
  final DateTime startDate;
  final DateTime expiryDate;
  final double premium;
  final String? documentName;
  final String? ownerId;
  final PolicyState state;
  final String? renewedFrom;
  final DateTime? createdAt;

  int daysRemaining(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  PolicyStatus status(DateTime now, {int reminderDays = 10}) {
    if (state == PolicyState.voided) return PolicyStatus.voided;
    if (state == PolicyState.renewed) return PolicyStatus.renewed;
    final days = daysRemaining(now);
    if (days < 0) return PolicyStatus.expired;
    if (days <= reminderDays) return PolicyStatus.expiringSoon;
    return PolicyStatus.active;
  }

  InsurancePolicy copyWith({
    String? provider,
    String? policyNumber,
    String? insuranceType,
    DateTime? startDate,
    DateTime? expiryDate,
    double? premium,
    String? documentName,
    PolicyState? state,
    String? renewedFrom,
  }) {
    return InsurancePolicy(
      id: id,
      vehicleId: vehicleId,
      provider: provider ?? this.provider,
      policyNumber: policyNumber ?? this.policyNumber,
      insuranceType: insuranceType ?? this.insuranceType,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      premium: premium ?? this.premium,
      documentName: documentName ?? this.documentName,
      ownerId: ownerId,
      state: state ?? this.state,
      renewedFrom: renewedFrom ?? this.renewedFrom,
      createdAt: createdAt,
    );
  }
}
