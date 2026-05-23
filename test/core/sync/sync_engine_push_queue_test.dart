import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dental_clinic/core/api/api_client.dart';
import 'package:dental_clinic/core/api/api_response.dart';
import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/core/api/endpoints.dart';
import 'package:dental_clinic/core/network/connectivity_service.dart';
import 'package:dental_clinic/core/sync/sync_engine.dart';
import 'package:dental_clinic/core/sync/sync_queue.dart';
import 'package:dental_clinic/features/dental_chart/data/datasources/dental_chart_local_data_source_io.dart';
import 'package:dental_clinic/features/dental_chart/data/models/dental_chart_clinical_models.dart';
import 'package:dental_clinic/features/accounting/data/datasources/accounting_local_data_source_io.dart';
import 'package:dental_clinic/features/accounting/data/models/finance_filters.dart';
import 'package:dental_clinic/features/accounting/data/models/finance_sync_status.dart';
import 'package:dental_clinic/features/accounting/data/models/invoice_item_model.dart';
import 'package:dental_clinic/features/accounting/data/models/invoice_model.dart';
import 'package:dental_clinic/features/accounting/data/models/payment_model.dart';
import 'package:dental_clinic/features/patients/data/datasources/patients_local_data_source_io.dart';
import 'package:dental_clinic/features/patients/data/models/patient_list_query.dart';
import 'package:dental_clinic/features/patients/data/models/patient_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late SyncQueue queue;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    queue = SyncQueue(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('acknowledged push operations mark local records synced', () async {
    final patients = PatientsLocalDataSource(database: database);
    await patients.createPending(
      const PatientModel(
        uuid: '00000000-0000-4000-8000-000000000301',
        fileNumber: 'P-PUSH-001',
        fullName: 'Offline Patient',
        phone: '+966500000301',
        status: 'active',
      ),
    );

    final result = await _engine(
      database,
      queue,
      _FakeApiClient((operations) {
        final operation = operations.single;
        return {
          'acknowledgements': [
            {
              'operation_uuid': operation['operation_uuid'],
              'entity_table': 'patients',
              'entity_uuid': operation['entity_uuid'],
              'status': 'acknowledged',
              'server_version': 2,
              'retryable': false,
              'payload': {
                ...operation['payload'] as Map<String, dynamic>,
                'full_name': 'Server Patient',
                'sync_version': 2,
              },
            },
          ],
          'checkpoint': '2026-05-17T00:00:00Z',
        };
      }),
    ).syncNow(trigger: 'test', push: true, pull: false);

    final saved = (await patients.list(const PatientListQuery())).single;
    final diagnostics = await queue.diagnostics();

    expect(result.acknowledged, 1);
    expect(saved.syncStatus, PatientSyncStatus.synced);
    expect(saved.syncVersion, 2);
    expect(saved.fullName, 'Server Patient');
    expect(diagnostics.acknowledged, 1);
    expect(await queue.dueOperations(), isEmpty);
  });

  test(
    'finance push operations are sent and mark local records synced',
    () async {
      final accounting = AccountingLocalDataSource(database: database);
      final invoice = await accounting.createPendingInvoice(
        InvoiceModel(
          uuid: '00000000-0000-4000-8000-000000000401',
          patientUuid: '00000000-0000-4000-8000-000000000402',
          invoiceDate: DateTime(2026, 5, 17),
          status: 'unpaid',
          total: 100,
          remainingAmount: 100,
          items: const [
            InvoiceItemModel(
              description: 'Offline exam',
              quantity: 1,
              unitPrice: 100,
            ),
          ],
        ),
      );
      final payment = await accounting.createPendingPayment(
        PaymentModel(
          uuid: '00000000-0000-4000-8000-000000000403',
          patientUuid: invoice.patientUuid,
          invoiceUuid: invoice.uuid,
          amount: 40,
          paymentMethod: 'cash',
          paymentDate: DateTime(2026, 5, 17),
        ),
      );

      final result = await _engine(
        database,
        queue,
        _FakeApiClient((operations) {
          return {
            'acknowledgements': [
              for (final operation in operations)
                {
                  'operation_uuid': operation['operation_uuid'],
                  'entity_table': operation['entity_table'],
                  'entity_uuid': operation['entity_uuid'],
                  'status': 'acknowledged',
                  'server_version': 2,
                  'retryable': false,
                  'payload': {
                    ...operation['payload'] as Map<String, dynamic>,
                    'sync_version': 2,
                    if (operation['entity_table'] ==
                        DatabaseTables.invoices) ...{
                      'paid_amount': 40,
                      'remaining_amount': 60,
                      'status': 'partially_paid',
                    },
                  },
                },
            ],
            'checkpoint': '2026-05-17T00:00:00Z',
          };
        }),
      ).syncNow(trigger: 'test', push: true, pull: false);
      final saved = await accounting.invoice(invoice.uuid);
      final payments = await accounting.payments(
        FinanceFilters(
          patientUuid: invoice.patientUuid,
          includeDateRange: false,
        ),
      );
      final diagnostics = await queue.diagnostics();

      expect(result.acknowledged, 2);
      expect(saved?.syncStatus, FinanceSyncStatus.synced);
      expect(saved?.syncVersion, 2);
      expect(
        payments.singleWhere((item) => item.uuid == payment.uuid).syncStatus,
        FinanceSyncStatus.synced,
      );
      expect(diagnostics.acknowledged, 2);
      expect(await queue.dueOperations(), isEmpty);
    },
  );

  test(
    'clinical attachment outbox uploads file before marking local record synced',
    () async {
      final file = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}clinical-upload-test.jpg',
      );
      await file.writeAsBytes([1, 2, 3, 4]);
      addTearDown(() async {
        if (await file.exists()) {
          await file.delete();
        }
      });

      final local = DentalChartLocalDataSource(database: database);
      final attachment = await local.createPendingAttachment(
        ClinicalAttachmentModel(
          uuid: '00000000-0000-4000-8000-000000000501',
          patientUuid: '00000000-0000-4000-8000-000000000502',
          type: 'xray',
          title: 'Offline xray',
          toothNumber: '16',
          surface: 'occlusal',
          visitUuid: '00000000-0000-4000-8000-000000000503',
          originalFilename: 'clinical-upload-test.jpg',
          mimeType: 'image/jpeg',
          fileSize: 4,
          localFilePath: file.path,
        ),
      );
      String? capturedPath;
      List<MapEntry<String, String>> capturedFields = const [];
      List<MapEntry<String, MultipartFile>> capturedFiles = const [];

      final result = await _engine(
        database,
        queue,
        _FakeApiClient(
          (_) => const {},
          attachmentUploadResponse: (path, form) {
            capturedPath = path;
            capturedFields = [...form.fields];
            capturedFiles = [...form.files];
            return {
              'uuid': attachment.uuid,
              'patient_uuid': attachment.patientUuid,
              'type': 'xray',
              'title': 'Offline xray',
              'tooth_number': '16',
              'surface': 'occlusal',
              'visit_uuid': '00000000-0000-4000-8000-000000000503',
              'original_filename': 'clinical-upload-test.jpg',
              'mime_type': 'image/jpeg',
              'file_size': 4,
              'download_url':
                  '/api/clinical-attachments/${attachment.uuid}/download',
              'sync_version': 2,
            };
          },
        ),
      ).syncNow(trigger: 'test', push: true, pull: false);
      final rows = await database.read(
        (db) => db.query(
          DatabaseTables.clinicalAttachments,
          where: 'uuid = ?',
          whereArgs: [attachment.uuid],
        ),
      );
      final saved = ClinicalAttachmentModel.fromJson(
        jsonDecode(rows.single['payload']!.toString()) as Map<String, dynamic>,
      );
      final diagnostics = await queue.diagnostics();

      expect(result.acknowledged, 1);
      expect(
        capturedPath,
        ApiEndpoints.clinicalAttachments(attachment.patientUuid),
      );
      expect(
        capturedFields,
        anyElement(
          isA<MapEntry<String, String>>()
              .having((entry) => entry.key, 'key', 'uuid')
              .having(
                (entry) => entry.value,
                'value',
                '00000000-0000-4000-8000-000000000501',
              ),
        ),
      );
      expect(
        capturedFields,
        anyElement(
          isA<MapEntry<String, String>>()
              .having((entry) => entry.key, 'key', 'visit_uuid')
              .having(
                (entry) => entry.value,
                'value',
                '00000000-0000-4000-8000-000000000503',
              ),
        ),
      );
      expect(capturedFiles.single.key, 'file');
      expect(rows.single['sync_status'], 'synced');
      expect(rows.single['version'], 2);
      expect(saved.fileUploadStatus, 'synced');
      expect(saved.localFilePath, file.path);
      expect(saved.downloadUrl, isNotNull);
      expect(diagnostics.acknowledged, 1);
      expect(await queue.dueOperations(), isEmpty);
    },
  );
}

SyncEngine _engine(AppDatabase database, SyncQueue queue, ApiClient apiClient) {
  return SyncEngine(
    apiClient: apiClient,
    connectivity: _OnlineConnectivityService(),
    database: database,
    queue: queue,
    maxBatchSize: 10,
    maxOperationsPerRun: 10,
  );
}

class _OnlineConnectivityService extends ConnectivityService {
  _OnlineConnectivityService() : super(connectivity: Connectivity());

  @override
  Future<ConnectivityState> current() async {
    return const ConnectivityState([ConnectivityResult.wifi]);
  }

  @override
  Stream<ConnectivityState> watch() {
    return const Stream<ConnectivityState>.empty();
  }
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this._pushResponse, {this.attachmentUploadResponse})
    : super(Dio());

  final Map<String, dynamic> Function(List<Map<String, dynamic>> operations)
  _pushResponse;
  final Map<String, dynamic> Function(String path, FormData form)?
  attachmentUploadResponse;

  @override
  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    T Function(Object? json)? decoder,
  }) async {
    if (data is FormData) {
      final raw = attachmentUploadResponse?.call(path, data) ?? const {};
      await data.finalize().drain<void>();
      return ApiResponse<T>(
        success: true,
        message: 'OK',
        data: decoder == null ? raw as T : decoder(raw),
      );
    }

    final payload = data as Map<String, dynamic>;
    final operations = [
      for (final operation in payload['operations'] as List)
        Map<String, dynamic>.from(operation as Map),
    ];
    final raw = _pushResponse(operations);
    return ApiResponse<T>(
      success: true,
      message: 'OK',
      data: decoder == null ? raw as T : decoder(raw),
    );
  }
}
