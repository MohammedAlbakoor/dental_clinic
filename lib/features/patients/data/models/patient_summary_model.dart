import 'patient_model.dart';

class PatientSummaryModel {
  const PatientSummaryModel({
    required this.patient,
    this.financialSummary,
    this.currentTreatmentPlan,
    this.lastVisit,
    this.nextAppointment,
    this.recentImages = const [],
  });

  final PatientModel patient;
  final Map<String, dynamic>? financialSummary;
  final Map<String, dynamic>? currentTreatmentPlan;
  final Map<String, dynamic>? lastVisit;
  final Map<String, dynamic>? nextAppointment;
  final List<Map<String, dynamic>> recentImages;

  factory PatientSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawPatient = json['patient'];
    final rawFinancial = json['financial_summary'];

    return PatientSummaryModel(
      patient: rawPatient is Map<String, dynamic>
          ? PatientModel.fromJson(rawPatient)
          : PatientModel.fromJson(const {}),
      financialSummary: rawFinancial is Map<String, dynamic>
          ? rawFinancial
          : null,
      currentTreatmentPlan: _mapOrNull(json['current_treatment_plan']),
      lastVisit: _mapOrNull(json['last_visit']),
      nextAppointment: _mapOrNull(json['next_appointment']),
      recentImages: _listOfMaps(json['recent_images']),
    );
  }
}

Map<String, dynamic>? _mapOrNull(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return null;
}

List<Map<String, dynamic>> _listOfMaps(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is Map<String, dynamic>)
        item
      else if (item is Map)
        item.map((key, entry) => MapEntry(key.toString(), entry)),
  ];
}
