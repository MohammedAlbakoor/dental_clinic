class CalendarAvailabilityModel {
  const CalendarAvailabilityModel({
    required this.workingHours,
    required this.slots,
    required this.busy,
  });

  final Map<String, dynamic> workingHours;
  final List<CalendarSlotModel> slots;
  final List<Map<String, dynamic>> busy;

  factory CalendarAvailabilityModel.empty() {
    return const CalendarAvailabilityModel(
      workingHours: {'start': '08:00', 'end': '18:00', 'slot_minutes': 30},
      slots: [],
      busy: [],
    );
  }

  factory CalendarAvailabilityModel.fromJson(Map<String, dynamic> json) {
    return CalendarAvailabilityModel(
      workingHours: json['working_hours'] is Map<String, dynamic>
          ? json['working_hours'] as Map<String, dynamic>
          : const {'start': '08:00', 'end': '18:00', 'slot_minutes': 30},
      slots: [
        for (final item in json['slots'] is List ? json['slots'] as List : [])
          if (item is Map<String, dynamic>) CalendarSlotModel.fromJson(item),
      ],
      busy: [
        for (final item in json['busy'] is List ? json['busy'] as List : [])
          if (item is Map<String, dynamic>) item,
      ],
    );
  }
}

class CalendarSlotModel {
  const CalendarSlotModel({
    required this.startAt,
    required this.endAt,
    required this.available,
  });

  final DateTime startAt;
  final DateTime endAt;
  final bool available;

  factory CalendarSlotModel.fromJson(Map<String, dynamic> json) {
    return CalendarSlotModel(
      startAt:
          DateTime.tryParse(json['start_at']?.toString() ?? '') ??
          DateTime.now(),
      endAt:
          DateTime.tryParse(json['end_at']?.toString() ?? '') ?? DateTime.now(),
      available:
          json['available'] == true ||
          json['available'] == 1 ||
          json['available']?.toString() == 'true',
    );
  }
}
