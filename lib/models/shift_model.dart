class ShiftModel {
  final String id;
  final String kurirId;
  final DateTime startTime;
  final DateTime? endTime;
  final String status;
  final DateTime createdAt;

  ShiftModel({
    required this.id,
    required this.kurirId,
    required this.startTime,
    this.endTime,
    required this.status,
    required this.createdAt,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> json) => ShiftModel(
        id: json['id'],
        kurirId: json['kurir_id'],
        startTime: DateTime.parse(json['start_time']),
        endTime:
            json['end_time'] != null ? DateTime.parse(json['end_time']) : null,
        status: json['status'],
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kurir_id': kurirId,
        'start_time': startTime.toIso8601String(),
        'end_time': endTime?.toIso8601String(),
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };

  bool get isActive => status == 'active';
}
