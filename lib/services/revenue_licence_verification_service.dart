import '../models/vehicle_compliance.dart';

/// Boundary for Revenue Licence verification sources.
///
/// The production app defaults to manual/verified records entered from the
/// actual licence. A Government API implementation must only be enabled if an
/// officially documented and authorized API becomes available.
abstract interface class RevenueLicenceVerificationService {
  Future<RevenueLicence?> verify({
    required String vehicleId,
    required String registrationNumber,
  });
}

class ManualRevenueLicenceService implements RevenueLicenceVerificationService {
  const ManualRevenueLicenceService({this.currentRecord});

  final RevenueLicence? currentRecord;

  @override
  Future<RevenueLicence?> verify({
    required String vehicleId,
    required String registrationNumber,
  }) async => currentRecord;
}

class GovernmentApiRevenueLicenceService
    implements RevenueLicenceVerificationService {
  const GovernmentApiRevenueLicenceService();

  @override
  Future<RevenueLicence?> verify({
    required String vehicleId,
    required String registrationNumber,
  }) {
    throw UnsupportedError(
      'No official authorized Revenue Licence API is configured. '
      'Use the external Government service instead.',
    );
  }
}
