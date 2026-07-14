class OrderModel {
  final String id;
  final String orderNumber;
  final String customerId;
  final String? kurirId;
  final String packageId;
  final int quantity;
  final String pickupMethod;
  final String receiverName; // ✅ Nama penerima
  final String receiverPhone; // ✅ Nomor telepon
  final String deliveryAddress;
  final double deliveryLat;
  final double deliveryLng;
  final double shippingCost;
  final double distance;
  final double totalAmount;
  final String orderStatus;
  final String paymentStatus;
  final String paymentMethod;
  final String notes;
  final DateTime createdAt;
  final DateTime? completedAt;

  OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    this.kurirId,
    required this.packageId,
    required this.quantity,
    required this.pickupMethod,
    this.receiverName = '',
    this.receiverPhone = '',
    this.deliveryAddress = '',
    this.deliveryLat = 0.0,
    this.deliveryLng = 0.0,
    required this.shippingCost,
    required this.distance,
    required this.totalAmount,
    required this.orderStatus,
    required this.paymentStatus,
    this.paymentMethod = '',
    this.notes = '',
    required this.createdAt,
    this.completedAt,
  });

  static String _readString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final val = json[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return '';
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      customerId: json['customer_id']?.toString() ?? '',
      kurirId: json['kurir_id']?.toString(),
      packageId: json['package_id']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      pickupMethod: json['pickup_method']?.toString() ?? 'ambil_sendiri',

      // ✅ receiver_name
      receiverName: _readString(
          json, ['receiver_name', 'recipient_name', 'penerima', 'name']),

      // ✅ receiver_phone
      receiverPhone: _readString(json, [
        'receiver_phone',
        'recipient_phone',
        'phone_receiver',
        'nomor_telepon',
        'phone'
      ]),

      deliveryAddress:
          _readString(json, ['delivery_address', 'address', 'alamat']),
      deliveryLat: (json['delivery_lat'] as num?)?.toDouble() ??
          (json['delivery_latitude'] as num?)?.toDouble() ??
          0.0,
      deliveryLng: (json['delivery_lng'] as num?)?.toDouble() ??
          (json['delivery_longitude'] as num?)?.toDouble() ??
          0.0,
      shippingCost: (json['shipping_cost'] as num?)?.toDouble() ?? 0.0,
      distance: (json['distance'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ??
          (json['final_amount'] as num?)?.toDouble() ??
          0.0,
      orderStatus: json['order_status']?.toString() ?? 'pending',
      paymentStatus: json['payment_status']?.toString() ?? 'unpaid',
      paymentMethod: json['payment_method']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_number': orderNumber,
        'customer_id': customerId,
        'kurir_id': kurirId,
        'package_id': packageId,
        'quantity': quantity,
        'pickup_method': pickupMethod,
        'receiver_name': receiverName,
        'receiver_phone': receiverPhone,
        'delivery_address': deliveryAddress,
        'delivery_lat': deliveryLat,
        'delivery_lng': deliveryLng,
        'shipping_cost': shippingCost,
        'distance': distance,
        'total_amount': totalAmount,
        'order_status': orderStatus,
        'payment_status': paymentStatus,
        'payment_method': paymentMethod,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  String get statusLabel {
    switch (orderStatus) {
      case 'pending':
        return 'Menunggu Kurir';
      case 'processing':
        return 'Menuju Stasiun';
      case 'delivering':
        return 'Sedang Diantar';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return orderStatus;
    }
  }

  int get statusColorValue {
    switch (orderStatus) {
      case 'pending':
        return 0xFFFF9800;
      case 'processing':
        return 0xFF2196F3;
      case 'delivering':
        return 0xFF9C27B0;
      case 'completed':
        return 0xFF4CAF50;
      case 'cancelled':
        return 0xFFF44336;
      default:
        return 0xFF9E9E9E;
    }
  }

  OrderModel copyWith({
    String? orderStatus,
    String? paymentStatus,
    String? kurirId,
    DateTime? completedAt,
  }) {
    return OrderModel(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      kurirId: kurirId ?? this.kurirId,
      packageId: packageId,
      quantity: quantity,
      pickupMethod: pickupMethod,
      receiverName: receiverName,
      receiverPhone: receiverPhone,
      deliveryAddress: deliveryAddress,
      deliveryLat: deliveryLat,
      deliveryLng: deliveryLng,
      shippingCost: shippingCost,
      distance: distance,
      totalAmount: totalAmount,
      orderStatus: orderStatus ?? this.orderStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod,
      notes: notes,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  @override
  String toString() => 'OrderModel(id: $id, receiverName: $receiverName)';
}
