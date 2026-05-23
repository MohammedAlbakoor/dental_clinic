import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/features/settings/data/datasources/settings_local_cache.dart';
import 'package:dental_clinic/features/settings/data/models/settings_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late SettingsLocalCache cache;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    cache = SettingsLocalCache(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'remote cache upserts do not overwrite pending local settings',
    () async {
      final original = _setting(value: 'Local Clinic');
      await cache.savePendingAndEnqueue([original]);

      await cache.upsertMany([
        _setting(value: 'Remote Clinic', syncVersion: 5),
      ]);

      final saved = await cache.settings(category: 'clinic');
      expect(saved.single.value, 'Local Clinic');
      expect(saved.single.syncStatus, 'pending');
      expect(await SyncOutboxDao(database: database).pendingCount(), 1);
    },
  );

  test('settings schema decodes validation metadata', () {
    final definition = SettingDefinitionModel.fromJson({
      'key': 'theme_mode',
      'label': 'Theme mode',
      'value_type': 'string',
      'scope_type': 'user',
      'options': ['system', 'light', 'dark'],
      'min': 1,
      'max': 3,
      'pattern': r'^[a-z]+$',
    });

    expect(definition.options, ['system', 'light', 'dark']);
    expect(definition.min, 1);
    expect(definition.max, 3);
    expect(definition.pattern, r'^[a-z]+$');
  });
}

EnterpriseSettingModel _setting({Object? value, int syncVersion = 1}) {
  return EnterpriseSettingModel(
    uuid: 'setting-clinic-name',
    category: 'clinic',
    key: 'clinic_name',
    scopeType: 'clinic',
    scopeKey: 'clinic:default',
    value: value,
    valueType: 'string',
    label: 'Clinic name',
    syncVersion: syncVersion,
    createdAt: DateTime.utc(2026, 5, 17),
    updatedAt: DateTime.utc(2026, 5, 17),
  );
}
