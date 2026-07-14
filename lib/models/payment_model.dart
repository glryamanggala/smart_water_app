class PaymentModel {
  final String id;
  final String userId;
  final String? orderId;
  final double amount;
  final String paymentMethod;
  final String paymentStatus; // pending, settlement, failed
  final String? transactionId;
  final DateTime createdAt;

  PaymentModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.createdAt,
    this.orderId,
    this.transactionId,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) => PaymentModel(
        id: json['id'],
        userId: json['user_id'],
        orderId: json['order_id'],
        amount: (json['amount'] ?? 0).toDouble(),
        paymentMethod: json['payment_method'],
        paymentStatus: json['payment_status'],
        transactionId: json['transaction_id'],
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'order_id': orderId,
        'amount': amount,
        'payment_method': paymentMethod,
        'payment_status': paymentStatus,
        'transaction_id': transactionId,
        'created_at': createdAt.toIso8601String(),
      };

  bool get isPending => paymentStatus == 'pending';
  bool get isPaid => paymentStatus == 'settlement';
  bool get isFailed => paymentStatus == 'failed';
}
