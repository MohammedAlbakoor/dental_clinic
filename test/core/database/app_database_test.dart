import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/features/patients/data/datasources/patients_local_data_source_io.dart';
import 'package:dental_clinic/features/patients/data/models/patient_list_query.dart';
import 'package:dental_clinic/features/patients/data/models/patient_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('creates the unified schema with diagnostics', () async {
    await database.database;

    final diagnostics = await DatabaseDiagnostics(database: database).collect();
    final tableNames = diagnostics.tables.map((table) => table.name).toSet();

    expect(diagnostics.isHealthy, isTrue);
    expect(tableNames, contains(DatabaseTables.patients));
    expect(tableNames, contains(DatabaseTables.appointments));
    expect(tableNames, contains(DatabaseTables.visits));
    expect(tableNames, contains(DatabaseTables.dentalChartItems));
    expect(tableNames, contains(DatabaseTables.syncOutbox));
    expect(tableNames, contains(DatabaseTables.syncConflicts));
    expect(tableNames, contains(DatabaseTables.syncConflictAuditLogs));
    expect(tableNames, contains(DatabaseTables.treatmentPlans));
    expect(tableNames, contains(DatabaseTables.treatmentPlanStages));
    expect(tableNames, contains(DatabaseTables.treatmentPlanItems));
    expect(tableNames, contains(DatabaseTables.invoices));
    expect(tableNames, contains(DatabaseTables.invoiceItems));
    expect(tableNames, contains(DatabaseTables.payments));
    expect(tableNames, contains(DatabaseTables.notifications));
  });

  test('rolls back writes inside failed transactions', () async {
    final metadata = await database.syncMetadata(syncStatus: 'synced');

    try {
      await database.transaction((txn) async {
        await EntityRegistryDao.ensure(
          txn,
          uuid: 'patient-1',
          entityTable: DatabaseTables.patients,
        );
        await txn.insert(DatabaseTables.patients, {
          'uuid': 'patient-1',
          'file_number': 'P-1',
          'full_name': 'Rollback Patient',
          'phone': '555',
          'status': 'active',
          'payload': '{}',
          ...metadata,
        });
        throw StateError('force rollback');
      });
    } on StateError {
      // Expected.
    }

    final rows = await database.read((db) => db.query(DatabaseTables.patients));
    expect(rows, isEmpty);
  });

  test('uses the unified database from typed local datasources', () async {
    final patients = PatientsLocalDataSource(database: database);
    final patient = PatientModel(
      uuid: 'patient-1',
      fileNumber: 'P-1',
      fullName: 'Local Patient',
      phone: '555',
      status: 'active',
    );

    final saved = await patients.createPending(patient);

    expect(saved.syncStatus, PatientSyncStatus.pendingCreate);
    expect(await patients.list(const PatientListQuery()), hasLength(1));
    expect(await SyncOutboxDao(database: database).pendingCount(), 1);

    await patients.deletePending(saved);

    expect(await patients.list(const PatientListQuery()), isEmpty);
    expect(await SyncOutboxDao(database: database).pendingCount(), 2);
  });
}
