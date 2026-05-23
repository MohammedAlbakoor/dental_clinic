class PatientTimelineItemModel {
  const PatientTimelineItemModel({
    required this.id,
    required this.event,
    required this.title,
    this.description = const {},
    this.occurredAt,
    this.actorId,
  });

  final int id;
  final String event;
  final String title;
  final Map<String, dynamic> description;
  final DateTime? occurredAt;
  final int? actorId;

  factory PatientTimelineItemModel.fromJson(Map<String, dynamic> json) {
    final rawDescription = json['description'];

    return PatientTimelineItemModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      event: json['event']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: rawDescription is Map<String, dynamic>
          ? rawDescription
          : const {},
      occurredAt: DateTime.tryParse(json['occurred_at']?.toString() ?? ''),
      actorId: int.tryParse(json['actor_id']?.toString() ?? ''),
    );
  }
}
