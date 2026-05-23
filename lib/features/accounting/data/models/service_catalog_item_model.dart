class ServiceCatalogItemModel {
  const ServiceCatalogItemModel({
    required this.id,
    required this.uuid,
    required this.code,
    required this.name,
    this.category,
    this.description,
    this.defaultUnitPrice = 0,
    this.currency = 'SAR',
    this.defaultDurationMinutes,
    this.toothType,
    this.surfaceCount,
    this.severity,
    this.priceEditable = true,
    this.requiresLabWork = false,
    this.taxable = false,
    this.isActive = true,
    this.sortOrder = 0,
    this.pricingRules = const [],
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String uuid;
  final String code;
  final String name;
  final String? category;
  final String? description;
  final double defaultUnitPrice;
  final String currency;
  final int? defaultDurationMinutes;
  final String? toothType;
  final int? surfaceCount;
  final String? severity;
  final bool priceEditable;
  final bool requiresLabWork;
  final bool taxable;
  final bool isActive;
  final int sortOrder;
  final List<ServicePricingRuleModel> pricingRules;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ServiceCatalogItemModel.fromJson(Map<String, dynamic> json) {
    return ServiceCatalogItemModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      uuid: json['uuid']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString(),
      description: json['description']?.toString(),
      defaultUnitPrice:
          double.tryParse(json['default_unit_price']?.toString() ?? '') ?? 0,
      currency: json['currency']?.toString() ?? 'SAR',
      defaultDurationMinutes: int.tryParse(
        json['default_duration_minutes']?.toString() ?? '',
      ),
      toothType: json['tooth_type']?.toString(),
      surfaceCount: int.tryParse(json['surface_count']?.toString() ?? ''),
      severity: json['severity']?.toString(),
      priceEditable:
          json['price_editable'] == null ||
          json['price_editable'] == true ||
          json['price_editable']?.toString() == '1' ||
          json['price_editable']?.toString() == 'true',
      requiresLabWork:
          json['requires_lab_work'] == true ||
          json['requires_lab_work']?.toString() == '1' ||
          json['requires_lab_work']?.toString() == 'true',
      taxable:
          json['taxable'] == true ||
          json['taxable']?.toString() == '1' ||
          json['taxable']?.toString() == 'true',
      isActive:
          json['is_active'] == null ||
          json['is_active'] == true ||
          json['is_active']?.toString() == '1' ||
          json['is_active']?.toString() == 'true',
      sortOrder: int.tryParse(json['sort_order']?.toString() ?? '') ?? 0,
      pricingRules: [
        for (final item
            in json['pricing_rules'] is List
                ? json['pricing_rules'] as List
                : const [])
          if (item is Map<String, dynamic>)
            ServicePricingRuleModel.fromJson(item),
      ],
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  ServiceCatalogItemModel copyWith({
    int? id,
    String? uuid,
    String? code,
    String? name,
    String? category,
    bool clearCategory = false,
    String? description,
    bool clearDescription = false,
    double? defaultUnitPrice,
    String? currency,
    int? defaultDurationMinutes,
    bool clearDuration = false,
    String? toothType,
    bool clearToothType = false,
    int? surfaceCount,
    bool clearSurfaceCount = false,
    String? severity,
    bool clearSeverity = false,
    bool? priceEditable,
    bool? requiresLabWork,
    bool? taxable,
    bool? isActive,
    int? sortOrder,
    List<ServicePricingRuleModel>? pricingRules,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ServiceCatalogItemModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      code: code ?? this.code,
      name: name ?? this.name,
      category: clearCategory ? null : category ?? this.category,
      description: clearDescription ? null : description ?? this.description,
      defaultUnitPrice: defaultUnitPrice ?? this.defaultUnitPrice,
      currency: currency ?? this.currency,
      defaultDurationMinutes: clearDuration
          ? null
          : defaultDurationMinutes ?? this.defaultDurationMinutes,
      toothType: clearToothType ? null : toothType ?? this.toothType,
      surfaceCount: clearSurfaceCount
          ? null
          : surfaceCount ?? this.surfaceCount,
      severity: clearSeverity ? null : severity ?? this.severity,
      priceEditable: priceEditable ?? this.priceEditable,
      requiresLabWork: requiresLabWork ?? this.requiresLabWork,
      taxable: taxable ?? this.taxable,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      pricingRules: pricingRules ?? this.pricingRules,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) {
    return {
      'code': code.trim(),
      'name': name.trim(),
      'category': category?.trim().isEmpty ?? true ? null : category?.trim(),
      'description': description?.trim().isEmpty ?? true
          ? null
          : description?.trim(),
      'default_unit_price': defaultUnitPrice,
      'currency': currency.trim().isEmpty ? 'SAR' : currency.trim(),
      'default_duration_minutes': defaultDurationMinutes,
      'tooth_type': toothType?.trim().isEmpty ?? true ? null : toothType,
      'surface_count': surfaceCount,
      'severity': severity?.trim().isEmpty ?? true ? null : severity,
      'price_editable': priceEditable,
      'requires_lab_work': requiresLabWork,
      'taxable': taxable,
      'is_active': isActive,
      'sort_order': sortOrder,
      'pricing_rules': pricingRules.map((rule) => rule.toPayload()).toList(),
      if (includeSyncVersion) 'sync_version': syncVersion,
    };
  }

  double priceFor({
    required String toothNumber,
    String? surface,
    int? surfaceCount,
    String? severity,
    int? doctorId,
    int? branchId,
    String? materialType,
  }) {
    final context = _PricingContext(
      toothType: _toothTypeFromNumber(toothNumber),
      surfaceCount: surfaceCount ?? _surfaceCountFrom(surface),
      severity: severity,
      doctorId: doctorId,
      branchId: branchId,
      materialType: _blankToNull(materialType)?.toLowerCase(),
    );
    final matches = pricingRules
        .where((rule) => rule.isActive && rule._matches(context))
        .toList()
      ..sort((a, b) {
        final specificity = b.specificity.compareTo(a.specificity);
        if (specificity != 0) return specificity;
        final priority = b.priority.compareTo(a.priority);
        if (priority != 0) return priority;
        return b.id.compareTo(a.id);
      });

    return matches.isEmpty ? defaultUnitPrice : matches.first.unitPrice;
  }
}

class ServicePricingRuleModel {
  const ServicePricingRuleModel({
    this.id = 0,
    this.uuid = '',
    this.toothType,
    this.surfaceCount,
    this.severity,
    this.doctorId,
    this.branchId,
    this.materialType,
    this.unitPrice = 0,
    this.currency = 'SAR',
    this.priority = 0,
    this.isActive = true,
  });

  final int id;
  final String uuid;
  final String? toothType;
  final int? surfaceCount;
  final String? severity;
  final int? doctorId;
  final int? branchId;
  final String? materialType;
  final double unitPrice;
  final String currency;
  final int priority;
  final bool isActive;

  int get specificity {
    var score = 0;
    if (toothType != null && toothType != 'general') score++;
    if (surfaceCount != null) score++;
    if (severity != null) score++;
    if (doctorId != null) score++;
    if (branchId != null) score++;
    if (_blankToNull(materialType) != null) score++;
    return score;
  }

  bool _matches(_PricingContext context) {
    if (toothType != null &&
        toothType != 'general' &&
        toothType != context.toothType) {
      return false;
    }
    if (surfaceCount != null && surfaceCount != context.surfaceCount) {
      return false;
    }
    if (severity != null && severity != context.severity) return false;
    if (doctorId != null && doctorId != context.doctorId) return false;
    if (branchId != null && branchId != context.branchId) return false;
    final material = _blankToNull(materialType)?.toLowerCase();
    if (material != null && material != context.materialType) return false;
    return true;
  }

  factory ServicePricingRuleModel.fromJson(Map<String, dynamic> json) {
    return ServicePricingRuleModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      uuid: json['uuid']?.toString() ?? '',
      toothType: json['tooth_type']?.toString(),
      surfaceCount: int.tryParse(json['surface_count']?.toString() ?? ''),
      severity: json['severity']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      materialType: json['material_type']?.toString(),
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0,
      currency: json['currency']?.toString() ?? 'SAR',
      priority: int.tryParse(json['priority']?.toString() ?? '') ?? 0,
      isActive:
          json['is_active'] == null ||
          json['is_active'] == true ||
          json['is_active']?.toString() == '1' ||
          json['is_active']?.toString() == 'true',
    );
  }

  Map<String, Object?> toPayload() {
    return {
      if (uuid.isNotEmpty) 'uuid': uuid,
      'tooth_type': _blankToNull(toothType),
      'surface_count': surfaceCount,
      'severity': _blankToNull(severity),
      'doctor_id': doctorId,
      'branch_id': branchId,
      'material_type': _blankToNull(materialType),
      'unit_price': unitPrice,
      'currency': currency.trim().isEmpty ? 'SAR' : currency.trim(),
      'priority': priority,
      'is_active': isActive,
    };
  }
}

class _PricingContext {
  const _PricingContext({
    required this.toothType,
    required this.surfaceCount,
    this.severity,
    this.doctorId,
    this.branchId,
    this.materialType,
  });

  final String toothType;
  final int surfaceCount;
  final String? severity;
  final int? doctorId;
  final int? branchId;
  final String? materialType;
}

String _toothTypeFromNumber(String toothNumber) {
  final number = toothNumber.replaceAll(RegExp(r'\D'), '');
  if (number.isEmpty) return 'general';
  final position = int.tryParse(number.substring(number.length - 1)) ?? 0;
  if (position >= 1 && position <= 3) return 'anterior';
  if (position >= 4 && position <= 5) {
    final full = int.tryParse(number) ?? 0;
    return full >= 50 && full <= 85 ? 'molar' : 'premolar';
  }
  if (position >= 6 && position <= 8) return 'molar';
  return 'general';
}

int _surfaceCountFrom(String? surface) {
  final clean = surface?.trim();
  if (clean == null || clean.isEmpty) return 1;
  return clean
      .split(RegExp(r'[,\s;|]+'))
      .where((part) => part.trim().isNotEmpty)
      .length
      .clamp(1, 6)
      .toInt();
}

String? _blankToNull(String? value) {
  final clean = value?.trim();
  return clean == null || clean.isEmpty ? null : clean;
}
