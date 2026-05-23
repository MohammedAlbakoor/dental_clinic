import 'package:fluent_ui/fluent_ui.dart';

import '../../core/localization/app_localizations.dart';

String localizedCodeLabel(BuildContext context, String? value) {
  final raw = value?.trim();
  if (raw == null || raw.isEmpty) return '-';

  final l10n = AppLocalizations.of(context);
  final key = raw.toLowerCase();
  if (l10n.localeName == 'ar') {
    return _arabicLabels[key] ?? _titleCase(raw);
  }

  return _englishLabels[key] ?? _titleCase(raw);
}

String localizedPaymentMethodLabel(BuildContext context, String? value) {
  return localizedCodeLabel(context, value);
}

String localizedPriorityLabel(BuildContext context, String? value) {
  return localizedCodeLabel(context, value);
}

String _titleCase(String value) {
  final words = value
      .replaceAll('-', ' ')
      .replaceAll('_', ' ')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  return words
      .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
      .join(' ');
}

const _arabicLabels = {
  'active': 'نشط',
  'inactive': 'غير نشط',
  'blocked': 'محظور',
  'new': 'جديد',
  'draft': 'مسودة',
  'open': 'مفتوح',
  'pending': 'معلق',
  'confirmed': 'مؤكد',
  'arrived': 'وصل',
  'postponed': 'مؤجل',
  'cancelled': 'ملغي',
  'completed': 'مكتمل',
  'in_treatment': 'قيد العلاج',
  'scheduled': 'مجدول',
  'rescheduled': 'أعيدت جدولته',
  'no_show': 'لم يحضر',
  'requested': 'مطلوب',
  'sent': 'مرسل',
  'received': 'مستلم',
  'delivered': 'مسلم',
  'fitted': 'تم التركيب',
  'in_progress': 'قيد التنفيذ',
  'paid': 'مدفوع',
  'unpaid': 'غير مدفوع',
  'partially_paid': 'مدفوع جزئياً',
  'refunded': 'مسترد',
  'voided': 'ملغى',
  'approved': 'موافق عليه',
  'rejected': 'مرفوض',
  'submitted': 'تم الإرسال',
  'planned': 'مخطط',
  'normal': 'عادي',
  'low': 'منخفض',
  'medium': 'متوسط',
  'high': 'مرتفع',
  'urgent': 'عاجل',
  'critical': 'حرج',
  'success': 'ناجح',
  'failed': 'فشل',
  'processing': 'قيد المعالجة',
  'queued': 'في قائمة الانتظار',
  'manual': 'يدوي',
  'scheduled_backup': 'نسخة احتياطية مجدولة',
  'manual_backup': 'نسخة احتياطية يدوية',
  'full': 'كامل',
  'incremental': 'تزايدي',
  'image': 'صورة',
  'xray': 'أشعة',
  'document': 'مستند',
  'clinical': 'سريري',
  'private': 'خاص',
  'billing': 'الفوترة',
  'follow_up': 'متابعة',
  'cash': 'نقداً',
  'card': 'بطاقة',
  'bank_transfer': 'تحويل بنكي',
  'insurance': 'تأمين',
  'installment': 'تقسيط',
  'wallet': 'محفظة',
  'other': 'أخرى',
  'present': 'حاضر',
  'absent': 'غائب',
  'late': 'متأخر',
  'on_leave': 'في إجازة',
  'sick_leave': 'إجازة مرضية',
  'annual_leave': 'إجازة سنوية',
  'maternity_leave': 'إجازة أمومة',
  'emergency_leave': 'إجازة طارئة',
  'commission': 'عمولة',
  'salary': 'راتب',
};

const _englishLabels = {
  'partially_paid': 'Partially paid',
  'in_treatment': 'In treatment',
  'in_progress': 'In progress',
  'no_show': 'No show',
  'follow_up': 'Follow up',
  'bank_transfer': 'Bank transfer',
  'scheduled_backup': 'Scheduled backup',
  'manual_backup': 'Manual backup',
  'on_leave': 'On leave',
  'sick_leave': 'Sick leave',
  'annual_leave': 'Annual leave',
  'maternity_leave': 'Maternity leave',
  'emergency_leave': 'Emergency leave',
};
