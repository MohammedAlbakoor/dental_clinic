import 'sync_operation.dart';
import 'sync_pull_local_applier.dart';

typedef SyncPullApplier = Future<void> Function(SyncPullChange change);

class SyncEntityRegistration {
  const SyncEntityRegistration({
    required this.entityTable,
    required this.priority,
    this.pushEnabled = true,
    this.pullEnabled = false,
    this.applyPull,
  });

  final String entityTable;
  final int priority;
  final bool pushEnabled;
  final bool pullEnabled;
  final SyncPullApplier? applyPull;
}

class SyncRegistry {
  SyncRegistry(Iterable<SyncEntityRegistration> registrations)
    : _registrations = {
        for (final registration in registrations)
          registration.entityTable: registration,
      };

  factory SyncRegistry.core({SyncPullLocalApplier? pullApplier}) {
    final applier = pullApplier ?? SyncPullLocalApplier();
    return SyncRegistry([
      SyncEntityRegistration(
        entityTable: 'enterprise_settings',
        priority: 5,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'patients',
        priority: 10,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'patient_tags',
        priority: 20,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'appointments',
        priority: 30,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'visits',
        priority: 40,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'dental_chart_items',
        priority: 50,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'dental_chart_item_surfaces',
        priority: 55,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'tooth_events',
        priority: 60,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'clinical_attachments',
        priority: 65,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'clinical_lab_cases',
        priority: 66,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'clinical_prescriptions',
        priority: 67,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'clinical_prescription_items',
        priority: 68,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'clinical_notes',
        priority: 69,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'consent_templates',
        priority: 70,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'patient_consents',
        priority: 71,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'treatment_plans',
        priority: 75,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'treatment_plan_stages',
        priority: 80,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'treatment_plan_items',
        priority: 90,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'invoices',
        priority: 100,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'invoice_items',
        priority: 110,
        pullEnabled: true,
        pushEnabled: false,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'payments',
        priority: 120,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'notifications',
        priority: 130,
        pullEnabled: true,
        pushEnabled: false,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'suppliers',
        priority: 140,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'inventory_items',
        priority: 150,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'inventory_movements',
        priority: 155,
        pullEnabled: true,
        pushEnabled: false,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'purchases',
        priority: 160,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'supplier_payments',
        priority: 165,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'assets',
        priority: 170,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'asset_maintenance',
        priority: 175,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'doctors',
        priority: 180,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'employees',
        priority: 190,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'employee_attendance',
        priority: 200,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'employee_leaves',
        priority: 210,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'payrolls',
        priority: 220,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'doctor_commissions',
        priority: 230,
        pullEnabled: true,
        pushEnabled: false,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'report_exports',
        priority: 240,
        pullEnabled: true,
        pushEnabled: false,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'scheduled_reports',
        priority: 250,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'backup_runs',
        priority: 260,
        pullEnabled: true,
        pushEnabled: false,
        applyPull: applier.apply,
      ),
      SyncEntityRegistration(
        entityTable: 'backup_schedules',
        priority: 270,
        pullEnabled: true,
        applyPull: applier.apply,
      ),
    ]);
  }

  final Map<String, SyncEntityRegistration> _registrations;

  Iterable<SyncEntityRegistration> get registrations => _registrations.values;

  List<String> get pushEntityTables => [
    for (final registration in registrations)
      if (registration.pushEnabled) registration.entityTable,
  ];

  List<String> get pullEntityTables => [
    for (final registration in registrations)
      if (registration.pullEnabled && registration.applyPull != null)
        registration.entityTable,
  ];

  bool canPush(String entityTable) {
    return _registrations[entityTable]?.pushEnabled ?? false;
  }

  SyncEntityRegistration? registrationFor(String entityTable) {
    return _registrations[entityTable];
  }

  List<SyncOperation> orderOperations(List<SyncOperation> operations) {
    final ordered = [...operations];
    ordered.sort((a, b) {
      final priorityA = _registrations[a.entityTable]?.priority ?? 1000;
      final priorityB = _registrations[b.entityTable]?.priority ?? 1000;
      final priorityCompare = priorityA.compareTo(priorityB);
      if (priorityCompare != 0) {
        return priorityCompare;
      }

      final entityCompare = a.entityUuid.compareTo(b.entityUuid);
      if (entityCompare != 0) {
        return entityCompare;
      }

      return a.createdAt.compareTo(b.createdAt);
    });
    return ordered;
  }
}
