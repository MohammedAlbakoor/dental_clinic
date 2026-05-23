import 'package:fluent_ui/fluent_ui.dart';

import '../../data/models/permission_model.dart';

String localizedPermissionGroup(BuildContext context, String group) {
  final raw = group.trim();
  if (raw.isEmpty) return '-';
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return _titleCase(raw);
  }

  final key = _normalize(raw);
  return _groupLabelsAr[key] ?? _resourceLabelAr(key) ?? _titleCase(raw);
}

String localizedPermissionLabel(
  BuildContext context,
  PermissionModel permission,
) {
  final key = permission.key.trim();
  if (key.isEmpty) {
    return permission.label.trim().isEmpty ? '-' : permission.label;
  }

  if (Localizations.localeOf(context).languageCode != 'ar') {
    return permission.label.trim().isNotEmpty
        ? permission.label
        : _titleCase(key.replaceAll('.', ' '));
  }

  return localizedPermissionKey(context, key);
}

String localizedPermissionKey(BuildContext context, String key) {
  final raw = key.trim();
  if (raw.isEmpty) return '-';
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return _titleCase(raw.replaceAll('.', ' '));
  }

  final normalized = _normalize(raw).replaceAll(' ', '.');
  final direct = _permissionLabelsAr[normalized];
  if (direct != null) return direct;

  final segments = normalized
      .split('.')
      .where((part) => part.isNotEmpty)
      .toList();
  if (segments.isEmpty) return raw;

  final action = segments.removeLast();
  final actionLabel =
      _actionLabelsAr[action] ?? _segmentLabelsAr[action] ?? action;
  final resourceKey = segments.join('.');
  final resourceLabel =
      _resourceLabelsAr[resourceKey] ??
      segments.map((part) => _segmentLabelsAr[part] ?? part).join(' / ');

  return '$actionLabel $resourceLabel';
}

String _normalize(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll('-', '_')
      .replaceAll(RegExp(r'\s+'), '_');
}

String _titleCase(String value) {
  final words = value
      .replaceAll('_', ' ')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  return words
      .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
      .join(' ');
}

String? _resourceLabelAr(String key) {
  return _resourceLabelsAr[key] ?? _segmentLabelsAr[key];
}

const _groupLabelsAr = {
  'patients': 'المرضى',
  'dental_chart': 'مخطط الأسنان',
  'clinical': 'السجلات السريرية',
  'appointments': 'المواعيد',
  'visits': 'الزيارات',
  'treatment_plans': 'خطط العلاج',
  'finance': 'المالية',
  'inventory': 'المخزون',
  'purchases': 'المشتريات',
  'suppliers': 'الموردون',
  'supplier_payments': 'دفعات الموردين',
  'assets': 'الأصول',
  'doctors': 'الأطباء',
  'employees': 'الموظفون',
  'employee_leaves': 'إجازات الموظفين',
  'payroll': 'الرواتب',
  'commissions': 'العمولات',
  'reports': 'التقارير',
  'settings': 'الإعدادات',
  'backups': 'النسخ الاحتياطي',
  'users': 'المستخدمون',
  'sync': 'المزامنة',
  'notifications': 'الإشعارات',
};

const _resourceLabelsAr = {
  'patients': 'المرضى',
  'patients.medical_history': 'السجل الطبي للمرضى',
  'patients.financial': 'مالية المرضى',
  'dental_chart': 'مخطط الأسنان',
  'dental_chart.history': 'تاريخ مخطط الأسنان',
  'clinical.attachments': 'المرفقات السريرية',
  'clinical.lab_cases': 'الحالات المخبرية',
  'clinical.prescriptions': 'الوصفات الطبية',
  'clinical.notes': 'الملاحظات السريرية',
  'clinical.consent_forms': 'نماذج الموافقة',
  'appointments': 'المواعيد',
  'visits': 'الزيارات',
  'treatment_plans': 'خطط العلاج',
  'finance': 'المالية',
  'finance.invoices': 'الفواتير',
  'finance.payments': 'المدفوعات',
  'finance.expenses': 'المصروفات',
  'finance.reports': 'التقارير المالية',
  'finance.profit': 'الأرباح',
  'finance.discounts': 'الخصومات',
  'finance.prices': 'الأسعار',
  'inventory': 'المخزون',
  'purchases': 'المشتريات',
  'suppliers': 'الموردين',
  'suppliers.ledger': 'كشف حساب الموردين',
  'supplier_payments': 'دفعات الموردين',
  'assets': 'الأصول',
  'assets.maintenance': 'صيانة الأصول',
  'doctors': 'الأطباء',
  'employees': 'الموظفين',
  'employee_leaves': 'إجازات الموظفين',
  'payroll': 'الرواتب',
  'commissions': 'العمولات',
  'reports': 'التقارير',
  'reports.medical': 'التقارير الطبية',
  'reports.financial': 'التقارير المالية',
  'reports.profit': 'تقارير الأرباح',
  'reports.inventory': 'تقارير المخزون',
  'reports.hr': 'تقارير الموارد البشرية',
  'reports.assets': 'تقارير الأصول',
  'settings': 'الإعدادات',
  'settings.clinic': 'إعدادات العيادة',
  'settings.branch': 'إعدادات الفروع',
  'settings.theme': 'إعدادات المظهر',
  'settings.printer': 'إعدادات الطابعة',
  'settings.notifications': 'إعدادات الإشعارات',
  'settings.backup': 'إعدادات النسخ الاحتياطي',
  'settings.localization': 'إعدادات اللغة',
  'settings.security': 'إعدادات الأمان',
  'settings.user_preferences': 'تفضيلات المستخدم',
  'backups': 'النسخ الاحتياطي',
  'users': 'المستخدمين',
  'sync': 'المزامنة',
  'notifications': 'الإشعارات',
  'notifications.preferences': 'تفضيلات الإشعارات',
};

const _segmentLabelsAr = {
  'patients': 'المرضى',
  'medical_history': 'السجل الطبي',
  'financial': 'المالية',
  'dental_chart': 'مخطط الأسنان',
  'history': 'السجل',
  'clinical': 'سريري',
  'attachments': 'المرفقات',
  'lab_cases': 'الحالات المخبرية',
  'prescriptions': 'الوصفات',
  'notes': 'الملاحظات',
  'consent_forms': 'نماذج الموافقة',
  'appointments': 'المواعيد',
  'visits': 'الزيارات',
  'treatment_plans': 'خطط العلاج',
  'finance': 'المالية',
  'invoices': 'الفواتير',
  'payments': 'المدفوعات',
  'expenses': 'المصروفات',
  'reports': 'التقارير',
  'profit': 'الأرباح',
  'discounts': 'الخصومات',
  'prices': 'الأسعار',
  'inventory': 'المخزون',
  'purchases': 'المشتريات',
  'suppliers': 'الموردون',
  'ledger': 'كشف الحساب',
  'supplier_payments': 'دفعات الموردين',
  'assets': 'الأصول',
  'maintenance': 'الصيانة',
  'doctors': 'الأطباء',
  'employees': 'الموظفون',
  'employee_leaves': 'إجازات الموظفين',
  'payroll': 'الرواتب',
  'commissions': 'العمولات',
  'settings': 'الإعدادات',
  'clinic': 'العيادة',
  'branch': 'الفروع',
  'theme': 'المظهر',
  'printer': 'الطابعة',
  'backup': 'النسخ الاحتياطي',
  'localization': 'اللغة',
  'security': 'الأمان',
  'user_preferences': 'تفضيلات المستخدم',
  'backups': 'النسخ الاحتياطي',
  'users': 'المستخدمون',
  'sync': 'المزامنة',
  'notifications': 'الإشعارات',
  'preferences': 'التفضيلات',
};

const _actionLabelsAr = {
  'view': 'عرض',
  'create': 'إنشاء',
  'update': 'تعديل',
  'delete': 'حذف',
  'manage': 'إدارة',
  'approve': 'اعتماد',
  'print': 'طباعة',
  'export': 'تصدير',
  'reschedule': 'إعادة جدولة',
  'cancel': 'إلغاء',
  'complete': 'إكمال',
  'void': 'إبطال',
  'refund': 'استرداد',
  'restore': 'استعادة',
  'apply': 'تطبيق',
  'override': 'تجاوز',
};

const _permissionLabelsAr = {
  'users.manage': 'إدارة المستخدمين والأدوار',
  'sync.manage': 'إدارة المزامنة',
};
