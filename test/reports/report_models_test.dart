import 'package:dental_clinic/features/reports/data/models/report_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('report filters serialize reusable backend query payloads', () {
    final filters = ReportFiltersModel(
      from: DateTime.utc(2026, 5, 1),
      to: DateTime.utc(2026, 5, 17),
      branchId: 2,
      doctorId: 7,
      patientId: 11,
      groupBy: 'week',
    );

    expect(filters.toQueryParameters(), {
      'from': '2026-05-01',
      'to': '2026-05-17',
      'branch_id': 2,
      'doctor_id': 7,
      'patient_id': 11,
      'group_by': 'week',
    });
    expect(filters.hasDateError, isFalse);
  });

  test('report filters detect invalid date ranges before export', () {
    final filters = ReportFiltersModel(
      from: DateTime.utc(2026, 5, 17),
      to: DateTime.utc(2026, 5, 1),
    );

    expect(filters.hasDateError, isTrue);
  });

  test('report export model keeps normalized filters for readiness', () {
    final export = ReportExportModel.fromJson({
      'export_id': 'export-1',
      'report': 'enterprise',
      'format': 'pdf',
      'status': 'queued',
      'filters': {'branch_id': 2, 'group_by': 'month'},
    });

    expect(export.filters, {'branch_id': 2, 'group_by': 'month'});
  });
}
