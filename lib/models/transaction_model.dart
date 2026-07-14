class TransactionModel {
  final String id;
  final String userId;
  final String type;
  final double amount;
  final String description;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.description,
    required this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) =>
      TransactionModel(
        id: json['id'],
        userId: json['user_id'],
        type: json['type'],
        amount: (json['amount'] ?? 0).toDouble(),
        description: json['description'],
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'amount': amount,
        'description': description,
        'created_at': createdAt.toIso8601String(),
      };
}
