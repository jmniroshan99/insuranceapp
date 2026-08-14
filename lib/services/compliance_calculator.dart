import '../models/insurance_policy.dart';
import '../models/vehicle.dart';
import '../models/vehicle_compliance.dart';

class ComplianceCalculator {
  const ComplianceCalculator._();

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime colomboBusinessDate([DateTime? now]) {
    final utc = (now ?? DateTime.now()).toUtc();
    final colombo = utc.add(const Duration(hours: 5, minutes: 30));
    return DateTime(colombo.year, colombo.month, colombo.day);
  }

  static int daysRemaining(DateTime expiryDate, DateTime now) =>
      dateOnly(expiryDate).difference(dateOnly(now)).inDays;


  static int daysOverdue(DateTime expiryDate, DateTime now) {
    final remaining = daysRemaining(expiryDate, now);
    return remaining < 0 ? remaining.abs() : 0;
  }

  static ComplianceStatus statusForExpiry(DateTime? expiryDate, DateTime now) {
    if (expiryDate == null) return ComplianceStatus.unknown;
    final days = daysRemaining(expiryDate, now);
    if (days < 0) return ComplianceStatus.expired;
    if (days == 0) return ComplianceStatus.expiresToday;
    if (days == 1) return ComplianceStatus.expiresTomorrow;
    if (days <= 3) return ComplianceStatus.urgent;
    if (days <= 10) return ComplianceStatus.dueSoon;
    return ComplianceStatus.valid;
  }

  static DocumentCompliance fromExpiry(
    DateTime? expiryDate,
    DateTime now, {
    ComplianceSource? source,
    bool estimated = false,
    bool required = true,
  }) {
    if (!required) {
      return const DocumentCompliance(status: ComplianceStatus.notRequired);
    }
    return DocumentCompliance(
      status: statusForExpiry(expiryDate, now),
      expiryDate: expiryDate,
      daysRemaining: expiryDate == null ? null : daysRemaining(expiryDate, now),
      source: source,
      estimated: estimated,
    );
  }

  static DateTime estimatedRevenueLicenceDueDate(
    DateTime registrationDate,
    DateTime now, {
    int newVehicleInitialDays = 7,
  }) {
    final registration = dateOnly(registrationDate);
    final today = dateOnly(now);
    final ageDays = today.difference(registration).inDays;
    if (ageDays >= 0 && ageDays <= 30) {
      return registration.add(Duration(days: newVehicleInitialDays));
    }
    return annualRegistrationAnniversary(registrationDate, now);
  }

  static DateTime annualRegistrationAnniversary(
    DateTime registrationDate,
    DateTime now,
  ) {
    final today = dateOnly(now);
    var candidate = _safeAnniversary(
      today.year,
      registrationDate.month,
      registrationDate.day,
    );
    if (candidate.isBefore(today)) {
      candidate = _safeAnniversary(
        today.year + 1,
        registrationDate.month,
        registrationDate.day,
      );
    }
    return candidate;
  }

  static DateTime _safeAnniversary(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  static DateTime calculateRevenueLicencePaymentDeadline(
    DateTime dueDate, {
    Set<DateTime> publicHolidays = const <DateTime>{},
    int workingDays = 3,
  }) {
    if (workingDays <= 0) return dateOnly(dueDate);
    final holidays = publicHolidays
        .map(dateOnly)
        .map((date) => '${date.year}-${date.month}-${date.day}')
        .toSet();
    var cursor = dateOnly(dueDate);
    var added = 0;
    while (added < workingDays) {
      cursor = cursor.add(const Duration(days: 1));
      final weekend = cursor.weekday == DateTime.saturday ||
          cursor.weekday == DateTime.sunday;
      final holiday = holidays.contains('${cursor.year}-${cursor.month}-${cursor.day}');
      if (!weekend && !holiday) added += 1;
    }
    return cursor;
  }

  static int? estimatedPenaltyPercent({
    required DateTime expiryDate,
    required DateTime now,
    int upToSixMonthsPercent = 10,
    int sixToTwelveMonthsPercent = 20,
    int overTwelveMonthsPercent = 30,
  }) {
    final overdue = dateOnly(now).difference(dateOnly(expiryDate)).inDays;
    if (overdue <= 0) return null;
    if (overdue <= 183) return upToSixMonthsPercent;
    if (overdue < 365) return sixToTwelveMonthsPercent;
    return overTwelveMonthsPercent;
  }

  static double? estimatedPenalty({
    required DateTime expiryDate,
    required DateTime now,
    required double? annualFee,
    int upToSixMonthsPercent = 10,
    int sixToTwelveMonthsPercent = 20,
    int overTwelveMonthsPercent = 30,
  }) {
    if (annualFee == null || annualFee < 0) return null;
    final percent = estimatedPenaltyPercent(
      expiryDate: expiryDate,
      now: now,
      upToSixMonthsPercent: upToSixMonthsPercent,
      sixToTwelveMonthsPercent: sixToTwelveMonthsPercent,
      overTwelveMonthsPercent: overTwelveMonthsPercent,
    );
    return percent == null ? null : annualFee * percent / 100;
  }

  static VehicleComplianceSummary summary({
    required Vehicle vehicle,
    required DateTime now,
    InsurancePolicy? policy,
    RevenueLicence? revenueLicence,
    EmissionCertificate? emission,
    FitnessCertificate? fitness,
    int newVehicleInitialDays = 7,
  }) {
    final insurance = fromExpiry(policy?.expiryDate, now);

    DocumentCompliance revenue;
    if (revenueLicence != null) {
      revenue = fromExpiry(
        revenueLicence.expiryDate,
        now,
        source: revenueLicence.source,
        estimated: revenueLicence.source == ComplianceSource.estimated,
      );
    } else if (vehicle.registrationDate != null) {
      final estimatedDate = estimatedRevenueLicenceDueDate(
        vehicle.registrationDate!,
        now,
        newVehicleInitialDays: newVehicleInitialDays,
      );
      revenue = fromExpiry(
        estimatedDate,
        now,
        source: ComplianceSource.estimated,
        estimated: true,
      );
    } else {
      revenue = const DocumentCompliance(status: ComplianceStatus.unknown);
    }

    final emissionStatus = emission == null
        ? const DocumentCompliance(status: ComplianceStatus.unknown)
        : fromExpiry(
            emission.expiryDate,
            now,
            required: emission.required,
          );

    final fitnessStatus = fitness == null
        ? const DocumentCompliance(status: ComplianceStatus.notRequired)
        : fromExpiry(
            fitness.expiryDate,
            now,
            required: fitness.required,
          );

    return VehicleComplianceSummary(
      vehicleId: vehicle.id,
      insurance: insurance,
      revenueLicence: revenue,
      emission: emissionStatus,
      fitness: fitnessStatus,
    );
  }
}
