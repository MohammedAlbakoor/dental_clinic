import 'package:sqflite_common_ffi/sqflite_ffi.dart';

typedef MigrationStep = Future<void> Function(DatabaseExecutor db);

class DatabaseMigration {
  const DatabaseMigration({
    required this.version,
    required this.description,
    required this.up,
  });

  final int version;
  final String description;
  final MigrationStep up;
}

class DatabaseMigrator {
  DatabaseMigrator(List<DatabaseMigration> migrations)
    : migrations = List.unmodifiable(migrations) {
    _validate();
  }

  final List<DatabaseMigration> migrations;

  int get latestVersion => migrations.isEmpty ? 1 : migrations.last.version;

  Future<void> create(Database db, int version) async {
    await _ensureMigrationTable(db);
    for (final migration in migrations.where(
      (item) => item.version <= version,
    )) {
      await _run(db, migration);
    }
  }

  Future<void> upgrade(Database db, int oldVersion, int newVersion) async {
    await _ensureMigrationTable(db);
    for (final migration in migrations.where(
      (item) => item.version > oldVersion && item.version <= newVersion,
    )) {
      await _run(db, migration);
    }
  }

  Future<void> _run(DatabaseExecutor db, DatabaseMigration migration) async {
    await migration.up(db);
    await db.insert('schema_migrations', {
      'version': migration.version,
      'description': migration.description,
      'applied_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _ensureMigrationTable(DatabaseExecutor db) {
    return db.execute('''
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version INTEGER PRIMARY KEY,
        description TEXT NOT NULL,
        applied_at TEXT NOT NULL
      )
    ''');
  }

  void _validate() {
    for (var index = 0; index < migrations.length; index += 1) {
      final expected = index + 1;
      final actual = migrations[index].version;
      if (actual != expected) {
        throw StateError(
          'Database migrations must be contiguous. Expected $expected, got $actual.',
        );
      }
    }
  }
}
