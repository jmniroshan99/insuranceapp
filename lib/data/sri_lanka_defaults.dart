class SriLankaDefaults {
  static const String countryName = 'Sri Lanka';
  static const String countryCode = 'LK';
  static const String currencyCode = 'LKR';
  static const String phonePrefix = '+94';
  static const String defaultProvince = 'Western';
  static const String defaultDistrict = 'Colombo';
  static const String timeZone = 'Asia/Colombo';

  static const List<String> provinces = [
    'Central',
    'Eastern',
    'North Central',
    'Northern',
    'North Western',
    'Sabaragamuwa',
    'Southern',
    'Uva',
    'Western',
  ];

  static const Map<String, List<String>> districtsByProvince = {
    'Central': ['Kandy', 'Matale', 'Nuwara Eliya'],
    'Eastern': ['Ampara', 'Batticaloa', 'Trincomalee'],
    'North Central': ['Anuradhapura', 'Polonnaruwa'],
    'Northern': ['Jaffna', 'Kilinochchi', 'Mannar', 'Mullaitivu', 'Vavuniya'],
    'North Western': ['Kurunegala', 'Puttalam'],
    'Sabaragamuwa': ['Kegalle', 'Ratnapura'],
    'Southern': ['Galle', 'Hambantota', 'Matara'],
    'Uva': ['Badulla', 'Monaragala'],
    'Western': ['Colombo', 'Gampaha', 'Kalutara'],
  };

  static List<String> get districts => districtsByProvince.values.expand((items) => items).toList(growable: false);

  static const List<String> vehicleTypes = [
    'Car',
    'SUV',
    'Van',
    'Motorcycle',
    'Three Wheeler',
    'Dual Purpose',
    'Lorry',
    'Bus',
    'Other',
  ];


  static const List<String> fuelTypes = [
    'Petrol',
    'Diesel',
    'Hybrid',
    'Plug-in Hybrid',
    'Electric',
    'Other',
  ];

  static const List<String> genders = [
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];

  static const List<String> preferredLanguages = [
    'English',
    'Sinhala',
    'Tamil',
  ];

  static const List<String> insuranceTypes = [
    'Comprehensive',
    'Third Party',
    'Third Party Fire & Theft',
  ];

  // General insurers shown on the IRCSL licensed-insurer list checked in Aug 2026.
  static const List<String> generalInsurers = [
    'Sri Lanka Insurance Corporation General Limited',
    'Sanasa General Insurance Company Limited',
    'MBSL Insurance Company Limited',
    "People's Insurance PLC",
    'Orient Insurance Limited',
    'National Insurance Trust Fund',
    'LOLC General Insurance PLC',
    'HNB General Insurance Ltd',
    'Cooperative Insurance Company PLC',
    'Continental Insurance Lanka Ltd',
    'Ceylinco General Insurance Limited',
    'Fairfirst Insurance Limited',
    'Amana Takaful PLC',
    'Allianz Insurance Lanka Ltd',
  ];
}
