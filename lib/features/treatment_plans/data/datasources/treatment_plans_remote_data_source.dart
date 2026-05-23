import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../../../accounting/data/models/invoice_model.dart';
import '../models/treatment_plan_filters.dart';
import '../models/treatment_plan_model.dart';

class TreatmentPlansRemoteDataSource {
  const TreatmentPlansRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<TreatmentPlanModel>> list(TreatmentPlanFilters filters) async {
    final response = await _apiClient.get<List<TreatmentPlanModel>>(
      ApiEndpoints.treatmentPlans,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, TreatmentPlanModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<TreatmentPlanModel> get(String uuid) async {
    final response = await _apiClient.get<TreatmentPlanModel>(
      ApiEndpoints.treatmentPlan(uuid),
      decoder: (json) => TreatmentPlanModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(message: 'Treatment plan not found.'));
  }

  Future<TreatmentPlanModel> create(TreatmentPlanModel plan) async {
    final response = await _apiClient.post<TreatmentPlanModel>(
      ApiEndpoints.treatmentPlans,
      data: plan.toPayload(),
      decoder: (json) => TreatmentPlanModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<TreatmentPlanModel> update(TreatmentPlanModel plan) async {
    final response = await _apiClient.put<TreatmentPlanModel>(
      ApiEndpoints.treatmentPlan(plan.uuid),
      data: plan.toPayload(includeSyncVersion: true),
      decoder: (json) => TreatmentPlanModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> delete(TreatmentPlanModel plan) async {
    await _apiClient.delete<void>(
      ApiEndpoints.treatmentPlan(plan.uuid),
      decoder: (_) {},
    );
  }

  Future<TreatmentPlanModel> submit(TreatmentPlanModel plan) {
    return _workflow(ApiEndpoints.treatmentPlanSubmit(plan.uuid), plan);
  }

  Future<TreatmentPlanModel> approve(TreatmentPlanModel plan, {String? note}) {
    return _workflow(ApiEndpoints.treatmentPlanApprove(plan.uuid), plan, note);
  }

  Future<TreatmentPlanModel> reject(TreatmentPlanModel plan, {String? note}) {
    return _workflow(ApiEndpoints.treatmentPlanReject(plan.uuid), plan, note);
  }

  Future<TreatmentPlanModel> patientAccept(TreatmentPlanModel plan) {
    return _workflow(ApiEndpoints.treatmentPlanPatientAccept(plan.uuid), plan);
  }

  Future<TreatmentPlanModel> completeItem({
    required TreatmentPlanModel plan,
    required TreatmentPlanItemModel item,
    String? visitUuid,
  }) async {
    final response = await _apiClient.post<TreatmentPlanModel>(
      ApiEndpoints.treatmentPlanItemComplete(plan.uuid, item.uuid),
      data: {
        'sync_version': plan.syncVersion,
        if (visitUuid != null && visitUuid.isNotEmpty) 'visit_uuid': visitUuid,
      },
      decoder: (json) => TreatmentPlanModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<InvoiceModel> createInvoice(TreatmentPlanModel plan) async {
    final response = await _apiClient.post<InvoiceModel>(
      ApiEndpoints.treatmentPlanInvoice(plan.uuid),
      decoder: (json) => InvoiceModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<TreatmentPlanPdfModel> pdf(TreatmentPlanModel plan) async {
    final response = await _apiClient.get<TreatmentPlanPdfModel>(
      ApiEndpoints.treatmentPlanPdf(plan.uuid),
      decoder: (json) => TreatmentPlanPdfModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<TreatmentPlanModel> _workflow(
    String endpoint,
    TreatmentPlanModel plan, [
    String? note,
  ]) async {
    final response = await _apiClient.post<TreatmentPlanModel>(
      endpoint,
      data: {
        'sync_version': plan.syncVersion,
        if (note != null && note.isNotEmpty) 'note': note,
      },
      decoder: (json) => TreatmentPlanModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) {
      return json;
    }
    return const {};
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) {
      return const [];
    }

    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
