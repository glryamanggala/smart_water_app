class UserModel {
  final String id;
  final String authUid; // ✅ GANTI: dari firebaseUid → authUid
  final String email;
  final String name;
  final String phone;
  final String role;
  final String status;
  final double walletBalance;
  final String? profilePhotoUrl;
  final String? address;
  final String? city;
  final String? postalCode;
  final String? shiftStatus;
  final double rating;
  final int totalOrders;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.authUid,
    required this.email,
    required this.name,
    required this.phone,
    required this.role,
    required this.status,
    required this.walletBalance,
    this.profilePhotoUrl,
    this.address,
    this.city,
    this.postalCode,
    this.shiftStatus,
    required this.rating,
    required this.totalOrders,
    required this.createdAt,
  });

  // ✅ Factory constructor - fromJson (sudah sesuai perintah)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      authUid: json['auth_uid']?.toString() ?? '', // ✅ auth_uid
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      role: json['role']?.toString() ?? 'customer',
      status: json['status']?.toString() ?? 'active',
      walletBalance: (json['wallet_balance'] as num?)?.toDouble() ?? 0.0,
      profilePhotoUrl: json['profile_photo_url']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      postalCode: json['postal_code']?.toString(),
      shiftStatus: json['shift_status']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      totalOrders: (json['total_orders'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
    );
  }

  // ✅ toJson for database insert/update
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'auth_uid': authUid, // ✅ auth_uid
      'email': email,
      'name': name,
      'phone': phone,
      'role': role,
      'status': status,
      'wallet_balance': walletBalance,
      'profile_photo_url': profilePhotoUrl,
      'address': address,
      'city': city,
      'postal_code': postalCode,
      'shift_status': shiftStatus,
      'rating': rating,
      'total_orders': totalOrders,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // ✅ CopyWith method
  UserModel copyWith({
    String? id,
    String? authUid,
    String? email,
    String? name,
    String? phone,
    String? role,
    String? status,
    double? walletBalance,
    String? profilePhotoUrl,
    String? address,
    String? city,
    String? postalCode,
    String? shiftStatus,
    double? rating,
    int? totalOrders,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      authUid: authUid ?? this.authUid,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      status: status ?? this.status,
      walletBalance: walletBalance ?? this.walletBalance,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      address: address ?? this.address,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      shiftStatus: shiftStatus ?? this.shiftStatus,
      rating: rating ?? this.rating,
      totalOrders: totalOrders ?? this.totalOrders,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ✅ Helper getters
  bool get isAdmin => role == 'admin';
  bool get isKurir => role == 'kurir';
  bool get isCustomer => role == 'customer';
  bool get isPetugas => role == 'petugas';
  bool get isActive => status == 'active';
  bool get isOnShift => shiftStatus == 'on_shift';

  // ✅ Full name getter
  String get displayName => name.isNotEmpty ? name : email;

  @override
  String toString() {
    return 'UserModel(id: $id, name: $name, email: $email, role: $role, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
