import 'package:dental_clinic/core/permissions/permission_keys.dart';
import 'package:dental_clinic/features/reports/presentation/permissions/report_export_permissions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool hasOnly(Set<String> permissions, String permission) {
    return permissions.contains(permission);
  }

  test('blocks every report export without the base export permission', () {
    expect(canExportReport((_) => false, 'dashboard'), isFalse);
    expect(canExportReport((_) => false, 'financial'), isFalse);
  });

  test('allows non-financial exports with the base export permission', () {
    final permissions = {PermissionKeys.reportsExport};

    expect(
      canExportReport(
        (permission) => hasOnly(permissions, permission),
        'dashboard',
      ),
      isTrue,
    );
    expect(
      canExportReport(
        (permission) => hasOnly(permissions, permission),
        'enterprise',
      ),
      isTrue,
    );
  });

  test('requires finance export permission for financial report exports', () {
    final reportsOnly = {PermissionKeys.reportsExport};
    final reportsAndFinance = {
      PermissionKeys.reportsExport,
      PermissionKeys.financeReportsExport,
    };

    expect(
      canExportReport(
        (permission) => hasOnly(reportsOnly, permission),
        'financial',
      ),
      isFalse,
    );
    expect(
      canExportReport(
        (permission) => hasOnly(reportsOnly, permission),
        'revenue_analytics',
      ),
      isFalse,
    );
    expect(
      canExportReport(
        (permission) => hasOnly(reportsAndFinance, permission),
        'financial',
      ),
      isTrue,
    );
    expect(
      canExportReport(
        (permission) => hasOnly(reportsAndFinance, permission),
        'revenue_analytics',
      ),
      isTrue,
    );
  });
}
