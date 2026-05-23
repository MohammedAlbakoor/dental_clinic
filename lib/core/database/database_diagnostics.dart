import 'app_database.dart';

class DatabaseTableDiagnostics {
  const DatabaseTableDiagnostics({
    required this.name,
    required this.rowCount,
    required this.indexes,
  });

  final String name;
  final int rowCount;
  final List<String> indexes;
}

class DatabaseDiagnosticsReport {
  const DatabaseDiagnosticsReport({
    required this.path,
    required this.userVersion,
    required this.foreignKeysEnabled,
    required this.integrityCheck,
    required this.foreignKeyViolations,
    required this.tables,
    required this.pendingSyncOperations,
  });

  final String path;
  final int userVersion;
  final bool foreignKeysEnabled;
  final String integrityCheck;
  final int foreignKeyViolations;
  final List<DatabaseTableDiagnostics> tables;
  final int pendingSyncOperations;

  bool get isHealthy =>
      integrityCheck == 'ok' && foreignKeyViolations == 0 && foreignKeysEnabled;
}

class DatabaseDiagnostics {
  DatabaseDiagnostics({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<DatabaseDiagnosticsReport> collect() async {
    final db = await _database.database;
    final databaseList = await db.rawQuery('PRAGMA database_list');
    final path = databaseList.isEmpty
        ? ''
        : databaseList.first['file']?.toString() ?? '';
    final userVersion = await db.rawQuery('PRAGMA user_version');
    final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
    final integrity = await db.rawQuery('PRAGMA integrity_check');
    final foreignKeyCheck = await db.rawQuery('PRAGMA foreign_key_check');
    final tableRows = await db.rawQuery('''
      SELECT name
      FROM sqlite_master
      WHERE type = 'table'
        AND name NOT LIKE 'sqlite_%'
      ORDER BY name ASC
    ''');

    final tables = <DatabaseTableDiagnostics>[];
    for (final tableRow in tableRows) {
      final name = tableRow['name']?.toString() ?? '';
      if (name.isEmpty) {
        continue;
      }
      final countRows = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM $name',
      );
      final indexes = await db.rawQuery('PRAGMA index_list($name)');
      tables.add(
        DatabaseTableDiagnostics(
          name: name,
          rowCount:
              int.tryParse(countRows.first['count']?.toString() ?? '') ?? 0,
          indexes: [
            for (final index in indexes) index['name']?.toString() ?? '',
          ],
        ),
      );
    }

    final outboxCount = await db.rawQuery(
      "SELECT COUNT(*) AS count FROM sync_outbox WHERE sync_status = 'pending'",
    );

    return DatabaseDiagnosticsReport(
      path: path,
      userVersion:
          int.tryParse(userVersion.first['user_version']?.toString() ?? '') ??
          0,
      foreignKeysEnabled:
          int.tryParse(foreignKeys.first['foreign_keys']?.toString() ?? '') ==
          1,
      integrityCheck: integrity.first['integrity_check']?.toString() ?? '',
      foreignKeyViolations: foreignKeyCheck.length,
      tables: tables,
      pendingSyncOperations:
          int.tryParse(outboxCount.first['count']?.toString() ?? '') ?? 0,
    );
  }
}
