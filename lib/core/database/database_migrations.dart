import 'database_migration.dart';
import 'database_tables.dart';

final appDatabaseMigrations = <DatabaseMigration>[
  DatabaseMigration(
    version: 1,
    description: 'Create unified offline-first local cache schema',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.appMetadata} (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.localDevices} (
          device_id TEXT PRIMARY KEY,
          created_at TEXT NOT NULL,
          last_seen_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.entityRegistry} (
          uuid TEXT PRIMARY KEY,
          entity_table TEXT NOT NULL,
          first_seen_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.patients} (
          uuid TEXT PRIMARY KEY,
          file_number TEXT NOT NULL,
          full_name TEXT NOT NULL,
          phone TEXT NOT NULL,
          whatsapp TEXT,
          status TEXT NOT NULL,
          branch_id INTEGER,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.patientTags} (
          uuid TEXT PRIMARY KEY,
          id INTEGER,
          name TEXT NOT NULL,
          color TEXT NOT NULL,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.appointments} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT,
          doctor_id INTEGER NOT NULL,
          chair_id INTEGER,
          branch_id INTEGER,
          start_at TEXT NOT NULL,
          end_at TEXT NOT NULL,
          status TEXT NOT NULL,
          is_waiting_list INTEGER NOT NULL DEFAULT 0,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.visits} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          appointment_uuid TEXT,
          doctor_id INTEGER NOT NULL,
          visit_date TEXT NOT NULL,
          status TEXT NOT NULL,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(appointment_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.dentalChartItems} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          tooth_number TEXT NOT NULL,
          dentition_type TEXT NOT NULL,
          status TEXT NOT NULL,
          condition_code TEXT NOT NULL,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.toothEvents} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          tooth_number TEXT NOT NULL,
          event_type TEXT NOT NULL,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.dentalConditions} (
          code TEXT PRIMARY KEY,
          payload TEXT NOT NULL,
          updated_at TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.syncOutbox} (
          uuid TEXT PRIMARY KEY,
          entity_table TEXT NOT NULL,
          entity_uuid TEXT NOT NULL,
          operation TEXT NOT NULL,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'pending',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          FOREIGN KEY(entity_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE INDEX patients_file_number_idx ON ${DatabaseTables.patients}(file_number)',
      );
      await db.execute(
        'CREATE INDEX entity_registry_table_idx ON ${DatabaseTables.entityRegistry}(entity_table)',
      );
      await db.execute(
        'CREATE INDEX patients_name_idx ON ${DatabaseTables.patients}(full_name)',
      );
      await db.execute(
        'CREATE INDEX patients_phone_idx ON ${DatabaseTables.patients}(phone)',
      );
      await db.execute(
        'CREATE INDEX patients_sync_status_idx ON ${DatabaseTables.patients}(sync_status)',
      );
      await db.execute(
        'CREATE INDEX patient_tags_id_idx ON ${DatabaseTables.patientTags}(id)',
      );
      await db.execute(
        'CREATE INDEX appointments_time_idx ON ${DatabaseTables.appointments}(start_at, end_at)',
      );
      await db.execute(
        'CREATE INDEX appointments_doctor_idx ON ${DatabaseTables.appointments}(doctor_id)',
      );
      await db.execute(
        'CREATE INDEX appointments_patient_idx ON ${DatabaseTables.appointments}(patient_uuid)',
      );
      await db.execute(
        'CREATE INDEX appointments_sync_status_idx ON ${DatabaseTables.appointments}(sync_status)',
      );
      await db.execute(
        'CREATE INDEX visits_patient_idx ON ${DatabaseTables.visits}(patient_uuid)',
      );
      await db.execute(
        'CREATE INDEX visits_appointment_idx ON ${DatabaseTables.visits}(appointment_uuid)',
      );
      await db.execute(
        'CREATE INDEX visits_date_idx ON ${DatabaseTables.visits}(visit_date)',
      );
      await db.execute(
        'CREATE INDEX visits_sync_status_idx ON ${DatabaseTables.visits}(sync_status)',
      );
      await db.execute(
        'CREATE INDEX dental_chart_patient_tooth_idx ON ${DatabaseTables.dentalChartItems}(patient_uuid, tooth_number)',
      );
      await db.execute(
        'CREATE INDEX dental_chart_sync_status_idx ON ${DatabaseTables.dentalChartItems}(sync_status)',
      );
      await db.execute(
        'CREATE INDEX tooth_events_patient_tooth_idx ON ${DatabaseTables.toothEvents}(patient_uuid, tooth_number)',
      );
      await db.execute(
        'CREATE INDEX sync_outbox_entity_idx ON ${DatabaseTables.syncOutbox}(entity_table, entity_uuid)',
      );
      await db.execute(
        'CREATE INDEX sync_outbox_status_idx ON ${DatabaseTables.syncOutbox}(sync_status, created_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 2,
    description: 'Add sync queue lifecycle fields and diagnostics logs',
    up: (db) async {
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN attempt_count INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN next_retry_at TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN last_attempt_at TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN locked_at TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN acknowledged_at TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN server_version INTEGER',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseTables.syncOutbox} ADD COLUMN last_error TEXT',
      );

      await db.execute('''
        CREATE TABLE ${DatabaseTables.syncCheckpoints} (
          scope TEXT PRIMARY KEY,
          checkpoint TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.syncLogs} (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          run_id TEXT,
          level TEXT NOT NULL,
          message TEXT NOT NULL,
          operation_uuid TEXT,
          context TEXT,
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute(
        'CREATE INDEX sync_outbox_retry_idx ON ${DatabaseTables.syncOutbox}(sync_status, next_retry_at, created_at)',
      );
      await db.execute(
        'CREATE INDEX sync_logs_run_idx ON ${DatabaseTables.syncLogs}(run_id, created_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 3,
    description: 'Add durable sync conflict storage and audit logs',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.syncConflicts} (
          uuid TEXT PRIMARY KEY,
          operation_uuid TEXT NOT NULL,
          entity_table TEXT NOT NULL,
          entity_uuid TEXT NOT NULL,
          operation TEXT NOT NULL,
          local_payload TEXT NOT NULL,
          server_payload TEXT NOT NULL,
          base_payload TEXT,
          resolved_payload TEXT,
          local_version INTEGER NOT NULL DEFAULT 1,
          server_version INTEGER NOT NULL DEFAULT 1,
          status TEXT NOT NULL DEFAULT 'open',
          resolution_strategy TEXT,
          resolution_note TEXT,
          retry_operation_uuid TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          resolved_at TEXT,
          FOREIGN KEY(operation_uuid) REFERENCES ${DatabaseTables.syncOutbox}(uuid)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.syncConflictAuditLogs} (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          conflict_uuid TEXT NOT NULL,
          action TEXT NOT NULL,
          strategy TEXT,
          payload TEXT,
          note TEXT,
          created_at TEXT NOT NULL,
          FOREIGN KEY(conflict_uuid) REFERENCES ${DatabaseTables.syncConflicts}(uuid)
        )
      ''');

      await db.execute(
        "CREATE UNIQUE INDEX sync_conflicts_open_operation_uq ON ${DatabaseTables.syncConflicts}(operation_uuid) WHERE status = 'open'",
      );
      await db.execute(
        'CREATE INDEX sync_conflicts_status_idx ON ${DatabaseTables.syncConflicts}(status, created_at)',
      );
      await db.execute(
        'CREATE INDEX sync_conflicts_entity_idx ON ${DatabaseTables.syncConflicts}(entity_table, entity_uuid)',
      );
      await db.execute(
        'CREATE INDEX sync_conflict_audit_conflict_idx ON ${DatabaseTables.syncConflictAuditLogs}(conflict_uuid, created_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 4,
    description: 'Add treatment plan local cache tables',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.treatmentPlans} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          doctor_id INTEGER,
          branch_id INTEGER,
          plan_number TEXT,
          title TEXT NOT NULL,
          status TEXT NOT NULL,
          approval_status TEXT NOT NULL,
          estimated_total REAL NOT NULL DEFAULT 0,
          progress_percent INTEGER NOT NULL DEFAULT 0,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.treatmentPlanStages} (
          uuid TEXT PRIMARY KEY,
          treatment_plan_uuid TEXT NOT NULL,
          name TEXT NOT NULL,
          sequence INTEGER NOT NULL DEFAULT 1,
          status TEXT NOT NULL,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(treatment_plan_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.treatmentPlanItems} (
          uuid TEXT PRIMARY KEY,
          treatment_plan_uuid TEXT NOT NULL,
          stage_uuid TEXT,
          patient_uuid TEXT NOT NULL,
          tooth_number TEXT,
          visit_uuid TEXT,
          status TEXT NOT NULL,
          estimated_total REAL NOT NULL DEFAULT 0,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(treatment_plan_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(stage_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(visit_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE INDEX treatment_plans_patient_idx ON ${DatabaseTables.treatmentPlans}(patient_uuid, status)',
      );
      await db.execute(
        'CREATE INDEX treatment_plans_approval_idx ON ${DatabaseTables.treatmentPlans}(approval_status, updated_at)',
      );
      await db.execute(
        'CREATE INDEX treatment_plan_stages_plan_idx ON ${DatabaseTables.treatmentPlanStages}(treatment_plan_uuid, sequence)',
      );
      await db.execute(
        'CREATE INDEX treatment_plan_items_plan_idx ON ${DatabaseTables.treatmentPlanItems}(treatment_plan_uuid, status)',
      );
      await db.execute(
        'CREATE INDEX treatment_plan_items_tooth_idx ON ${DatabaseTables.treatmentPlanItems}(patient_uuid, tooth_number)',
      );
    },
  ),
  DatabaseMigration(
    version: 5,
    description: 'Add enterprise dental chart clinical link cache tables',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.dentalChartItemSurfaces} (
          uuid TEXT PRIMARY KEY,
          dental_chart_item_uuid TEXT NOT NULL,
          surface TEXT NOT NULL,
          condition_code TEXT,
          status TEXT NOT NULL,
          severity TEXT NOT NULL,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(dental_chart_item_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.clinicalAttachments} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          tooth_number TEXT,
          surface TEXT,
          type TEXT NOT NULL,
          title TEXT NOT NULL,
          local_file_path TEXT,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.clinicalLabCases} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          patient_name TEXT,
          doctor_id INTEGER,
          doctor_name TEXT,
          tooth_number TEXT,
          tooth_numbers TEXT,
          surface TEXT,
          service_id INTEGER,
          service_name TEXT,
          lab_supplier_id INTEGER,
          lab_supplier_name TEXT,
          lab_purchase_id INTEGER,
          lab_purchase_number TEXT,
          lab_supplier_invoice_number TEXT,
          expected_lab_cost REAL DEFAULT 0,
          actual_lab_cost REAL DEFAULT 0,
          lab_payment_status TEXT,
          work_type TEXT NOT NULL,
          lab_name TEXT,
          status TEXT NOT NULL,
          sent_at TEXT,
          due_at TEXT,
          received_at TEXT,
          fitted_at TEXT,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.clinicalPrescriptions} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          tooth_number TEXT,
          surface TEXT,
          prescription_number TEXT,
          status TEXT NOT NULL,
          issued_at TEXT,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.clinicalPrescriptionItems} (
          uuid TEXT PRIMARY KEY,
          clinical_prescription_uuid TEXT NOT NULL,
          medication_name TEXT NOT NULL,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(clinical_prescription_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.clinicalNotes} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          tooth_number TEXT,
          surface TEXT,
          note_type TEXT NOT NULL,
          title TEXT,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE INDEX dental_chart_surface_item_idx ON ${DatabaseTables.dentalChartItemSurfaces}(dental_chart_item_uuid, surface)',
      );
      await db.execute(
        'CREATE INDEX clinical_attachments_tooth_idx ON ${DatabaseTables.clinicalAttachments}(patient_uuid, tooth_number, type)',
      );
      await db.execute(
        'CREATE INDEX clinical_lab_cases_tooth_idx ON ${DatabaseTables.clinicalLabCases}(patient_uuid, tooth_number, status)',
      );
      await db.execute(
        'CREATE INDEX clinical_prescriptions_tooth_idx ON ${DatabaseTables.clinicalPrescriptions}(patient_uuid, tooth_number, status)',
      );
      await db.execute(
        'CREATE INDEX clinical_prescription_items_prescription_idx ON ${DatabaseTables.clinicalPrescriptionItems}(clinical_prescription_uuid, medication_name)',
      );
      await db.execute(
        'CREATE INDEX clinical_notes_tooth_idx ON ${DatabaseTables.clinicalNotes}(patient_uuid, tooth_number, note_type)',
      );
    },
  ),
  DatabaseMigration(
    version: 6,
    description: 'Add enterprise settings local cache table',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.enterpriseSettings} (
          uuid TEXT PRIMARY KEY,
          category TEXT NOT NULL,
          key TEXT NOT NULL,
          scope_type TEXT NOT NULL,
          scope_key TEXT NOT NULL,
          clinic_id INTEGER,
          branch_id INTEGER,
          user_uuid TEXT,
          value TEXT,
          value_type TEXT NOT NULL DEFAULT 'json',
          label TEXT NOT NULL,
          description TEXT,
          is_sensitive INTEGER NOT NULL DEFAULT 0,
          is_overridable INTEGER NOT NULL DEFAULT 1,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(user_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE UNIQUE INDEX enterprise_settings_scope_uq ON ${DatabaseTables.enterpriseSettings}(category, key, scope_key)',
      );
      await db.execute(
        'CREATE INDEX enterprise_settings_category_idx ON ${DatabaseTables.enterpriseSettings}(category, scope_type, scope_key)',
      );
      await db.execute(
        'CREATE INDEX enterprise_settings_branch_idx ON ${DatabaseTables.enterpriseSettings}(branch_id, category)',
      );
      await db.execute(
        'CREATE INDEX enterprise_settings_user_idx ON ${DatabaseTables.enterpriseSettings}(user_uuid, category)',
      );
      await db.execute(
        'CREATE INDEX enterprise_settings_sync_status_idx ON ${DatabaseTables.enterpriseSettings}(sync_status, updated_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 7,
    description: 'Add durable accounting local cache tables',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.invoices} (
          uuid TEXT PRIMARY KEY,
          id INTEGER,
          patient_uuid TEXT NOT NULL,
          patient_id INTEGER,
          patient_name TEXT,
          visit_id INTEGER,
          visit_uuid TEXT,
          doctor_id INTEGER,
          branch_id INTEGER,
          invoice_number TEXT,
          invoice_date TEXT NOT NULL,
          due_date TEXT,
          subtotal REAL NOT NULL DEFAULT 0,
          discount_type TEXT,
          discount_value REAL NOT NULL DEFAULT 0,
          tax_value REAL NOT NULL DEFAULT 0,
          total REAL NOT NULL DEFAULT 0,
          paid_amount REAL NOT NULL DEFAULT 0,
          remaining_amount REAL NOT NULL DEFAULT 0,
          status TEXT NOT NULL DEFAULT 'unpaid',
          notes TEXT,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(visit_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.invoiceItems} (
          uuid TEXT PRIMARY KEY,
          id INTEGER,
          invoice_uuid TEXT NOT NULL,
          service_id INTEGER,
          treatment_plan_item_id INTEGER,
          visit_id INTEGER,
          visit_uuid TEXT,
          clinical_lab_case_id INTEGER,
          clinical_lab_case_uuid TEXT,
          has_lab_work INTEGER NOT NULL DEFAULT 0,
          tooth_number TEXT,
          surface TEXT,
          description TEXT NOT NULL,
          quantity REAL NOT NULL DEFAULT 1,
          unit_price REAL NOT NULL DEFAULT 0,
          catalog_unit_price REAL,
          price_override_reason TEXT,
          discount_value REAL NOT NULL DEFAULT 0,
          tax_value REAL NOT NULL DEFAULT 0,
          total REAL NOT NULL DEFAULT 0,
          payload TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(invoice_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(visit_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.payments} (
          uuid TEXT PRIMARY KEY,
          id INTEGER,
          patient_uuid TEXT NOT NULL,
          patient_id INTEGER,
          patient_name TEXT,
          invoice_id INTEGER,
          invoice_uuid TEXT,
          invoice_number TEXT,
          refunded_payment_id INTEGER,
          refunded_payment_uuid TEXT,
          branch_id INTEGER,
          cashbox_id INTEGER,
          cashbox_uuid TEXT,
          bank_account_id INTEGER,
          bank_account_uuid TEXT,
          amount REAL NOT NULL DEFAULT 0,
          payment_method TEXT NOT NULL,
          payment_date TEXT NOT NULL,
          is_refund INTEGER NOT NULL DEFAULT 0,
          reference_number TEXT,
          notes TEXT,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(invoice_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE INDEX invoices_patient_idx ON ${DatabaseTables.invoices}(patient_uuid, invoice_date)',
      );
      await db.execute(
        'CREATE INDEX invoices_visit_idx ON ${DatabaseTables.invoices}(visit_uuid, invoice_date)',
      );
      await db.execute(
        'CREATE INDEX invoices_status_idx ON ${DatabaseTables.invoices}(status, invoice_date)',
      );
      await db.execute(
        'CREATE INDEX invoices_sync_status_idx ON ${DatabaseTables.invoices}(sync_status, updated_at)',
      );
      await db.execute(
        'CREATE INDEX invoice_items_invoice_idx ON ${DatabaseTables.invoiceItems}(invoice_uuid)',
      );
      await db.execute(
        'CREATE INDEX invoice_items_visit_idx ON ${DatabaseTables.invoiceItems}(visit_uuid)',
      );
      await db.execute(
        'CREATE INDEX payments_patient_idx ON ${DatabaseTables.payments}(patient_uuid, payment_date)',
      );
      await db.execute(
        'CREATE INDEX payments_invoice_idx ON ${DatabaseTables.payments}(invoice_uuid, payment_date)',
      );
      await db.execute(
        'CREATE INDEX payments_sync_status_idx ON ${DatabaseTables.payments}(sync_status, updated_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 8,
    description: 'Add durable notification local cache table',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.notifications} (
          uuid TEXT PRIMARY KEY,
          type TEXT NOT NULL,
          category TEXT NOT NULL,
          priority TEXT NOT NULL,
          status TEXT NOT NULL,
          channel TEXT NOT NULL,
          title TEXT NOT NULL,
          body TEXT,
          actor_name TEXT,
          action_url TEXT,
          source_type TEXT,
          source_id TEXT,
          scheduled_for TEXT,
          delivered_at TEXT,
          read_at TEXT,
          dismissed_at TEXT,
          expires_at TEXT,
          push_ready INTEGER NOT NULL DEFAULT 0,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE INDEX notifications_status_idx ON ${DatabaseTables.notifications}(status, read_at, created_at)',
      );
      await db.execute(
        'CREATE INDEX notifications_category_idx ON ${DatabaseTables.notifications}(category, created_at)',
      );
      await db.execute(
        'CREATE INDEX notifications_sync_status_idx ON ${DatabaseTables.notifications}(sync_status, updated_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 9,
    description: 'Add consent template and patient consent local cache tables',
    up: (db) async {
      await db.execute('''
        CREATE TABLE ${DatabaseTables.consentTemplates} (
          uuid TEXT PRIMARY KEY,
          code TEXT NOT NULL,
          title TEXT NOT NULL,
          version_label TEXT NOT NULL DEFAULT '1.0',
          is_active INTEGER NOT NULL DEFAULT 1,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE ${DatabaseTables.patientConsents} (
          uuid TEXT PRIMARY KEY,
          patient_uuid TEXT NOT NULL,
          consent_template_uuid TEXT,
          template_code TEXT,
          title TEXT NOT NULL,
          status TEXT NOT NULL,
          signed_at TEXT,
          revoked_at TEXT,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(patient_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(consent_template_uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');

      await db.execute(
        'CREATE UNIQUE INDEX consent_templates_code_idx ON ${DatabaseTables.consentTemplates}(code)',
      );
      await db.execute(
        'CREATE INDEX consent_templates_active_idx ON ${DatabaseTables.consentTemplates}(is_active, title)',
      );
      await db.execute(
        'CREATE INDEX consent_templates_sync_status_idx ON ${DatabaseTables.consentTemplates}(sync_status, updated_at)',
      );
      await db.execute(
        'CREATE INDEX patient_consents_patient_idx ON ${DatabaseTables.patientConsents}(patient_uuid, status, updated_at)',
      );
      await db.execute(
        'CREATE INDEX patient_consents_template_idx ON ${DatabaseTables.patientConsents}(consent_template_uuid)',
      );
      await db.execute(
        'CREATE INDEX patient_consents_sync_status_idx ON ${DatabaseTables.patientConsents}(sync_status, updated_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 10,
    description:
        'Add offline cache tables for inventory, HR, assets, reports, and backups',
    up: (db) async {
      Future<void> createEntityTable(
        String table,
        String columns, {
        bool conflictPayload = true,
      }) async {
        await db.execute('''
          CREATE TABLE $table (
            uuid TEXT PRIMARY KEY,
            $columns
            payload TEXT NOT NULL,
            ${conflictPayload ? 'conflict_payload TEXT,' : ''}
            sync_status TEXT NOT NULL DEFAULT 'synced',
            version INTEGER NOT NULL DEFAULT 1,
            last_synced_at TEXT,
            deleted_at TEXT,
            device_id TEXT,
            created_at TEXT,
            updated_at TEXT,
            FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
              DEFERRABLE INITIALLY DEFERRED,
            FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
          )
        ''');
      }

      await db.execute('''
        CREATE TABLE ${DatabaseTables.inventoryCategories} (
          id INTEGER PRIMARY KEY,
          code TEXT NOT NULL,
          name TEXT NOT NULL,
          payload TEXT NOT NULL,
          updated_at TEXT
        )
      ''');

      await createEntityTable(DatabaseTables.suppliers, '''
            id INTEGER,
            name TEXT NOT NULL,
            phone TEXT,
            email TEXT,
            status TEXT NOT NULL DEFAULT 'active',
            current_balance REAL NOT NULL DEFAULT 0,
        ''');

      await createEntityTable(DatabaseTables.inventoryItems, '''
            id INTEGER,
            name TEXT NOT NULL,
            category_id INTEGER,
            supplier_uuid TEXT,
            sku TEXT,
            barcode TEXT,
            unit TEXT NOT NULL DEFAULT 'piece',
            quantity_on_hand REAL NOT NULL DEFAULT 0,
            minimum_quantity REAL NOT NULL DEFAULT 0,
            expiry_date TEXT,
            branch_id INTEGER,
            status TEXT NOT NULL DEFAULT 'active',
            is_low_stock INTEGER NOT NULL DEFAULT 0,
            is_expiring_soon INTEGER NOT NULL DEFAULT 0,
        ''');

      await createEntityTable(DatabaseTables.inventoryMovements, '''
            inventory_item_uuid TEXT NOT NULL,
            type TEXT NOT NULL,
            quantity REAL NOT NULL DEFAULT 0,
            balance_after REAL NOT NULL DEFAULT 0,
            occurred_at TEXT NOT NULL,
        ''', conflictPayload: false);

      await createEntityTable(DatabaseTables.purchases, '''
            supplier_uuid TEXT,
            branch_id INTEGER,
            purchase_number TEXT,
            purchase_date TEXT NOT NULL,
            total REAL NOT NULL DEFAULT 0,
            paid_amount REAL NOT NULL DEFAULT 0,
            remaining_amount REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'unpaid',
        ''');

      await createEntityTable(DatabaseTables.purchaseItems, '''
            purchase_uuid TEXT NOT NULL,
            inventory_item_uuid TEXT,
            description TEXT NOT NULL,
            quantity REAL NOT NULL DEFAULT 0,
            unit_price REAL NOT NULL DEFAULT 0,
            total REAL NOT NULL DEFAULT 0,
        ''', conflictPayload: false);

      await createEntityTable(DatabaseTables.supplierPayments, '''
            id INTEGER,
            supplier_uuid TEXT,
            purchase_uuid TEXT,
            branch_id INTEGER,
            cashbox_uuid TEXT,
            bank_account_uuid TEXT,
            payment_date TEXT NOT NULL,
            payment_method TEXT NOT NULL DEFAULT 'cash',
            reference_number TEXT,
            amount REAL NOT NULL DEFAULT 0,
        ''');

      await createEntityTable(DatabaseTables.assets, '''
            id INTEGER,
            branch_id INTEGER,
            category_code TEXT,
            name TEXT NOT NULL,
            serial_number TEXT,
            supplier_uuid TEXT,
            location TEXT,
            status TEXT NOT NULL DEFAULT 'active',
            purchase_date TEXT,
            purchase_price REAL NOT NULL DEFAULT 0,
        ''');

      await createEntityTable(DatabaseTables.assetMaintenance, '''
            asset_uuid TEXT NOT NULL,
            scheduled_date TEXT NOT NULL,
            completed_date TEXT,
            cost REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'scheduled',
        ''', conflictPayload: false);

      await createEntityTable(DatabaseTables.doctors, '''
            id INTEGER,
            name TEXT NOT NULL,
            specialty TEXT,
            phone TEXT,
            email TEXT,
            status TEXT NOT NULL DEFAULT 'active',
        ''');

      await createEntityTable(DatabaseTables.employees, '''
            id INTEGER,
            name TEXT NOT NULL,
            phone TEXT,
            email TEXT,
            job_title TEXT,
            branch_id INTEGER,
            status TEXT NOT NULL DEFAULT 'active',
        ''');

      await createEntityTable(DatabaseTables.employeeAttendance, '''
            employee_uuid TEXT NOT NULL,
            employee_name TEXT,
            attendance_date TEXT NOT NULL,
            check_in TEXT,
            check_out TEXT,
            status TEXT NOT NULL DEFAULT 'present',
        ''');

      await createEntityTable(DatabaseTables.employeeLeaves, '''
            employee_uuid TEXT NOT NULL,
            employee_name TEXT,
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            type TEXT NOT NULL DEFAULT 'annual',
            status TEXT NOT NULL DEFAULT 'pending',
            notes TEXT,
        ''');

      await createEntityTable(DatabaseTables.payrolls, '''
            year INTEGER NOT NULL,
            month INTEGER NOT NULL,
            gross_total REAL NOT NULL DEFAULT 0,
            deductions_total REAL NOT NULL DEFAULT 0,
            advances_total REAL NOT NULL DEFAULT 0,
            net_total REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'draft',
        ''');

      await createEntityTable(DatabaseTables.doctorCommissions, '''
            doctor_uuid TEXT,
            doctor_name TEXT NOT NULL,
            revenue_amount REAL NOT NULL DEFAULT 0,
            commission_amount REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'due',
        ''', conflictPayload: false);

      await db.execute('''
        CREATE TABLE ${DatabaseTables.reportCache} (
          cache_key TEXT PRIMARY KEY,
          report TEXT NOT NULL,
          filters TEXT NOT NULL,
          payload TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await createEntityTable(DatabaseTables.reportExports, '''
            report TEXT NOT NULL,
            format TEXT NOT NULL,
            status TEXT NOT NULL,
            filename TEXT,
            size_bytes INTEGER NOT NULL DEFAULT 0,
            completed_at TEXT,
        ''', conflictPayload: false);

      await createEntityTable(DatabaseTables.scheduledReports, '''
            name TEXT NOT NULL,
            report TEXT NOT NULL,
            format TEXT NOT NULL,
            enabled INTEGER NOT NULL DEFAULT 1,
            frequency TEXT NOT NULL,
            time_of_day TEXT NOT NULL,
            timezone TEXT NOT NULL,
        ''');

      await createEntityTable(DatabaseTables.backupRuns, '''
            type TEXT NOT NULL,
            status TEXT NOT NULL,
            storage_disk TEXT NOT NULL,
            filename TEXT,
            size_bytes INTEGER NOT NULL DEFAULT 0,
            completed_at TEXT,
        ''', conflictPayload: false);

      await createEntityTable(DatabaseTables.backupSchedules, '''
            name TEXT NOT NULL,
            enabled INTEGER NOT NULL DEFAULT 1,
            frequency TEXT NOT NULL,
            time_of_day TEXT NOT NULL,
            timezone TEXT NOT NULL,
            target_disk TEXT NOT NULL,
        ''');

      for (final table in [
        DatabaseTables.suppliers,
        DatabaseTables.inventoryItems,
        DatabaseTables.purchases,
        DatabaseTables.supplierPayments,
        DatabaseTables.assets,
        DatabaseTables.doctors,
        DatabaseTables.employees,
        DatabaseTables.employeeAttendance,
        DatabaseTables.employeeLeaves,
        DatabaseTables.payrolls,
        DatabaseTables.scheduledReports,
        DatabaseTables.backupSchedules,
      ]) {
        await db.execute(
          'CREATE INDEX ${table}_sync_status_idx ON $table(sync_status, updated_at)',
        );
      }

      await db.execute(
        'CREATE INDEX inventory_items_branch_idx ON ${DatabaseTables.inventoryItems}(branch_id, status)',
      );
      await db.execute(
        'CREATE INDEX inventory_items_stock_idx ON ${DatabaseTables.inventoryItems}(is_low_stock, is_expiring_soon)',
      );
      await db.execute(
        'CREATE INDEX inventory_movements_item_idx ON ${DatabaseTables.inventoryMovements}(inventory_item_uuid, occurred_at)',
      );
      await db.execute(
        'CREATE INDEX purchases_branch_idx ON ${DatabaseTables.purchases}(branch_id, purchase_date)',
      );
      await db.execute(
        'CREATE INDEX purchase_items_purchase_idx ON ${DatabaseTables.purchaseItems}(purchase_uuid)',
      );
      await db.execute(
        'CREATE INDEX supplier_payments_supplier_idx ON ${DatabaseTables.supplierPayments}(supplier_uuid, payment_date)',
      );
      await db.execute(
        'CREATE INDEX supplier_payments_purchase_idx ON ${DatabaseTables.supplierPayments}(purchase_uuid, payment_date)',
      );
      await db.execute(
        'CREATE INDEX assets_branch_idx ON ${DatabaseTables.assets}(branch_id, status)',
      );
      await db.execute(
        'CREATE INDEX asset_maintenance_asset_idx ON ${DatabaseTables.assetMaintenance}(asset_uuid, scheduled_date)',
      );
      await db.execute(
        'CREATE INDEX employees_branch_idx ON ${DatabaseTables.employees}(branch_id, status)',
      );
      await db.execute(
        'CREATE INDEX attendance_employee_date_idx ON ${DatabaseTables.employeeAttendance}(employee_uuid, attendance_date)',
      );
      await db.execute(
        'CREATE INDEX employee_leaves_employee_date_idx ON ${DatabaseTables.employeeLeaves}(employee_uuid, start_date, end_date)',
      );
      await db.execute(
        'CREATE INDEX report_cache_report_idx ON ${DatabaseTables.reportCache}(report, updated_at)',
      );
    },
  ),
  DatabaseMigration(
    version: 11,
    description: 'Add offline cache table for employee leave requests',
    up: (db) async {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseTables.employeeLeaves} (
          uuid TEXT PRIMARY KEY,
          employee_uuid TEXT NOT NULL,
          employee_name TEXT,
          start_date TEXT NOT NULL,
          end_date TEXT NOT NULL,
          type TEXT NOT NULL DEFAULT 'annual',
          status TEXT NOT NULL DEFAULT 'pending',
          notes TEXT,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS employee_leaves_sync_status_idx ON ${DatabaseTables.employeeLeaves}(sync_status, updated_at)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS employee_leaves_employee_date_idx ON ${DatabaseTables.employeeLeaves}(employee_uuid, start_date, end_date)',
      );
    },
  ),
  DatabaseMigration(
    version: 12,
    description: 'Add offline cache table for supplier payments',
    up: (db) async {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseTables.supplierPayments} (
          uuid TEXT PRIMARY KEY,
          id INTEGER,
          supplier_uuid TEXT,
          purchase_uuid TEXT,
          branch_id INTEGER,
          cashbox_uuid TEXT,
          bank_account_uuid TEXT,
          payment_date TEXT NOT NULL,
          payment_method TEXT NOT NULL DEFAULT 'cash',
          reference_number TEXT,
          amount REAL NOT NULL DEFAULT 0,
          payload TEXT NOT NULL,
          conflict_payload TEXT,
          sync_status TEXT NOT NULL DEFAULT 'synced',
          version INTEGER NOT NULL DEFAULT 1,
          last_synced_at TEXT,
          deleted_at TEXT,
          device_id TEXT,
          created_at TEXT,
          updated_at TEXT,
          FOREIGN KEY(uuid) REFERENCES ${DatabaseTables.entityRegistry}(uuid)
            DEFERRABLE INITIALLY DEFERRED,
          FOREIGN KEY(device_id) REFERENCES ${DatabaseTables.localDevices}(device_id)
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS supplier_payments_sync_status_idx ON ${DatabaseTables.supplierPayments}(sync_status, updated_at)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS supplier_payments_supplier_idx ON ${DatabaseTables.supplierPayments}(supplier_uuid, payment_date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS supplier_payments_purchase_idx ON ${DatabaseTables.supplierPayments}(purchase_uuid, payment_date)',
      );
    },
  ),
  DatabaseMigration(
    version: 13,
    description: 'Add tooth surface to local invoice item cache',
    up: (db) async {
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DatabaseTables.invoiceItems})',
      );
      final hasSurface = columns.any((column) => column['name'] == 'surface');
      if (!hasSurface) {
        await db.execute(
          'ALTER TABLE ${DatabaseTables.invoiceItems} ADD COLUMN surface TEXT',
        );
      }
    },
  ),
  DatabaseMigration(
    version: 14,
    description: 'Expand local lab case workflow cache fields',
    up: (db) async {
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DatabaseTables.clinicalLabCases})',
      );
      final names = columns.map((column) => column['name']).toSet();
      Future<void> addColumn(String name, String definition) async {
        if (!names.contains(name)) {
          await db.execute(
            'ALTER TABLE ${DatabaseTables.clinicalLabCases} ADD COLUMN $name $definition',
          );
        }
      }

      await addColumn('patient_name', 'TEXT');
      await addColumn('doctor_id', 'INTEGER');
      await addColumn('doctor_name', 'TEXT');
      await addColumn('tooth_numbers', 'TEXT');
      await addColumn('service_id', 'INTEGER');
      await addColumn('service_name', 'TEXT');
      await addColumn('lab_name', 'TEXT');
      await addColumn('sent_at', 'TEXT');
      await addColumn('received_at', 'TEXT');
      await addColumn('fitted_at', 'TEXT');
    },
  ),
  DatabaseMigration(
    version: 15,
    description: 'Add local lab supplier and cost fields',
    up: (db) async {
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DatabaseTables.clinicalLabCases})',
      );
      final names = columns.map((column) => column['name']).toSet();
      Future<void> addColumn(String name, String definition) async {
        if (!names.contains(name)) {
          await db.execute(
            'ALTER TABLE ${DatabaseTables.clinicalLabCases} ADD COLUMN $name $definition',
          );
        }
      }

      await addColumn('lab_supplier_id', 'INTEGER');
      await addColumn('lab_supplier_name', 'TEXT');
      await addColumn('lab_purchase_id', 'INTEGER');
      await addColumn('lab_purchase_number', 'TEXT');
      await addColumn('lab_supplier_invoice_number', 'TEXT');
      await addColumn('expected_lab_cost', 'REAL DEFAULT 0');
      await addColumn('actual_lab_cost', 'REAL DEFAULT 0');
      await addColumn('lab_payment_status', 'TEXT');
    },
  ),
  DatabaseMigration(
    version: 16,
    description: 'Link local invoice items to clinical lab cases',
    up: (db) async {
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DatabaseTables.invoiceItems})',
      );
      final names = columns.map((column) => column['name']).toSet();
      Future<void> addColumn(String name, String definition) async {
        if (!names.contains(name)) {
          await db.execute(
            'ALTER TABLE ${DatabaseTables.invoiceItems} ADD COLUMN $name $definition',
          );
        }
      }

      await addColumn('clinical_lab_case_id', 'INTEGER');
      await addColumn('clinical_lab_case_uuid', 'TEXT');
      await addColumn('has_lab_work', 'INTEGER NOT NULL DEFAULT 0');
    },
  ),
  DatabaseMigration(
    version: 17,
    description: 'Add local invoice item price override metadata',
    up: (db) async {
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DatabaseTables.invoiceItems})',
      );
      final names = columns.map((column) => column['name']).toSet();
      Future<void> addColumn(String name, String definition) async {
        if (!names.contains(name)) {
          await db.execute(
            'ALTER TABLE ${DatabaseTables.invoiceItems} ADD COLUMN $name $definition',
          );
        }
      }

      await addColumn('catalog_unit_price', 'REAL');
      await addColumn('price_override_reason', 'TEXT');
    },
  ),
];
