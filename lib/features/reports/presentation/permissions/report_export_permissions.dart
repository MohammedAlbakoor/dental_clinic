import '../../../../core/permissions/permission_keys.dart';

const financialExportReports = <String>{
  'financial',
  'revenue_analytics',
  'accounting_analytics',
  'supplier_balances',
  'purchase_invoices',
  'supplier_payments',
  'accounts_payable_aging',
  'invoice_payment_reconciliation',
};

bool canExportReport(
  bool Function(String permission) hasPermission,
  String report,
) {
  if (!hasPermission(PermissionKeys.reportsExport)) {
    return false;
  }
  if (financialExportReports.contains(report)) {
    return hasPermission(PermissionKeys.financeReportsExport);
  }
  return true;
}
