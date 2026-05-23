import 'patient_medical_history_model.dart';
import 'patient_tag_model.dart';

enum PatientSyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  failed,
}

class PatientModel {
  const PatientModel({
    required this.uuid,
    required this.fileNumber,
    required this.fullName,
    required this.phone,
    required this.status,
    this.id,
    this.clinicId,
    this.branchId,
    this.whatsapp,
    this.email,
    this.gender,
    this.birthDate,
    this.ageCached,
    this.address,
    this.city,
    this.occupation,
    this.maritalStatus,
    this.referralSource,
    this.avatarFileId,
    this.notes,
    this.syncVersion = 1,
    this.lastVisitAt,
    this.nextAppointmentAt,
    this.balance,
    this.hasDebt = false,
    this.medicalHistory,
    this.medicalAlerts = const [],
    this.tags = const [],
    this.createdAt,
    this.updatedAt,
    this.syncStatus = PatientSyncStatus.synced,
  });

  final int? id;
  final String uuid;
  final int? clinicId;
  final int? branchId;
  final String fileNumber;
  final String fullName;
  final String phone;
  final String? whatsapp;
  final String? email;
  final String? gender;
  final DateTime? birthDate;
  final int? ageCached;
  final String? address;
  final String? city;
  final String? occupation;
  final String? maritalStatus;
  final String? referralSource;
  final int? avatarFileId;
  final String status;
  final String? notes;
  final int syncVersion;
  final DateTime? lastVisitAt;
  final DateTime? nextAppointmentAt;
  final double? balance;
  final bool hasDebt;
  final PatientMedicalHistoryModel? medicalHistory;
  final List<Map<String, String>> medicalAlerts;
  final List<PatientTagModel> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final PatientSyncStatus syncStatus;

  bool get isVip => status == 'vip';
  bool get isInactive => status == 'inactive';
  bool get isBlocked => status == 'blocked';
  bool get hasPendingSync => syncStatus != PatientSyncStatus.synced;

  PatientModel copyWith({
    int? id,
    String? uuid,
    int? clinicId,
    int? branchId,
    String? fileNumber,
    String? fullName,
    String? phone,
    String? whatsapp,
    String? email,
    String? gender,
    DateTime? birthDate,
    int? ageCached,
    String? address,
    String? city,
    String? occupation,
    String? maritalStatus,
    String? referralSource,
    int? avatarFileId,
    String? status,
    String? notes,
    int? syncVersion,
    DateTime? lastVisitAt,
    DateTime? nextAppointmentAt,
    double? balance,
    bool? hasDebt,
    PatientMedicalHistoryModel? medicalHistory,
    List<Map<String, String>>? medicalAlerts,
    List<PatientTagModel>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    PatientSyncStatus? syncStatus,
  }) {
    return PatientModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      clinicId: clinicId ?? this.clinicId,
      branchId: branchId ?? this.branchId,
      fileNumber: fileNumber ?? this.fileNumber,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      ageCached: ageCached ?? this.ageCached,
      address: address ?? this.address,
      city: city ?? this.city,
      occupation: occupation ?? this.occupation,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      referralSource: referralSource ?? this.referralSource,
      avatarFileId: avatarFileId ?? this.avatarFileId,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      syncVersion: syncVersion ?? this.syncVersion,
      lastVisitAt: lastVisitAt ?? this.lastVisitAt,
      nextAppointmentAt: nextAppointmentAt ?? this.nextAppointmentAt,
      balance: balance ?? this.balance,
      hasDebt: hasDebt ?? this.hasDebt,
      medicalHistory: medicalHistory ?? this.medicalHistory,
      medicalAlerts: medicalAlerts ?? this.medicalAlerts,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  factory PatientModel.fromJson(
    Map<String, dynamic> json, {
    PatientSyncStatus syncStatus = PatientSyncStatus.synced,
  }) {
    final rawHistory = json['medical_history'];

    return PatientModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      clinicId: int.tryParse(json['clinic_id']?.toString() ?? ''),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      fileNumber: json['file_number']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      whatsapp: json['whatsapp']?.toString(),
      email: json['email']?.toString(),
      gender: json['gender']?.toString(),
      birthDate: DateTime.tryParse(json['birth_date']?.toString() ?? ''),
      ageCached: int.tryParse(json['age_cached']?.toString() ?? ''),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      occupation: json['occupation']?.toString(),
      maritalStatus: json['marital_status']?.toString(),
      referralSource: json['referral_source']?.toString(),
      avatarFileId: int.tryParse(json['avatar_file_id']?.toString() ?? ''),
      status: json['status']?.toString() ?? 'active',
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      lastVisitAt: DateTime.tryParse(json['last_visit_at']?.toString() ?? ''),
      nextAppointmentAt: DateTime.tryParse(
        json['next_appointment_at']?.toString() ?? '',
      ),
      balance: double.tryParse(json['balance']?.toString() ?? ''),
      hasDebt: json['has_debt'] == true,
      medicalHistory: rawHistory is Map<String, dynamic>
          ? PatientMedicalHistoryModel.fromJson(rawHistory)
          : null,
      medicalAlerts: _alerts(json['medical_alerts']),
      tags: [
        if (json['tags'] is List)
          for (final tag in json['tags'] as List)
            if (tag is Map<String, dynamic>) PatientTagModel.fromJson(tag),
      ],
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: syncStatus,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'clinic_id': clinicId,
      'branch_id': branchId,
      'file_number': fileNumber,
      'full_name': fullName,
      'phone': phone,
      'whatsapp': whatsapp,
      'email': email,
      'gender': gender,
      'birth_date': birthDate?.toIso8601String().split('T').first,
      'age_cached': ageCached,
      'address': address,
      'city': city,
      'occupation': occupation,
      'marital_status': maritalStatus,
      'referral_source': referralSource,
      'avatar_file_id': avatarFileId,
      'status': status,
      'notes': notes,
      'sync_version': syncVersion,
      'last_visit_at': lastVisitAt?.toIso8601String(),
      'next_appointment_at': nextAppointmentAt?.toIso8601String(),
      'balance': balance,
      'has_debt': hasDebt,
      'medical_history': medicalHistory?.toJson(),
      'medical_alerts': medicalAlerts,
      'tags': tags.map((tag) => tag.toJson()).toList(),
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  static List<Map<String, String>> _alerts(Object? value) {
    if (value is! List) {
      return const [];
    }

    return [
      for (final item in value)
        if (item is Map<String, dynamic>)
          {
            'type': item['type']?.toString() ?? '',
            'label': item['label']?.toString() ?? '',
          },
    ];
  }
}
