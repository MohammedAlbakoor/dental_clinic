class ToothEventModel {
  const ToothEventModel({
    required this.uuid,
    required this.toothNumber,
    required this.eventType,
    this.id,
    this.oldValue,
    this.newValue,
    this.visitId,
    this.doctorId,
    this.amount,
    this.notes,
    this.createdBy,
    this.createdAt,
  });

  final int? id;
  final String uuid;
  final String toothNumber;
  final String eventType;
  final Map<String, dynamic>? oldValue;
  final Map<String, dynamic>? newValue;
  final int? visitId;
  final int? doctorId;
  final double? amount;
  final String? notes;
  final int? createdBy;
  final DateTime? createdAt;

  factory ToothEventModel.fromJson(Map<String, dynamic> json) {
    return ToothEventModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      toothNumber: json['tooth_number']?.toString() ?? '',
      eventType: json['event_type']?.toString() ?? 'note',
      oldValue: json['old_value'] is Map<String, dynamic>
          ? json['old_value'] as Map<String, dynamic>
          : null,
      newValue: json['new_value'] is Map<String, dynamic>
          ? json['new_value'] as Map<String, dynamic>
          : null,
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      amount: double.tryParse(json['amount']?.toString() ?? ''),
      notes: json['notes']?.toString(),
      createdBy: int.tryParse(json['created_by']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}
