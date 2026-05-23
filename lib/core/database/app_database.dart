import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import 'database_migration.dart';
import 'database_migrations.dart';

typedef DatabaseAction<T> = Future<T> Function(DatabaseExecutor db);

class AppDatabase {
  AppDatabase._({
    DatabaseFactory? factory,
    String? databasePath,
    DatabaseMigrator? migrator,
  }) : _factory = factory,
       _databasePath = databasePath,
       _migrator = migrator ?? DatabaseMigrator(appDatabaseMigrations);

  AppDatabase.test({
    required DatabaseFactory factory,
    required String databasePath,
    DatabaseMigrator? migrator,
  }) : this._(factory: factory, databasePath: databasePath, migrator: migrator);

  static final AppDatabase instance = AppDatabase._();

  final DatabaseFactory? _factory;
  final String? _databasePath;
  final DatabaseMigrator _migrator;
  final Uuid _uuid = const Uuid();

  Database? _database;
  String? _deviceId;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final factory = _factory ?? _defaultFactory();
    final path = _databasePath ?? await _defaultPath();
    _database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _migrator.latestVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          await db.execute('PRAGMA busy_timeout = 5000');
        },
        onCreate: _migrator.create,
        onUpgrade: _migrator.upgrade,
        onDowngrade: (db, oldVersion, newVersion) {
          throw StateError(
            'Database downgrade is unsupported: $oldVersion -> $newVersion.',
          );
        },
        onOpen: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          await db.execute('PRAGMA journal_mode = WAL');
          await db.execute('PRAGMA synchronous = NORMAL');
        },
      ),
    );

    return _database!;
  }

  Future<T> read<T>(DatabaseAction<T> action) async {
    return action(await database);
  }

  Future<T> transaction<T>(DatabaseAction<T> action) async {
    final db = await database;
    return db.transaction<T>((txn) => action(txn));
  }

  Future<Map<String, Object?>> syncMetadata({
    required String syncStatus,
    int version = 1,
    DateTime? lastSyncedAt,
    DateTime? deletedAt,
  }) async {
    return {
      'sync_status': syncStatus,
      'version': version,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
      'device_id': await deviceId(),
    };
  }

  Future<String> deviceId() async {
    if (_deviceId != null) {
      return _deviceId!;
    }

    final db = await database;
    final rows = await db.query(
      'app_metadata',
      columns: const ['value'],
      where: 'key = ?',
      whereArgs: const ['device_id'],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      _deviceId = rows.first['value']?.toString();
      if (_deviceId != null && _deviceId!.isNotEmpty) {
        final now = DateTime.now().toIso8601String();
        await db.insert('local_devices', {
          'device_id': _deviceId,
          'created_at': now,
          'last_seen_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return _deviceId!;
      }
    }

    _deviceId = _uuid.v4();
    final now = DateTime.now().toIso8601String();
    await db.insert('app_metadata', {
      'key': 'device_id',
      'value': _deviceId,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('local_devices', {
      'device_id': _deviceId,
      'created_at': now,
      'last_seen_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return _deviceId!;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  DatabaseFactory _defaultFactory() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    return databaseFactoryFfi;
  }

  Future<String> _defaultPath() async {
    final directory = await getApplicationSupportDirectory();
    return p.join(directory.path, 'dental_clinic.db');
  }
}
