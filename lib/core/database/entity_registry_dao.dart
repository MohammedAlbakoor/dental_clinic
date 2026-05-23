import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database_tables.dart';

class EntityRegistryDao {
  const EntityRegistryDao._();

  static Future<void> ensure(
    DatabaseExecutor db, {
    required String uuid,
    required String entityTable,
  }) async {
    if (uuid.isEmpty) {
      return;
    }

    final now = DateTime.now().toIso8601String();
    await db.insert(DatabaseTables.entityRegistry, {
      'uuid': uuid,
      'entity_table': entityTable,
      'first_seen_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.update(
      DatabaseTables.entityRegistry,
      {'updated_at': now},
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }
}
