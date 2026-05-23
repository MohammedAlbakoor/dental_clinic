class ApiEndpoints {
  const ApiEndpoints._();

  static const apiPrefix = '/api';

  static const health = '$apiPrefix/health';
  static const authLogin = '$apiPrefix/auth/login';
  static const authForgotPassword = '$apiPrefix/auth/forgot-password';
  static const authResetPassword = '$apiPrefix/auth/reset-password';
  static const authChangePassword = '$apiPrefix/auth/change-password';
  static const authLogout = '$apiPrefix/auth/logout';
  static const authRefresh = '$apiPrefix/auth/refresh';
  static const authMe = '$apiPrefix/auth/me';
  static const roles = '$apiPrefix/roles';
  static const permissions = '$apiPrefix/permissions';
  static const users = '$apiPrefix/users';
  static const branches = '$apiPrefix/branches';
  static const patients = '$apiPrefix/patients';
  static const globalSearch = '$apiPrefix/global-search';
  static const patientTags = '$apiPrefix/patient-tags';
  static const appointments = '$apiPrefix/appointments';
  static const calendarAvailability = '$apiPrefix/calendar/availability';
  static const visits = '$apiPrefix/visits';
  static const treatmentPlans = '$apiPrefix/treatment-plans';
  static const invoices = '$apiPrefix/invoices';
  static const payments = '$apiPrefix/payments';
  static const services = '$apiPrefix/services';
  static const expenses = '$apiPrefix/expenses';
  static const cashboxes = '$apiPrefix/cashboxes';
  static const bankAccounts = '$apiPrefix/bank-accounts';
  static const financialSummary = '$apiPrefix/reports/financial-summary';
  static const profitLoss = '$apiPrefix/reports/profit-loss';
  static const patientBalances = '$apiPrefix/reports/patient-balances';
  static const doctorCommissions = '$apiPrefix/reports/doctor-commissions';
  static const reportsDashboard = '$apiPrefix/reports/dashboard';
  static const reportsEnterprise = '$apiPrefix/reports/enterprise';
  static const reportsMedical = '$apiPrefix/reports/medical';
  static const reportsAppointments = '$apiPrefix/reports/appointments';
  static const reportsFinancial = '$apiPrefix/reports/financial';
  static const reportsInventory = '$apiPrefix/reports/inventory';
  static const reportsHr = '$apiPrefix/reports/hr';
  static const reportsAssets = '$apiPrefix/reports/assets';
  static const reportsDoctorAnalytics = '$apiPrefix/reports/doctor-analytics';
  static const reportsBranchAnalytics = '$apiPrefix/reports/branch-analytics';
  static const reportsRevenueAnalytics = '$apiPrefix/reports/revenue-analytics';
  static const reportsAccountingAnalytics =
      '$apiPrefix/reports/accounting-analytics';
  static const reportsInventoryAnalytics =
      '$apiPrefix/reports/inventory-analytics';
  static const reportsAppointmentAnalytics =
      '$apiPrefix/reports/appointment-analytics';
  static const reportsExports = '$apiPrefix/reports/exports';
  static const reportsSchedules = '$apiPrefix/reports/schedules';
  static const reportsSchedulesProcessDue =
      '$apiPrefix/reports/schedules/process-due';
  static const reportsExport = '$apiPrefix/reports/export';
  static const dentalChartConditions = '$apiPrefix/dental-chart/conditions';
  static const consentTemplates = '$apiPrefix/consent-templates';
  static const portalStatus = '$apiPrefix/portal/status';
  static const inventoryDashboard = '$apiPrefix/inventory-dashboard';
  static const inventoryCategories = '$apiPrefix/inventory-categories';
  static const inventoryItems = '$apiPrefix/inventory-items';
  static const suppliers = '$apiPrefix/suppliers';
  static const supplierPayments = '$apiPrefix/supplier-payments';
  static const purchases = '$apiPrefix/purchases';
  static const inventoryLowStock = '$apiPrefix/inventory-reports/low-stock';
  static const inventoryExpiringSoon =
      '$apiPrefix/inventory-reports/expiring-soon';
  static const inventoryPurchaseSummary =
      '$apiPrefix/inventory-reports/purchase-summary';
  static const inventorySupplierBalances =
      '$apiPrefix/inventory-reports/supplier-balances';
  static const inventoryStockValuation =
      '$apiPrefix/inventory-reports/stock-valuation';
  static const assetsDashboard = '$apiPrefix/assets-dashboard';
  static const assets = '$apiPrefix/assets';
  static const assetReportsAssetsList = '$apiPrefix/asset-reports/assets-list';
  static const assetReportsMaintenanceDue =
      '$apiPrefix/asset-reports/maintenance-due';
  static const assetReportsMaintenanceCosts =
      '$apiPrefix/asset-reports/maintenance-costs';
  static const assetReportsDepreciation =
      '$apiPrefix/asset-reports/depreciation';
  static const doctors = '$apiPrefix/doctors';
  static const employees = '$apiPrefix/employees';
  static const attendance = '$apiPrefix/attendance';
  static const employeeLeaves = '$apiPrefix/employee-leaves';
  static const payrolls = '$apiPrefix/payrolls';
  static const commissions = '$apiPrefix/commissions';
  static const doctorPerformance = '$apiPrefix/doctor-performance';
  static const notifications = '$apiPrefix/notifications';
  static const notificationStats = '$apiPrefix/notifications/stats';
  static const notificationReadAll = '$apiPrefix/notifications/read-all';
  static const notificationProcessDue = '$apiPrefix/notifications/process-due';
  static const notificationDevices = '$apiPrefix/notifications/devices';
  static const notificationPreferences = '$apiPrefix/notification-preferences';
  static const settings = '$apiPrefix/settings';
  static const settingsSchema = '$apiPrefix/settings/schema';
  static const settingsEffective = '$apiPrefix/settings/effective';
  static const settingsDiagnostics = '$apiPrefix/settings/diagnostics';
  static const backups = '$apiPrefix/backups';
  static const backupSchedules = '$apiPrefix/backup-schedules';
  static const backupSchedulesProcessDue =
      '$apiPrefix/backup-schedules/process-due';

  static String patient(String uuid) => '$patients/$uuid';
  static String patientPortal(String token) => '$apiPrefix/portal/$token';
  static String appointment(String uuid) => '$appointments/$uuid';
  static String appointmentFinancialSummary(String uuid) =>
      '$appointments/$uuid/financial-summary';
  static String appointmentConfirm(String uuid) =>
      '$appointments/$uuid/confirm';
  static String appointmentCancel(String uuid) => '$appointments/$uuid/cancel';
  static String appointmentReschedule(String uuid) {
    return '$appointments/$uuid/reschedule';
  }

  static String visit(String uuid) => '$visits/$uuid';
  static String visitComplete(String uuid) => '$visits/$uuid/complete';
  static String visitStockUsages(String uuid) => '$visits/$uuid/stock-usages';
  static String treatmentPlan(String uuid) => '$treatmentPlans/$uuid';
  static String treatmentPlanSubmit(String uuid) =>
      '$treatmentPlans/$uuid/submit';
  static String treatmentPlanApprove(String uuid) =>
      '$treatmentPlans/$uuid/approve';
  static String treatmentPlanReject(String uuid) =>
      '$treatmentPlans/$uuid/reject';
  static String treatmentPlanPatientAccept(String uuid) =>
      '$treatmentPlans/$uuid/patient-accept';
  static String treatmentPlanItemComplete(String planUuid, String itemUuid) =>
      '$treatmentPlans/$planUuid/items/$itemUuid/complete';
  static String treatmentPlanInvoice(String uuid) =>
      '$treatmentPlans/$uuid/invoice';
  static String treatmentPlanPdf(String uuid) => '$treatmentPlans/$uuid/pdf';
  static String invoice(String uuid) => '$invoices/$uuid';
  static String invoicePdf(String uuid) => '$invoices/$uuid/pdf';
  static String invoicePayments(String uuid) => '$invoices/$uuid/payments';
  static String invoiceAttachments(String uuid) =>
      '$invoices/$uuid/attachments';
  static String invoiceAttachmentDownload(String uuid) =>
      '$apiPrefix/invoice-attachments/$uuid/download';
  static String invoiceAttachment(String uuid) =>
      '$apiPrefix/invoice-attachments/$uuid';
  static String service(String uuid) => '$services/$uuid';
  static String payment(String uuid) => '$payments/$uuid';
  static String paymentRefund(String uuid) => '$payments/$uuid/refund';
  static String inventoryItem(String uuid) => '$inventoryItems/$uuid';
  static String inventoryItemMovements(String uuid) {
    return '$inventoryItems/$uuid/movements';
  }

  static String inventoryItemAdjustments(String uuid) {
    return '$inventoryItems/$uuid/adjustments';
  }

  static String inventoryItemTransfers(String uuid) {
    return '$inventoryItems/$uuid/transfers';
  }

  static String supplier(String uuid) => '$suppliers/$uuid';
  static String supplierStatement(String uuid) => '$suppliers/$uuid/statement';
  static String supplierPayment(String uuid) => '$supplierPayments/$uuid';
  static String purchase(String uuid) => '$purchases/$uuid';
  static String asset(String uuid) => '$assets/$uuid';
  static String assetMaintenance(String uuid) => '$assets/$uuid/maintenance';
  static String doctor(String uuid) => '$doctors/$uuid';
  static String employee(String uuid) => '$employees/$uuid';
  static String employeeLeave(String uuid) => '$employeeLeaves/$uuid';
  static String employeeLeaveApprove(String uuid) {
    return '$employeeLeaves/$uuid/approve';
  }

  static String employeeLeaveReject(String uuid) {
    return '$employeeLeaves/$uuid/reject';
  }

  static String payroll(String uuid) => '$payrolls/$uuid';
  static String notification(String uuid) => '$notifications/$uuid';
  static String notificationRead(String uuid) => '$notifications/$uuid/read';
  static String notificationDismiss(String uuid) {
    return '$notifications/$uuid/dismiss';
  }

  static String backup(String uuid) => '$backups/$uuid';
  static String backupValidate(String uuid) => '$backups/$uuid/validate';
  static String backupRestore(String uuid) => '$backups/$uuid/restore';

  static String patientSummary(String uuid) => '$patients/$uuid/summary';
  static String patientSummaryPdf(String uuid) {
    return '$patients/$uuid/summary/pdf';
  }

  static String patientTimeline(String uuid) => '$patients/$uuid/timeline';
  static String patientMedicalHistory(String uuid) {
    return '$patients/$uuid/medical-history';
  }

  static String patientDentalChart(String uuid) =>
      '$patients/$uuid/dental-chart';
  static String patientDentalChartItems(String uuid) {
    return '$patients/$uuid/dental-chart/items';
  }

  static String patientDentalChartExport(String uuid) {
    return '$patients/$uuid/dental-chart/export';
  }

  static String dentalChartItem(String uuid) {
    return '$apiPrefix/dental-chart/items/$uuid';
  }

  static String toothTimeline(String patientUuid, String toothNumber) {
    return '$patients/$patientUuid/teeth/$toothNumber/timeline';
  }

  static String toothContext(String patientUuid, String toothNumber) {
    return '$patients/$patientUuid/teeth/$toothNumber/context';
  }

  static String toothEvents(String patientUuid, String toothNumber) {
    return '$patients/$patientUuid/teeth/$toothNumber/events';
  }

  static String clinicalAttachments(String patientUuid) {
    return '$patients/$patientUuid/clinical-attachments';
  }

  static String clinicalAttachment(String uuid) {
    return '$apiPrefix/clinical-attachments/$uuid';
  }

  static String clinicalAttachmentDownload(String uuid) {
    return '${clinicalAttachment(uuid)}/download';
  }

  static String clinicalLabCases(String patientUuid) {
    return '$patients/$patientUuid/clinical-lab-cases';
  }

  static String allClinicalLabCases() {
    return '$apiPrefix/clinical-lab-cases';
  }

  static String clinicalLabCase(String uuid) {
    return '$apiPrefix/clinical-lab-cases/$uuid';
  }

  static String clinicalPrescriptions(String patientUuid) {
    return '$patients/$patientUuid/clinical-prescriptions';
  }

  static String clinicalPrescription(String uuid) {
    return '$apiPrefix/clinical-prescriptions/$uuid';
  }

  static String clinicalNotes(String patientUuid) {
    return '$patients/$patientUuid/clinical-notes';
  }

  static String patientConsents(String patientUuid) {
    return '$patients/$patientUuid/consents';
  }

  static String consentTemplate(String uuid) {
    return '$consentTemplates/$uuid';
  }

  static String patientConsent(String uuid) {
    return '$apiPrefix/patient-consents/$uuid';
  }

  static String patientConsentRecordSignature(String uuid) {
    return '${patientConsent(uuid)}/record-signature';
  }

  static String patientConsentRevoke(String uuid) {
    return '${patientConsent(uuid)}/revoke';
  }

  static String patientConsentPdf(String uuid) {
    return '${patientConsent(uuid)}/pdf';
  }

  static String clinicalNote(String uuid) {
    return '$apiPrefix/clinical-notes/$uuid';
  }

  static String reportExportDownload(String uuid) {
    return '$reportsExports/$uuid/download';
  }

  static const syncPush = '$apiPrefix/sync/push';
  static const syncPull = '$apiPrefix/sync/pull';
  static const syncAcknowledgements = '$apiPrefix/sync/acknowledgements';
  static const syncCheckpoint = '$apiPrefix/sync/checkpoint';
  static const syncResolveConflict = '$apiPrefix/sync/resolve-conflict';
  static const syncStatus = '$apiPrefix/sync/status';
}
