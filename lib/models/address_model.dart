class AddressModel {
  final String id;
  final String userId;
  final String fullName; // ✅ Nama penerima
  final String phoneNumber; // ✅ Nomor telepon
  final String province;
  final String city;
  final String district;
  final String postalCode;
  final String street;
  final String details;
  final double latitude;
  final double longitude;
  final bool isDefault;
  final DateTime createdAt;

  AddressModel({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.province,
    required this.city,
    required this.district,
    required this.postalCode,
    required this.street,
    required this.details,
    required this.latitude,
    required this.longitude,
    this.isDefault = false,
    required this.createdAt,
  });

  // ✅ Getter untuk alamat lengkap
  String get fullAddress {
    final parts = <String>[];
    if (street.isNotEmpty) parts.add(street);
    if (details.isNotEmpty) parts.add(details);
    if (district.isNotEmpty) parts.add(district);
    if (city.isNotEmpty) parts.add(city);
    if (province.isNotEmpty) parts.add(province);
    if (postalCode.isNotEmpty) parts.add(postalCode);
    return parts.join(', ');
  }

  // ✅ Alias untuk kompatibilitas
  String get name => fullName;
  String get phone => phoneNumber;

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user_id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ??
          json['full_name']?.toString() ??
          json['name']?.toString() ??
          '',
      phoneNumber: json['phoneNumber']?.toString() ??
          json['phone_number']?.toString() ??
          json['phone']?.toString() ??
          '',
      province: json['province']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      postalCode: json['postalCode']?.toString() ??
          json['postal_code']?.toString() ??
          '',
      street: json['street']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      isDefault:
          json['isDefault'] as bool? ?? json['is_default'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : (json['created_at'] != null
              ? DateTime.parse(json['created_at'] as String)
              : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'province': province,
        'city': city,
        'district': district,
        'postal_code': postalCode,
        'street': street,
        'details': details,
        'latitude': latitude,
        'longitude': longitude,
        'is_default': isDefault,
        'created_at': createdAt.toIso8601String(),
      };

  AddressModel copyWith({
    String? id,
    String? userId,
    String? fullName,
    String? phoneNumber,
    String? province,
    String? city,
    String? district,
    String? postalCode,
    String? street,
    String? details,
    double? latitude,
    double? longitude,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return AddressModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      province: province ?? this.province,
      city: city ?? this.city,
      district: district ?? this.district,
      postalCode: postalCode ?? this.postalCode,
      street: street ?? this.street,
      details: details ?? this.details,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'AddressModel(fullName: $fullName, phone: $phoneNumber)';
}
