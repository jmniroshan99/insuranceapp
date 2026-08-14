import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_insurance_manager/models/vehicle_compliance.dart';
import 'package:vehicle_insurance_manager/services/compliance_calculator.dart';

void main() {
  group('ComplianceCalculator', () {
    final today = DateTime(2026, 8, 14);

    test('maps insurance/revenue expiry windows consistently', () {
      expect(
        ComplianceCalculator.statusForExpiry(DateTime(2026, 8, 24), today),
        ComplianceStatus.dueSoon,
      );
      expect(
        ComplianceCalculator.statusForExpiry(DateTime(2026, 8, 17), today),
        ComplianceStatus.urgent,
      );
      expect(
        ComplianceCalculator.statusForExpiry(DateTime(2026, 8, 15), today),
        ComplianceStatus.expiresTomorrow,
      );
      expect(
        ComplianceCalculator.statusForExpiry(DateTime(2026, 8, 14), today),
        ComplianceStatus.expiresToday,
      );
      expect(
        ComplianceCalculator.statusForExpiry(DateTime(2026, 8, 13), today),
        ComplianceStatus.expired,
      );
    });

    test('calculates leap-day registration anniversary safely', () {
      final anniversary = ComplianceCalculator.annualRegistrationAnniversary(
        DateTime(2024, 2, 29),
        DateTime(2026, 1, 1),
      );
      expect(anniversary, DateTime(2026, 2, 28));
    });

    test('newly registered vehicle uses initial-day estimate', () {
      final due = ComplianceCalculator.estimatedRevenueLicenceDueDate(
        DateTime(2026, 8, 10),
        DateTime(2026, 8, 14),
        newVehicleInitialDays: 7,
      );
      expect(due, DateTime(2026, 8, 17));
    });

    test('uses next year when current anniversary has passed', () {
      final anniversary = ComplianceCalculator.annualRegistrationAnniversary(
        DateTime(2019, 9, 15),
        DateTime(2026, 10, 1),
      );
      expect(anniversary, DateTime(2027, 9, 15));
    });

    test('working-day deadline skips weekends and configured holidays', () {
      final deadline = ComplianceCalculator.calculateRevenueLicencePaymentDeadline(
        DateTime(2026, 8, 14), // Friday
        publicHolidays: {DateTime(2026, 8, 17)}, // Monday holiday
      );
      expect(deadline, DateTime(2026, 8, 20));
    });

    test('late penalty estimate follows configurable baseline brackets', () {
      expect(
        ComplianceCalculator.estimatedPenaltyPercent(
          expiryDate: DateTime(2026, 5, 1),
          now: DateTime(2026, 8, 14),
        ),
        10,
      );
      expect(
        ComplianceCalculator.estimatedPenalty(
          expiryDate: DateTime(2026, 5, 1),
          now: DateTime(2026, 8, 14),
          annualFee: 5000,
        ),
        500,
      );
    });

    test('calculates overdue days without negative output', () {
      expect(
        ComplianceCalculator.daysOverdue(
          DateTime(2026, 8, 10),
          DateTime(2026, 8, 14),
        ),
        4,
      );
      expect(
        ComplianceCalculator.daysOverdue(
          DateTime(2026, 8, 20),
          DateTime(2026, 8, 14),
        ),
        0,
      );
    });

    test('overall compliance prioritizes expired and urgent documents', () {
      VehicleComplianceSummary summary(ComplianceStatus revenue) =>
          VehicleComplianceSummary(
            vehicleId: 'vehicle-1',
            insurance: const DocumentCompliance(status: ComplianceStatus.valid),
            revenueLicence: DocumentCompliance(status: revenue),
            emission: const DocumentCompliance(status: ComplianceStatus.valid),
            fitness: const DocumentCompliance(status: ComplianceStatus.notRequired),
          );

      expect(
        summary(ComplianceStatus.valid).overallStatus,
        OverallComplianceStatus.allDocumentsValid,
      );
      expect(
        summary(ComplianceStatus.dueSoon).overallStatus,
        OverallComplianceStatus.attentionRequired,
      );
      expect(
        summary(ComplianceStatus.urgent).overallStatus,
        OverallComplianceStatus.urgentActionRequired,
      );
      expect(
        summary(ComplianceStatus.expired).overallStatus,
        OverallComplianceStatus.documentExpired,
      );
      expect(
        summary(ComplianceStatus.unknown).overallStatus,
        OverallComplianceStatus.unknown,
      );
    });

    test('revenue licence source values distinguish actual/manual/estimate', () {
      expect(ComplianceSource.actual.databaseValue, 'actual');
      expect(ComplianceSource.manual.databaseValue, 'manual');
      expect(ComplianceSource.estimated.databaseValue, 'estimated');
      expect(
        ComplianceSourceX.fromDatabase('actual'),
        ComplianceSource.actual,
      );
    });
  });
}
