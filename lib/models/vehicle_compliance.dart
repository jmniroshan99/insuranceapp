enum ComplianceStatus {
  valid,
  dueSoon,
  urgent,
  expiresTomorrow,
  expiresToday,
  expired,
  unknown,
  notRequired,
}

enum ComplianceSource {
  actual,
  verified,
  manual,
  estimated,
}

enum OverallComplianceStatus {
  allDocumentsValid,
  attentionRequired,
  urgentActionRequired,
  documentExpired,
  unknown,
}


extension OverallComplianceStatusX on OverallComplianceStatus {
  String get label => switch (this) {
        OverallComplianceStatus.allDocumentsValid => 'All Documents Valid',
        OverallComplianceStatus.attentionRequired => 'Attention Required',
        OverallComplianceStatus.urgentActionRequired => 'Urgent Action Required',
        OverallComplianceStatus.documentExpired => 'Document Expired',
        OverallComplianceStatus.unknown => 'Unknown',
      };
}

extension ComplianceStatusX on ComplianceStatus {
  String get label => switch (this) {
        ComplianceStatus.valid => 'Valid',
        ComplianceStatus.dueSoon => 'Due Soon',
        ComplianceStatus.urgent => 'Urgent',
        ComplianceStatus.expiresTomorrow => 'Expires Tomorrow',
        ComplianceStatus.expiresToday => 'Expires Today',
        ComplianceStatus.expired => 'Expired',
        ComplianceStatus.unknown => 'Unknown',
        ComplianceStatus.notRequired => 'Not Required',
      };
}

extension ComplianceSourceX on ComplianceSource {
  String get databaseValue => switch (this) {
        ComplianceSource.actual => 'actual',
        ComplianceSource.verified => 'verified',
        ComplianceSource.manual => 'manual',
        ComplianceSource.estimated => 'estimated',
      };

  String get label => switch (this) {
        ComplianceSource.actual => 'Actual Licence',
        ComplianceSource.verified => 'Government Verified',
        ComplianceSource.manual => 'Manual Entry',
        ComplianceSource.estimated => 'Calculated Estimate',
      };

  static ComplianceSource fromDatabase(String? value) => switch (value) {
        'actual' => ComplianceSource.actual,
        'verified' => ComplianceSource.verified,
        'estimated' => ComplianceSource.estimated,
        _ => ComplianceSource.manual,
      };
}

class RevenueLicence {
  const RevenueLicence({
    required this.id,
    required this.vehicleId,
    required this.licenceNumber,
    required this.issueDate,
    required this.expiryDate,
    this.source = ComplianceSource.manual,
    this.verifiedAt,
    this.annualFee,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String vehicleId;
  final String licenceNumber;
  final DateTime issueDate;
  final DateTime expiryDate;
  final ComplianceSource source;
  final DateTime? verifiedAt;
  final double? annualFee;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

class EmissionCertificate {
  const EmissionCertificate({
    required this.id,
    required this.vehicleId,
    required this.issueDate,
    required this.expiryDate,
    this.provider,
    this.certificateNumber,
    this.required = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String vehicleId;
  final String? certificateNumber;
  final String? provider;
  final DateTime issueDate;
  final DateTime expiryDate;
  final bool required;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

class FitnessCertificate {
  const FitnessCertificate({
    required this.id,
    required this.vehicleId,
    required this.required,
    this.certificateNumber,
    this.issueDate,
    this.expiryDate,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String vehicleId;
  final String? certificateNumber;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final bool required;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

class DocumentCompliance {
  const DocumentCompliance({
    required this.status,
    this.expiryDate,
    this.daysRemaining,
    this.source,
    this.estimated = false,
  });

  final ComplianceStatus status;
  final DateTime? expiryDate;
  final int? daysRemaining;
  final ComplianceSource? source;
  final bool estimated;

  bool get needsAttention => switch (status) {
        ComplianceStatus.dueSoon ||
        ComplianceStatus.urgent ||
        ComplianceStatus.expiresTomorrow ||
        ComplianceStatus.expiresToday ||
        ComplianceStatus.expired ||
        ComplianceStatus.unknown =>
          true,
        _ => false,
      };
}

class VehicleComplianceSummary {
  const VehicleComplianceSummary({
    required this.vehicleId,
    required this.insurance,
    required this.revenueLicence,
    required this.emission,
    required this.fitness,
  });

  final String vehicleId;
  final DocumentCompliance insurance;
  final DocumentCompliance revenueLicence;
  final DocumentCompliance emission;
  final DocumentCompliance fitness;

  bool get fullyCompliant =>
      !insurance.needsAttention &&
      !revenueLicence.needsAttention &&
      !emission.needsAttention &&
      !fitness.needsAttention;

  OverallComplianceStatus get overallStatus {
    final statuses = <ComplianceStatus>[
      insurance.status,
      revenueLicence.status,
      emission.status,
      fitness.status,
    ];
    if (statuses.contains(ComplianceStatus.expired)) {
      return OverallComplianceStatus.documentExpired;
    }
    if (statuses.any((status) =>
        status == ComplianceStatus.expiresToday ||
        status == ComplianceStatus.expiresTomorrow ||
        status == ComplianceStatus.urgent)) {
      return OverallComplianceStatus.urgentActionRequired;
    }
    if (statuses.contains(ComplianceStatus.dueSoon)) {
      return OverallComplianceStatus.attentionRequired;
    }
    if (statuses.contains(ComplianceStatus.unknown)) {
      return OverallComplianceStatus.unknown;
    }
    return OverallComplianceStatus.allDocumentsValid;
  }

  bool get readyForRevenueLicenceRenewal {
    final insuranceOk = insurance.status == ComplianceStatus.valid ||
        insurance.status == ComplianceStatus.dueSoon ||
        insurance.status == ComplianceStatus.urgent ||
        insurance.status == ComplianceStatus.expiresTomorrow ||
        insurance.status == ComplianceStatus.expiresToday;
    final emissionOk = emission.status == ComplianceStatus.valid ||
        emission.status == ComplianceStatus.dueSoon ||
        emission.status == ComplianceStatus.urgent ||
        emission.status == ComplianceStatus.expiresTomorrow ||
        emission.status == ComplianceStatus.expiresToday ||
        emission.status == ComplianceStatus.notRequired;
    final fitnessOk = fitness.status == ComplianceStatus.valid ||
        fitness.status == ComplianceStatus.dueSoon ||
        fitness.status == ComplianceStatus.urgent ||
        fitness.status == ComplianceStatus.expiresTomorrow ||
        fitness.status == ComplianceStatus.expiresToday ||
        fitness.status == ComplianceStatus.notRequired;
    return insuranceOk && emissionOk && fitnessOk;
  }
}
