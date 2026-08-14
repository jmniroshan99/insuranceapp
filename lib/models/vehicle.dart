class Vehicle {
  const Vehicle({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.registrationNumber,
    required this.make,
    required this.model,
    required this.year,
    required this.vehicleType,
    required this.province,
    required this.district,
    this.chassisNumber,
    this.engineNumber,
    this.fuelType,
    this.color,
    this.registrationDate,
    this.isActive = true,
    this.ownerAssignedAt,
    this.createdAt,
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final String registrationNumber;
  final String make;
  final String model;
  final int year;
  final String vehicleType;
  final String province;
  final String district;
  final String? chassisNumber;
  final String? engineNumber;
  final String? fuelType;
  final String? color;
  final DateTime? registrationDate;
  final bool isActive;
  final DateTime? ownerAssignedAt;
  final DateTime? createdAt;

  String get displayName => '$make $model';

  Vehicle copyWith({
    String? ownerId,
    String? ownerName,
    String? registrationNumber,
    String? make,
    String? model,
    int? year,
    String? vehicleType,
    String? province,
    String? district,
    String? chassisNumber,
    String? engineNumber,
    String? fuelType,
    String? color,
    DateTime? registrationDate,
    bool? isActive,
    DateTime? ownerAssignedAt,
  }) {
    return Vehicle(
      id: id,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      vehicleType: vehicleType ?? this.vehicleType,
      province: province ?? this.province,
      district: district ?? this.district,
      chassisNumber: chassisNumber ?? this.chassisNumber,
      engineNumber: engineNumber ?? this.engineNumber,
      fuelType: fuelType ?? this.fuelType,
      color: color ?? this.color,
      registrationDate: registrationDate ?? this.registrationDate,
      isActive: isActive ?? this.isActive,
      ownerAssignedAt: ownerAssignedAt ?? this.ownerAssignedAt,
      createdAt: createdAt,
    );
  }
}
