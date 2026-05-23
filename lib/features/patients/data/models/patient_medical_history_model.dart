class PatientMedicalHistoryModel {
  const PatientMedicalHistoryModel({
    this.chronicDiseases = const [],
    this.allergies = const [],
    this.currentMedications = const [],
    this.previousSurgeries,
    this.pregnancyStatus,
    this.hasDiabetes = false,
    this.hasHypertension = false,
    this.hasHeartDisease = false,
    this.isSmoker = false,
    this.medicalNotes,
  });

  final List<String> chronicDiseases;
  final List<String> allergies;
  final List<String> currentMedications;
  final String? previousSurgeries;
  final String? pregnancyStatus;
  final bool hasDiabetes;
  final bool hasHypertension;
  final bool hasHeartDisease;
  final bool isSmoker;
  final String? medicalNotes;

  bool get hasAlerts {
    return allergies.isNotEmpty ||
        hasDiabetes ||
        hasHypertension ||
        hasHeartDisease ||
        isSmoker;
  }

  factory PatientMedicalHistoryModel.fromJson(Map<String, dynamic> json) {
    return PatientMedicalHistoryModel(
      chronicDiseases: _stringList(json['chronic_diseases']),
      allergies: _stringList(json['allergies']),
      currentMedications: _stringList(json['current_medications']),
      previousSurgeries: json['previous_surgeries']?.toString(),
      pregnancyStatus: json['pregnancy_status']?.toString(),
      hasDiabetes: json['has_diabetes'] == true,
      hasHypertension: json['has_hypertension'] == true,
      hasHeartDisease: json['has_heart_disease'] == true,
      isSmoker: json['is_smoker'] == true,
      medicalNotes: json['medical_notes']?.toString(),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'chronic_diseases': chronicDiseases,
      'allergies': allergies,
      'current_medications': currentMedications,
      'previous_surgeries': previousSurgeries,
      'pregnancy_status': pregnancyStatus,
      'has_diabetes': hasDiabetes,
      'has_hypertension': hasHypertension,
      'has_heart_disease': hasHeartDisease,
      'is_smoker': isSmoker,
      'medical_notes': medicalNotes,
    };
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) {
      return const [];
    }

    return [for (final item in value) item.toString()];
  }
}
