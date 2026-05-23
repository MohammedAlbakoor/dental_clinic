class PermissionKeys {
  const PermissionKeys._();

  static const patientsView = 'patients.view';
  static const patientsCreate = 'patients.create';
  static const patientsUpdate = 'patients.update';
  static const patientsDelete = 'patients.delete';
  static const patientsMedicalHistoryView = 'patients.medical_history.view';
  static const patientsMedicalHistoryUpdate = 'patients.medical_history.update';
  static const patientsFinancialView = 'patients.financial.view';
  static const patientsStatusOverride = 'patients.status_override';
  static const dentalChartView = 'dental_chart.view';
  static const dentalChartCreate = 'dental_chart.create';
  static const dentalChartUpdate = 'dental_chart.update';
  static const dentalChartDelete = 'dental_chart.delete';
  static const dentalChartHistoryView = 'dental_chart.history.view';
  static const dentalChartPrint = 'dental_chart.print';
  static const clinicalAttachmentsManage = 'clinical.attachments.manage';
  static const clinicalLabCasesManage = 'clinical.lab_cases.manage';
  static const clinicalPrescriptionsManage = 'clinical.prescriptions.manage';
  static const clinicalNotesManage = 'clinical.notes.manage';
  static const clinicalConsentFormsView = 'clinical.consent_forms.view';
  static const clinicalConsentFormsManage = 'clinical.consent_forms.manage';
  static const appointmentsView = 'appointments.view';
  static const appointmentsCreate = 'appointments.create';
  static const appointmentsUpdate = 'appointments.update';
  static const appointmentsDelete = 'appointments.delete';
  static const appointmentsReschedule = 'appointments.reschedule';
  static const appointmentsCancel = 'appointments.cancel';
  static const visitsView = 'visits.view';
  static const visitsCreate = 'visits.create';
  static const visitsUpdate = 'visits.update';
  static const visitsDelete = 'visits.delete';
  static const visitsComplete = 'visits.complete';
  static const visitsEmergencyOverride = 'visits.emergency_override';
  static const treatmentPlansView = 'treatment_plans.view';
  static const treatmentPlansCreate = 'treatment_plans.create';
  static const treatmentPlansUpdate = 'treatment_plans.update';
  static const treatmentPlansDelete = 'treatment_plans.delete';
  static const treatmentPlansApprove = 'treatment_plans.approve';
  static const financeView = 'finance.view';
  static const financeCreate = 'finance.create';
  static const financeUpdate = 'finance.update';
  static const financeDelete = 'finance.delete';
  static const financeInvoicesCreate = 'finance.invoices.create';
  static const financeInvoicesUpdate = 'finance.invoices.update';
  static const financeInvoicesDelete = 'finance.invoices.delete';
  static const financeInvoicesVoid = 'finance.invoices.void';
  static const financeInvoicesExport = 'finance.invoices.export';
  static const financePaymentsCreate = 'finance.payments.create';
  static const financePaymentsUpdate = 'finance.payments.update';
  static const financePaymentsDelete = 'finance.payments.delete';
  static const financePaymentsRefund = 'finance.payments.refund';
  static const financeExpensesCreate = 'finance.expenses.create';
  static const financeReportsView = 'finance.reports.view';
  static const financeReportsExport = 'finance.reports.export';
  static const financeProfitView = 'finance.profit.view';
  static const financeDiscountsApply = 'finance.discounts.apply';
  static const financePricesOverride = 'finance.prices.override';
  static const inventoryView = 'inventory.view';
  static const inventoryCreate = 'inventory.create';
  static const inventoryUpdate = 'inventory.update';
  static const inventoryDelete = 'inventory.delete';
  static const purchasesView = 'purchases.view';
  static const purchasesCreate = 'purchases.create';
  static const purchasesUpdate = 'purchases.update';
  static const purchasesDelete = 'purchases.delete';
  static const purchasesVoid = 'purchases.void';
  static const suppliersView = 'suppliers.view';
  static const suppliersCreate = 'suppliers.create';
  static const suppliersUpdate = 'suppliers.update';
  static const suppliersDelete = 'suppliers.delete';
  static const suppliersLedgerView = 'suppliers.ledger.view';
  static const supplierPaymentsView = 'supplier_payments.view';
  static const supplierPaymentsCreate = 'supplier_payments.create';
  static const supplierPaymentsUpdate = 'supplier_payments.update';
  static const supplierPaymentsDelete = 'supplier_payments.delete';
  static const supplierPaymentsVoid = 'supplier_payments.void';
  static const assetsView = 'assets.view';
  static const assetsCreate = 'assets.create';
  static const assetsUpdate = 'assets.update';
  static const assetsDelete = 'assets.delete';
  static const assetsMaintenanceManage = 'assets.maintenance.manage';
  static const doctorsView = 'doctors.view';
  static const doctorsCreate = 'doctors.create';
  static const doctorsUpdate = 'doctors.update';
  static const employeesView = 'employees.view';
  static const employeesCreate = 'employees.create';
  static const employeesUpdate = 'employees.update';
  static const employeeLeavesView = 'employee_leaves.view';
  static const employeeLeavesManage = 'employee_leaves.manage';
  static const payrollView = 'payroll.view';
  static const payrollManage = 'payroll.manage';
  static const commissionsView = 'commissions.view';
  static const commissionsManage = 'commissions.manage';
  static const reportsView = 'reports.view';
  static const reportsMedicalView = 'reports.medical.view';
  static const reportsFinancialView = 'reports.financial.view';
  static const reportsProfitView = 'reports.profit.view';
  static const reportsInventoryView = 'reports.inventory.view';
  static const reportsHrView = 'reports.hr.view';
  static const reportsAssetsView = 'reports.assets.view';
  static const reportsExport = 'reports.export';
  static const settingsView = 'settings.view';
  static const settingsManage = 'settings.manage';
  static const settingsClinicManage = 'settings.clinic.manage';
  static const settingsBranchManage = 'settings.branch.manage';
  static const settingsThemeManage = 'settings.theme.manage';
  static const settingsPrinterManage = 'settings.printer.manage';
  static const settingsNotificationsManage = 'settings.notifications.manage';
  static const settingsBackupManage = 'settings.backup.manage';
  static const settingsLocalizationManage = 'settings.localization.manage';
  static const settingsSecurityManage = 'settings.security.manage';
  static const settingsUserPreferencesManage =
      'settings.user_preferences.manage';
  static const backupsView = 'backups.view';
  static const backupsManage = 'backups.manage';
  static const backupsRestore = 'backups.restore';
  static const usersManage = 'users.manage';
  static const syncManage = 'sync.manage';
  static const notificationsView = 'notifications.view';
  static const notificationsManage = 'notifications.manage';
  static const notificationPreferencesManage =
      'notifications.preferences.manage';

  static const all = <String>{
    patientsView,
    patientsCreate,
    patientsUpdate,
    patientsDelete,
    patientsMedicalHistoryView,
    patientsMedicalHistoryUpdate,
    patientsFinancialView,
    dentalChartView,
    dentalChartCreate,
    dentalChartUpdate,
    dentalChartDelete,
    dentalChartHistoryView,
    dentalChartPrint,
    clinicalAttachmentsManage,
    clinicalLabCasesManage,
    clinicalPrescriptionsManage,
    clinicalNotesManage,
    clinicalConsentFormsView,
    clinicalConsentFormsManage,
    appointmentsView,
    appointmentsCreate,
    appointmentsUpdate,
    appointmentsDelete,
    appointmentsReschedule,
    appointmentsCancel,
    visitsView,
    visitsCreate,
    visitsUpdate,
    visitsDelete,
    visitsComplete,
    visitsEmergencyOverride,
    treatmentPlansView,
    treatmentPlansCreate,
    treatmentPlansUpdate,
    treatmentPlansDelete,
    treatmentPlansApprove,
    financeView,
    financeCreate,
    financeUpdate,
    financeDelete,
    financeInvoicesCreate,
    financeInvoicesUpdate,
    financeInvoicesDelete,
    financeInvoicesVoid,
    financeInvoicesExport,
    financePaymentsCreate,
    financePaymentsUpdate,
    financePaymentsDelete,
    financePaymentsRefund,
    financeExpensesCreate,
    financeReportsView,
    financeReportsExport,
    financeProfitView,
    financeDiscountsApply,
    financePricesOverride,
    inventoryView,
    inventoryCreate,
    inventoryUpdate,
    inventoryDelete,
    purchasesView,
    purchasesCreate,
    purchasesUpdate,
    purchasesDelete,
    purchasesVoid,
    suppliersView,
    suppliersCreate,
    suppliersUpdate,
    suppliersDelete,
    suppliersLedgerView,
    supplierPaymentsView,
    supplierPaymentsCreate,
    supplierPaymentsUpdate,
    supplierPaymentsDelete,
    supplierPaymentsVoid,
    assetsView,
    assetsCreate,
    assetsUpdate,
    assetsDelete,
    assetsMaintenanceManage,
    doctorsView,
    doctorsCreate,
    doctorsUpdate,
    employeesView,
    employeesCreate,
    employeesUpdate,
    employeeLeavesView,
    employeeLeavesManage,
    payrollView,
    payrollManage,
    commissionsView,
    commissionsManage,
    reportsView,
    reportsMedicalView,
    reportsFinancialView,
    reportsProfitView,
    reportsInventoryView,
    reportsHrView,
    reportsAssetsView,
    reportsExport,
    settingsView,
    settingsManage,
    settingsClinicManage,
    settingsBranchManage,
    settingsThemeManage,
    settingsPrinterManage,
    settingsNotificationsManage,
    settingsBackupManage,
    settingsLocalizationManage,
    settingsSecurityManage,
    settingsUserPreferencesManage,
    backupsView,
    backupsManage,
    backupsRestore,
    usersManage,
    syncManage,
    notificationsView,
    notificationsManage,
    notificationPreferencesManage,
  };
}
