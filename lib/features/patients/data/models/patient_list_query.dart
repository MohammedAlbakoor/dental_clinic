class PatientListQuery {
  const PatientListQuery({
    this.search = '',
    this.phone = '',
    this.fileNumber = '',
    this.status,
    this.doctorId,
    this.doctorUuid,
    this.branchId,
    this.tagIds = const [],
    this.hasDebt = false,
    this.inactiveDays,
    this.sort = 'newest',
  });

  final String search;
  final String phone;
  final String fileNumber;
  final String? status;
  final int? doctorId;
  final String? doctorUuid;
  final int? branchId;
  final List<int> tagIds;
  final bool hasDebt;
  final int? inactiveDays;
  final String sort;

  PatientListQuery copyWith({
    String? search,
    String? phone,
    String? fileNumber,
    String? status,
    int? doctorId,
    String? doctorUuid,
    int? branchId,
    List<int>? tagIds,
    bool? hasDebt,
    int? inactiveDays,
    String? sort,
    bool clearStatus = false,
    bool clearDoctor = false,
    bool clearBranch = false,
    bool clearInactiveDays = false,
  }) {
    return PatientListQuery(
      search: search ?? this.search,
      phone: phone ?? this.phone,
      fileNumber: fileNumber ?? this.fileNumber,
      status: clearStatus ? null : status ?? this.status,
      doctorId: clearDoctor ? null : doctorId ?? this.doctorId,
      doctorUuid: clearDoctor ? null : doctorUuid ?? this.doctorUuid,
      branchId: clearBranch ? null : branchId ?? this.branchId,
      tagIds: tagIds ?? this.tagIds,
      hasDebt: hasDebt ?? this.hasDebt,
      inactiveDays: clearInactiveDays
          ? null
          : inactiveDays ?? this.inactiveDays,
      sort: sort ?? this.sort,
    );
  }

  Map<String, dynamic> toQueryParameters() {
    return {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (fileNumber.trim().isNotEmpty) 'file_number': fileNumber.trim(),
      if (status != null && status!.isNotEmpty) 'status': status,
      if (doctorId != null) 'doctor_id': doctorId,
      if (doctorUuid != null && doctorUuid!.isNotEmpty)
        'doctor_uuid': doctorUuid,
      if (branchId != null) 'branch_id': branchId,
      if (tagIds.isNotEmpty) 'tag_ids': tagIds.join(','),
      if (hasDebt) 'has_debt': true,
      if (inactiveDays != null) 'inactive_days': inactiveDays,
      'sort': sort,
    };
  }
}
