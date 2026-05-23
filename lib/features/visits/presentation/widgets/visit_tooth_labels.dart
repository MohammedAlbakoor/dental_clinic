import '../../../../core/localization/app_localizations.dart';

const visitToothSurfaces = [
  'occlusal',
  'mesial',
  'distal',
  'buccal',
  'lingual',
  'cervical',
  'root',
];

const visitTreatmentCodes = [
  'filling',
  'root_canal',
  'temporary_filling',
  'crown',
  'veneer',
  'bridge',
  'implant',
  'extraction',
  'tartar_cleaning',
  'whitening',
  'orthodontic',
  'follow_up',
];

const visitConditionBeforeCodes = [
  'healthy',
  'caries',
  'deep_caries',
  'pulpitis',
  'fracture',
  'sensitivity',
  'gingivitis',
  'periodontal_pocket',
  'abscess',
  'missing',
  'retreatment_needed',
];

const visitConditionAfterCodes = [
  'healthy',
  'temporary_filling',
  'filling',
  'root_canal',
  'crown',
  'veneer',
  'bridge',
  'implant',
  'extraction',
  'orthodontic',
  'tartar_cleaning',
  'whitening',
  'follow_up',
];

List<String> visitDropdownItems(List<String> baseItems, String? current) {
  final normalized = current?.trim();
  if (normalized == null ||
      normalized.isEmpty ||
      baseItems.contains(normalized)) {
    return baseItems;
  }

  return [...baseItems, normalized];
}

String visitSurfaceLabel(AppLocalizations l10n, String? surface) {
  if (surface == null || surface.isEmpty) return '-';
  if (l10n.localeName == 'ar') {
    return _surfaceLabelsAr[surface] ?? _sentenceCase(surface);
  }

  return _sentenceCase(surface);
}

String visitTreatmentCodeLabel(AppLocalizations l10n, String? code) {
  if (code == null || code.isEmpty) return '-';
  if (l10n.localeName == 'ar') {
    return _treatmentLabelsAr[code] ?? _sentenceCase(code);
  }

  return _treatmentLabelsEn[code] ?? _sentenceCase(code);
}

String visitConditionLabel(AppLocalizations l10n, String? code) {
  if (code == null || code.isEmpty) return '-';
  if (l10n.localeName == 'ar') {
    return _conditionLabelsAr[code] ??
        _treatmentResultLabelsAr[code] ??
        _sentenceCase(code);
  }

  return _conditionLabelsEn[code] ??
      _treatmentResultLabelsEn[code] ??
      _sentenceCase(code);
}

String visitInvoiceDescription(
  AppLocalizations l10n, {
  required String? treatmentCode,
  String? serviceName,
  required String? treatmentDone,
  required String? diagnosis,
  required String fallback,
}) {
  if (serviceName != null && serviceName.trim().isNotEmpty) {
    return serviceName.trim();
  }
  if (treatmentCode != null && treatmentCode.trim().isNotEmpty) {
    return visitTreatmentCodeLabel(l10n, treatmentCode);
  }
  if (treatmentDone != null && treatmentDone.trim().isNotEmpty) {
    return treatmentDone.trim();
  }
  if (diagnosis != null && diagnosis.trim().isNotEmpty) {
    return diagnosis.trim();
  }
  return fallback;
}

String _sentenceCase(String value) {
  final spaced = value.replaceAll('_', ' ');
  if (spaced.isEmpty) return value;
  return spaced[0].toUpperCase() + spaced.substring(1);
}

const _surfaceLabelsAr = {
  'occlusal': 'إطباقي',
  'mesial': 'أنسي',
  'distal': 'وحشي',
  'buccal': 'دهليزي',
  'lingual': 'لساني',
  'cervical': 'عنقي',
  'root': 'جذر',
};

const _conditionLabelsAr = {
  'healthy': 'سليم',
  'caries': 'نخر',
  'deep_caries': 'نخر عميق',
  'pulpitis': 'التهاب لب',
  'missing': 'مفقود',
  'fracture': 'كسر',
  'sensitivity': 'حساسية',
  'gingivitis': 'التهاب لثة',
  'periodontal_pocket': 'جيب لثوي',
  'abscess': 'خراج',
  'retreatment_needed': 'يحتاج إعادة علاج',
  'follow_up': 'متابعة',
};

const _treatmentLabelsAr = {
  'filling': 'حشوة',
  'root_canal': 'معالجة عصب',
  'temporary_filling': 'حشوة مؤقتة',
  'crown': 'تاج',
  'veneer': 'قشرة',
  'bridge': 'جسر',
  'implant': 'زرعة',
  'extraction': 'قلع',
  'tartar_cleaning': 'تنظيف جير',
  'whitening': 'تبييض',
  'orthodontic': 'تقويم',
  'follow_up': 'متابعة',
};

const _treatmentResultLabelsAr = {
  'temporary_filling': 'حشوة مؤقتة',
  'filling': 'حشوة منجزة',
  'root_canal': 'معالجة عصب منجزة',
  'crown': 'تاج مركب',
  'veneer': 'قشرة مركبة',
  'bridge': 'جسر مركب',
  'implant': 'زرعة منجزة',
  'extraction': 'تم القلع',
  'orthodontic': 'تقويم',
  'tartar_cleaning': 'تم تنظيف الجير',
  'whitening': 'تم التبييض',
};

const _conditionLabelsEn = {
  'healthy': 'Healthy',
  'caries': 'Caries',
  'deep_caries': 'Deep caries',
  'pulpitis': 'Pulpitis',
  'missing': 'Missing',
  'fracture': 'Fracture',
  'sensitivity': 'Sensitivity',
  'gingivitis': 'Gingivitis',
  'periodontal_pocket': 'Periodontal pocket',
  'abscess': 'Abscess',
  'retreatment_needed': 'Retreatment needed',
  'follow_up': 'Follow up',
};

const _treatmentLabelsEn = {
  'filling': 'Filling',
  'root_canal': 'Root canal',
  'temporary_filling': 'Temporary filling',
  'crown': 'Crown',
  'veneer': 'Veneer',
  'bridge': 'Bridge',
  'implant': 'Implant',
  'extraction': 'Extraction',
  'tartar_cleaning': 'Tartar cleaning',
  'whitening': 'Whitening',
  'orthodontic': 'Orthodontic',
  'follow_up': 'Follow up',
};

const _treatmentResultLabelsEn = {
  'temporary_filling': 'Temporary filling placed',
  'filling': 'Filling completed',
  'root_canal': 'Root canal completed',
  'crown': 'Crown fitted',
  'veneer': 'Veneer fitted',
  'bridge': 'Bridge fitted',
  'implant': 'Implant completed',
  'extraction': 'Extracted',
  'orthodontic': 'Orthodontic treatment',
  'tartar_cleaning': 'Scaling completed',
  'whitening': 'Whitening completed',
};
