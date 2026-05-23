class DatabaseTables {
  const DatabaseTables._();

  static const appMetadata = 'app_metadata';
  static const entityRegistry = 'entity_registry';
  static const localDevices = 'local_devices';
  static const schemaMigrations = 'schema_migrations';
  static const syncCheckpoints = 'sync_checkpoints';
  static const syncConflictAuditLogs = 'sync_conflict_audit_logs';
  static const syncConflicts = 'sync_conflicts';
  static const syncLogs = 'sync_logs';
  static const syncOutbox = 'sync_outbox';

  static const enterpriseSettings = 'enterprise_settings';
  static const patients = 'patients';
  static const patientTags = 'patient_tags';
  static const appointments = 'appointments';
  static const visits = 'visits';
  static const dentalChartItems = 'dental_chart_items';
  static const dentalChartItemSurfaces = 'dental_chart_item_surfaces';
  static const toothEvents = 'tooth_events';
  static const dentalConditions = 'dental_conditions';
  static const clinicalAttachments = 'clinical_attachments';
  static const clinicalLabCases = 'clinical_lab_cases';
  static const clinicalPrescriptions = 'clinical_prescriptions';
  static const clinicalPrescriptionItems = 'clinical_prescription_items';
  static const clinicalNotes = 'clinical_notes';
  static const consentTemplates = 'consent_templates';
  static const patientConsents = 'patient_consents';
  static const treatmentPlans = 'treatment_plans';
  static const treatmentPlanStages = 'treatment_plan_stages';
  static const treatmentPlanItems = 'treatment_plan_items';
  static const invoices = 'invoices';
  static const invoiceItems = 'invoice_items';
  static const payments = 'payments';
  static const notifications = 'notifications';

  static const inventoryCategories = 'inventory_categories';
  static const inventoryItems = 'inventory_items';
  static const inventoryMovements = 'inventory_movements';
  static const suppliers = 'suppliers';
  static const purchases = 'purchases';
  static const purchaseItems = 'purchase_items';
  static const supplierPayments = 'supplier_payments';
  static const assets = 'assets';
  static const assetMaintenance = 'asset_maintenance';
  static const doctors = 'doctors';
  static const employees = 'employees';
  static const employeeAttendance = 'employee_attendance';
  static const employeeLeaves = 'employee_leaves';
  static const payrolls = 'payrolls';
  static const doctorCommissions = 'doctor_commissions';
  static const reportCache = 'report_cache';
  static const reportExports = 'report_exports';
  static const scheduledReports = 'scheduled_reports';
  static const backupRuns = 'backup_runs';
  static const backupSchedules = 'backup_schedules';
}

class SyncColumns {
  const SyncColumns._();

  static const uuid = 'uuid';
  static const syncStatus = 'sync_status';
  static const version = 'version';
  static const lastSyncedAt = 'last_synced_at';
  static const deletedAt = 'deleted_at';
  static const deviceId = 'device_id';
}
