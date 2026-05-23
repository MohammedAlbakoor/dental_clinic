<?php

use App\Http\Controllers\Api\AppointmentController;
use App\Http\Controllers\Api\AccountingPeriodController;
use App\Http\Controllers\Api\AssetController;
use App\Http\Controllers\Api\AssetReportController;
use App\Http\Controllers\Api\AttendanceController;
use App\Http\Controllers\Api\AuditLogController;
use App\Http\Controllers\Api\BackupController;
use App\Http\Controllers\Api\BankAccountController;
use App\Http\Controllers\Api\BranchController;
use App\Http\Controllers\Api\CashboxController;
use App\Http\Controllers\Api\CommissionController;
use App\Http\Controllers\Api\ConsentFormController;
use App\Http\Controllers\Api\DentalChartController;
use App\Http\Controllers\Api\DoctorController;
use App\Http\Controllers\Api\EmployeeController;
use App\Http\Controllers\Api\EmployeeLeaveController;
use App\Http\Controllers\Api\EnterpriseSettingsController;
use App\Http\Controllers\Api\ExpenseController;
use App\Http\Controllers\Api\FinancialMonitorController;
use App\Http\Controllers\Api\FinancialReportController;
use App\Http\Controllers\Api\FoundationController;
use App\Http\Controllers\Api\GlobalSearchController;
use App\Http\Controllers\Api\InventoryCategoryController;
use App\Http\Controllers\Api\InventoryItemController;
use App\Http\Controllers\Api\InventoryReportController;
use App\Http\Controllers\Api\InvoiceController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\NotificationTemplateController;
use App\Http\Controllers\Api\PatientController;
use App\Http\Controllers\Api\PatientPortalController;
use App\Http\Controllers\Api\PatientTagController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\PayrollController;
use App\Http\Controllers\Api\PermissionController;
use App\Http\Controllers\Api\PurchaseController;
use App\Http\Controllers\Api\ReportsController;
use App\Http\Controllers\Api\RoleController;
use App\Http\Controllers\Api\ServiceCatalogController;
use App\Http\Controllers\Api\SupplierController;
use App\Http\Controllers\Api\SupplierPaymentController;
use App\Http\Controllers\Api\TreatmentPlanController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\VisitController;
use App\Http\Controllers\Api\VisitStockUsageController;
use App\Support\Permissions\PermissionKey;
use Illuminate\Support\Facades\Route;

Route::get('/health', [FoundationController::class, 'health'])->name('api.health');

require __DIR__.'/auth.php';
require __DIR__.'/sync.php';
require __DIR__.'/portal.php';

Route::middleware(['auth:sanctum', 'active_user', 'permission:'.PermissionKey::USERS_MANAGE])->group(function (): void {
    Route::apiResource('roles', RoleController::class)->except(['show']);
    Route::get('permissions', [PermissionController::class, 'index'])->name('permissions.index');
    Route::apiResource('users', UserController::class)->except(['show']);
});

Route::middleware(['auth:sanctum', 'active_user'])->group(function (): void {
    Route::get('global-search', GlobalSearchController::class)
        ->name('global-search');

    Route::get('branches', [BranchController::class, 'index'])
        ->name('branches.index');
    Route::post('branches', [BranchController::class, 'store'])
        ->middleware('permission:'.PermissionKey::SETTINGS_BRANCH_MANAGE)
        ->name('branches.store');

    Route::get('backups', [BackupController::class, 'index'])
        ->middleware('permission:'.PermissionKey::BACKUPS_VIEW)
        ->name('backups.index');
    Route::post('backups', [BackupController::class, 'store'])
        ->middleware('permission:'.PermissionKey::BACKUPS_MANAGE)
        ->name('backups.store');
    Route::get('backups/{backupRun}', [BackupController::class, 'show'])
        ->middleware('permission:'.PermissionKey::BACKUPS_VIEW)
        ->name('backups.show');
    Route::post('backups/{backupRun}/validate', [BackupController::class, 'validateBackup'])
        ->middleware('permission:'.PermissionKey::BACKUPS_VIEW)
        ->name('backups.validate');
    Route::post('backups/{backupRun}/restore', [BackupController::class, 'restore'])
        ->middleware('permission:'.PermissionKey::BACKUPS_RESTORE)
        ->name('backups.restore');
    Route::get('backup-schedules', [BackupController::class, 'schedules'])
        ->middleware('permission:'.PermissionKey::BACKUPS_VIEW)
        ->name('backup-schedules.index');
    Route::post('backup-schedules', [BackupController::class, 'storeSchedule'])
        ->middleware('permission:'.PermissionKey::BACKUPS_MANAGE)
        ->name('backup-schedules.store');
    Route::post('backup-schedules/process-due', [BackupController::class, 'processDueSchedules'])
        ->middleware('permission:'.PermissionKey::BACKUPS_MANAGE)
        ->name('backup-schedules.process-due');

    Route::get('settings', [EnterpriseSettingsController::class, 'index'])
        ->middleware('permission:'.PermissionKey::SETTINGS_VIEW.','.PermissionKey::SETTINGS_MANAGE)
        ->name('settings.index');
    Route::put('settings', [EnterpriseSettingsController::class, 'update'])
        ->middleware('permission:'.PermissionKey::SETTINGS_MANAGE)
        ->name('settings.update');
    Route::get('settings/schema', [EnterpriseSettingsController::class, 'schema'])
        ->middleware('permission:'.PermissionKey::SETTINGS_VIEW.','.PermissionKey::SETTINGS_MANAGE)
        ->name('settings.schema');
    Route::get('settings/effective', [EnterpriseSettingsController::class, 'effective'])
        ->middleware('permission:'.PermissionKey::SETTINGS_VIEW.','.PermissionKey::SETTINGS_MANAGE)
        ->name('settings.effective');
    Route::get('settings/diagnostics', [EnterpriseSettingsController::class, 'diagnostics'])
        ->middleware('permission:'.PermissionKey::SETTINGS_MANAGE)
        ->name('settings.diagnostics');

    Route::get('notifications', [NotificationController::class, 'index'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notifications.index');
    Route::post('notifications', [NotificationController::class, 'store'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_MANAGE)
        ->name('notifications.store');
    Route::get('notifications/stats', [NotificationController::class, 'stats'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notifications.stats');
    Route::post('notifications/read-all', [NotificationController::class, 'markAllRead'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notifications.read-all');
    Route::post('notifications/process-due', [NotificationController::class, 'processDue'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_MANAGE)
        ->name('notifications.process-due');
    Route::post('notifications/devices', [NotificationController::class, 'registerDevice'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notifications.devices.store');
    Route::get('notification-preferences', [NotificationController::class, 'preferences'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notification-preferences.index');
    Route::put('notification-preferences', [NotificationController::class, 'updatePreferences'])
        ->middleware('permission:'.PermissionKey::NOTIFICATION_PREFERENCES_MANAGE)
        ->name('notification-preferences.update');
    Route::post('notifications/{notification}/read', [NotificationController::class, 'markRead'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notifications.read');
    Route::post('notifications/{notification}/dismiss', [NotificationController::class, 'dismiss'])
        ->middleware('permission:'.PermissionKey::NOTIFICATIONS_VIEW)
        ->name('notifications.dismiss');
    Route::get('notification-templates', [NotificationTemplateController::class, 'index'])
        ->name('notification-templates.index');
    Route::post('notification-templates', [NotificationTemplateController::class, 'store'])
        ->name('notification-templates.store');
    Route::put('notification-templates/{notificationTemplate}', [NotificationTemplateController::class, 'update'])
        ->name('notification-templates.update');
    Route::delete('notification-templates/{notificationTemplate}', [NotificationTemplateController::class, 'destroy'])
        ->name('notification-templates.destroy');

    Route::get('doctors', [DoctorController::class, 'index'])
        ->middleware('permission:'.PermissionKey::DOCTORS_VIEW)
        ->name('doctors.index');
    Route::post('doctors', [DoctorController::class, 'store'])
        ->middleware('permission:'.PermissionKey::DOCTORS_CREATE)
        ->name('doctors.store');
    Route::get('doctors/{doctor}', [DoctorController::class, 'show'])
        ->middleware('permission:'.PermissionKey::DOCTORS_VIEW)
        ->name('doctors.show');
    Route::put('doctors/{doctor}', [DoctorController::class, 'update'])
        ->middleware('permission:'.PermissionKey::DOCTORS_UPDATE)
        ->name('doctors.update');
    Route::get('employees', [EmployeeController::class, 'index'])
        ->middleware('permission:'.PermissionKey::EMPLOYEES_VIEW)
        ->name('employees.index');
    Route::post('employees', [EmployeeController::class, 'store'])
        ->middleware('permission:'.PermissionKey::EMPLOYEES_CREATE)
        ->name('employees.store');
    Route::get('employees/{employee}', [EmployeeController::class, 'show'])
        ->middleware('permission:'.PermissionKey::EMPLOYEES_VIEW)
        ->name('employees.show');
    Route::put('employees/{employee}', [EmployeeController::class, 'update'])
        ->middleware('permission:'.PermissionKey::EMPLOYEES_UPDATE)
        ->name('employees.update');
    Route::get('attendance', [AttendanceController::class, 'index'])
        ->middleware('permission:'.PermissionKey::EMPLOYEES_VIEW)
        ->name('attendance.index');
    Route::post('attendance', [AttendanceController::class, 'store'])
        ->middleware('permission:'.PermissionKey::EMPLOYEES_UPDATE)
        ->name('attendance.store');
    Route::get('employee-leaves', [EmployeeLeaveController::class, 'index'])
        ->middleware('permission:'.PermissionKey::EMPLOYEE_LEAVES_VIEW)
        ->name('employee-leaves.index');
    Route::post('employee-leaves', [EmployeeLeaveController::class, 'store'])
        ->middleware('permission:'.PermissionKey::EMPLOYEE_LEAVES_MANAGE)
        ->name('employee-leaves.store');
    Route::get('employee-leaves/{employeeLeave}', [EmployeeLeaveController::class, 'show'])
        ->middleware('permission:'.PermissionKey::EMPLOYEE_LEAVES_VIEW)
        ->name('employee-leaves.show');
    Route::put('employee-leaves/{employeeLeave}', [EmployeeLeaveController::class, 'update'])
        ->middleware('permission:'.PermissionKey::EMPLOYEE_LEAVES_MANAGE)
        ->name('employee-leaves.update');
    Route::post('employee-leaves/{employeeLeave}/approve', [EmployeeLeaveController::class, 'approve'])
        ->middleware('permission:'.PermissionKey::EMPLOYEE_LEAVES_MANAGE)
        ->name('employee-leaves.approve');
    Route::post('employee-leaves/{employeeLeave}/reject', [EmployeeLeaveController::class, 'reject'])
        ->middleware('permission:'.PermissionKey::EMPLOYEE_LEAVES_MANAGE)
        ->name('employee-leaves.reject');
    Route::get('payrolls', [PayrollController::class, 'index'])
        ->middleware('permission:'.PermissionKey::PAYROLL_VIEW)
        ->name('payrolls.index');
    Route::post('payrolls', [PayrollController::class, 'store'])
        ->middleware('permission:'.PermissionKey::PAYROLL_MANAGE)
        ->name('payrolls.store');
    Route::get('payrolls/{payroll}', [PayrollController::class, 'show'])
        ->middleware('permission:'.PermissionKey::PAYROLL_VIEW)
        ->name('payrolls.show');
    Route::get('commissions', [CommissionController::class, 'index'])
        ->middleware('permission:'.PermissionKey::COMMISSIONS_VIEW)
        ->name('commissions.index');
    Route::get('doctor-performance', [CommissionController::class, 'performance'])
        ->middleware('permission:'.PermissionKey::COMMISSIONS_VIEW)
        ->name('commissions.performance');

    Route::get('assets-dashboard', [AssetController::class, 'dashboard'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('assets.dashboard');
    Route::get('assets', [AssetController::class, 'index'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('assets.index');
    Route::post('assets', [AssetController::class, 'store'])
        ->middleware('permission:'.PermissionKey::ASSETS_CREATE)
        ->name('assets.store');
    Route::get('assets/{asset}', [AssetController::class, 'show'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('assets.show');
    Route::put('assets/{asset}', [AssetController::class, 'update'])
        ->middleware('permission:'.PermissionKey::ASSETS_UPDATE)
        ->name('assets.update');
    Route::delete('assets/{asset}', [AssetController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::ASSETS_DELETE)
        ->name('assets.destroy');
    Route::get('assets/{asset}/maintenance', [AssetController::class, 'maintenance'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('assets.maintenance.index');
    Route::post('assets/{asset}/maintenance', [AssetController::class, 'scheduleMaintenance'])
        ->middleware('permission:'.PermissionKey::ASSETS_MAINTENANCE_MANAGE)
        ->name('assets.maintenance.store');
    Route::get('asset-reports/assets-list', [AssetReportController::class, 'assetsList'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('asset-reports.assets-list');
    Route::get('asset-reports/maintenance-due', [AssetReportController::class, 'maintenanceDue'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('asset-reports.maintenance-due');
    Route::get('asset-reports/maintenance-costs', [AssetReportController::class, 'maintenanceCosts'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('asset-reports.maintenance-costs');
    Route::get('asset-reports/depreciation', [AssetReportController::class, 'depreciation'])
        ->middleware('permission:'.PermissionKey::ASSETS_VIEW)
        ->name('asset-reports.depreciation');

    Route::get('inventory-dashboard', [InventoryItemController::class, 'dashboard'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory.dashboard');
    Route::get('inventory-categories', [InventoryCategoryController::class, 'index'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-categories.index');
    Route::get('inventory-items', [InventoryItemController::class, 'index'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-items.index');
    Route::post('inventory-items', [InventoryItemController::class, 'store'])
        ->middleware('permission:'.PermissionKey::INVENTORY_CREATE)
        ->name('inventory-items.store');
    Route::get('inventory-items/{inventory_item}', [InventoryItemController::class, 'show'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-items.show');
    Route::put('inventory-items/{inventory_item}', [InventoryItemController::class, 'update'])
        ->middleware('permission:'.PermissionKey::INVENTORY_UPDATE)
        ->name('inventory-items.update');
    Route::delete('inventory-items/{inventory_item}', [InventoryItemController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::INVENTORY_DELETE)
        ->name('inventory-items.destroy');
    Route::get('inventory-items/{inventory_item}/movements', [InventoryItemController::class, 'movements'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-items.movements');
    Route::post('inventory-items/{inventory_item}/adjustments', [InventoryItemController::class, 'adjust'])
        ->middleware('permission:'.PermissionKey::INVENTORY_UPDATE)
        ->name('inventory-items.adjust');
    Route::post('inventory-items/{inventory_item}/transfers', [InventoryItemController::class, 'transfer'])
        ->middleware('permission:'.PermissionKey::INVENTORY_UPDATE)
        ->name('inventory-items.transfer');
    Route::get('suppliers', [SupplierController::class, 'index'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_VIEW)
        ->name('suppliers.index');
    Route::post('suppliers', [SupplierController::class, 'store'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_CREATE)
        ->name('suppliers.store');
    Route::get('suppliers/{supplier}', [SupplierController::class, 'show'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_VIEW)
        ->name('suppliers.show');
    Route::get('suppliers/{supplier}/statement', [SupplierController::class, 'statement'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_LEDGER_VIEW)
        ->name('suppliers.statement');
    Route::get('suppliers/{supplier}/audit', [AuditLogController::class, 'supplier'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_LEDGER_VIEW)
        ->name('suppliers.audit');
    Route::put('suppliers/{supplier}', [SupplierController::class, 'update'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_UPDATE)
        ->name('suppliers.update');
    Route::delete('suppliers/{supplier}', [SupplierController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_DELETE)
        ->name('suppliers.destroy');
    Route::get('supplier-payments', [SupplierPaymentController::class, 'index'])
        ->middleware('permission:'.PermissionKey::SUPPLIER_PAYMENTS_VIEW)
        ->name('supplier-payments.index');
    Route::post('supplier-payments', [SupplierPaymentController::class, 'store'])
        ->middleware('permission:'.PermissionKey::SUPPLIER_PAYMENTS_CREATE)
        ->name('supplier-payments.store');
    Route::get('supplier-payments/{supplierPayment}', [SupplierPaymentController::class, 'show'])
        ->middleware('permission:'.PermissionKey::SUPPLIER_PAYMENTS_VIEW)
        ->name('supplier-payments.show');
    Route::put('supplier-payments/{supplierPayment}', [SupplierPaymentController::class, 'update'])
        ->middleware('permission:'.PermissionKey::SUPPLIER_PAYMENTS_UPDATE)
        ->name('supplier-payments.update');
    Route::delete('supplier-payments/{supplierPayment}', [SupplierPaymentController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::SUPPLIER_PAYMENTS_VOID)
        ->name('supplier-payments.destroy');
    Route::get('purchases', [PurchaseController::class, 'index'])
        ->middleware('permission:'.PermissionKey::PURCHASES_VIEW)
        ->name('purchases.index');
    Route::post('purchases', [PurchaseController::class, 'store'])
        ->middleware('permission:'.PermissionKey::PURCHASES_CREATE)
        ->name('purchases.store');
    Route::get('purchases/{purchase}', [PurchaseController::class, 'show'])
        ->middleware('permission:'.PermissionKey::PURCHASES_VIEW)
        ->name('purchases.show');
    Route::put('purchases/{purchase}', [PurchaseController::class, 'update'])
        ->middleware('permission:'.PermissionKey::PURCHASES_UPDATE)
        ->name('purchases.update');
    Route::delete('purchases/{purchase}', [PurchaseController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::PURCHASES_VOID)
        ->name('purchases.destroy');
    Route::get('inventory-reports/low-stock', [InventoryReportController::class, 'lowStock'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-reports.low-stock');
    Route::get('inventory-reports/expiring-soon', [InventoryReportController::class, 'expiringSoon'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-reports.expiring-soon');
    Route::get('inventory-reports/purchase-summary', [InventoryReportController::class, 'purchaseSummary'])
        ->middleware('permission:'.PermissionKey::PURCHASES_VIEW)
        ->name('inventory-reports.purchase-summary');
    Route::get('inventory-reports/supplier-balances', [InventoryReportController::class, 'supplierBalances'])
        ->middleware('permission:'.PermissionKey::SUPPLIERS_VIEW)
        ->name('inventory-reports.supplier-balances');
    Route::get('inventory-reports/stock-valuation', [InventoryReportController::class, 'stockValuation'])
        ->middleware('permission:'.PermissionKey::INVENTORY_VIEW)
        ->name('inventory-reports.stock-valuation');

    Route::get('invoices', [InvoiceController::class, 'index'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('invoices.index');
    Route::post('invoices', [InvoiceController::class, 'store'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_CREATE)
        ->name('invoices.store');
    Route::get('invoices/{invoice}', [InvoiceController::class, 'show'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('invoices.show');
    Route::get('invoices/{invoice}/pdf', [InvoiceController::class, 'pdf'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_EXPORT)
        ->name('invoices.pdf');
    Route::get('invoices/{invoice}/audit', [AuditLogController::class, 'invoice'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('invoices.audit');
    Route::put('invoices/{invoice}', [InvoiceController::class, 'update'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_UPDATE)
        ->name('invoices.update');
    Route::delete('invoices/{invoice}', [InvoiceController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_VOID)
        ->name('invoices.destroy');
    Route::post('invoices/{invoice}/payments', [InvoiceController::class, 'payments'])
        ->middleware('permission:'.PermissionKey::FINANCE_PAYMENTS_CREATE)
        ->name('invoices.payments.store');
    Route::get('invoices/{invoice}/attachments', [InvoiceController::class, 'attachments'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('invoices.attachments.index');
    Route::post('invoices/{invoice}/attachments', [InvoiceController::class, 'storeAttachment'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_UPDATE.','.PermissionKey::FINANCE_INVOICES_CREATE)
        ->name('invoices.attachments.store');
    Route::get('invoice-attachments/{invoiceAttachment}/download', [InvoiceController::class, 'downloadAttachment'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_EXPORT)
        ->name('invoice-attachments.download');
    Route::delete('invoice-attachments/{invoiceAttachment}', [InvoiceController::class, 'destroyAttachment'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_UPDATE)
        ->name('invoice-attachments.destroy');

    Route::get('payments', [PaymentController::class, 'index'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('payments.index');
    Route::post('payments', [PaymentController::class, 'store'])
        ->middleware('permission:'.PermissionKey::FINANCE_PAYMENTS_CREATE)
        ->name('payments.store');
    Route::post('payments/{payment}/refund', [PaymentController::class, 'refund'])
        ->middleware('permission:'.PermissionKey::FINANCE_PAYMENTS_REFUND)
        ->name('payments.refund');
    Route::put('payments/{payment}', [PaymentController::class, 'update'])
        ->middleware('permission:'.PermissionKey::FINANCE_PAYMENTS_UPDATE)
        ->name('payments.update');
    Route::delete('payments/{payment}', [PaymentController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::FINANCE_PAYMENTS_DELETE)
        ->name('payments.destroy');
    Route::get('expenses', [ExpenseController::class, 'index'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('expenses.index');
    Route::post('expenses', [ExpenseController::class, 'store'])
        ->middleware('permission:'.PermissionKey::FINANCE_EXPENSES_CREATE)
        ->name('expenses.store');
    Route::get('cashboxes', [CashboxController::class, 'index'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('cashboxes.index');
    Route::post('cashboxes', [CashboxController::class, 'store'])
        ->middleware('permission:'.PermissionKey::FINANCE_CREATE)
        ->name('cashboxes.store');
    Route::get('bank-accounts', [BankAccountController::class, 'index'])
        ->middleware('permission:'.PermissionKey::FINANCE_VIEW)
        ->name('bank-accounts.index');
    Route::get('accounting-periods', [AccountingPeriodController::class, 'index'])
        ->middleware('permission:'.PermissionKey::ACCOUNTING_PERIODS_MANAGE)
        ->name('accounting-periods.index');
    Route::post('accounting-periods', [AccountingPeriodController::class, 'store'])
        ->middleware('permission:'.PermissionKey::ACCOUNTING_PERIODS_MANAGE)
        ->name('accounting-periods.store');
    Route::post('accounting-periods/{accountingPeriod}/close', [AccountingPeriodController::class, 'close'])
        ->middleware('permission:'.PermissionKey::ACCOUNTING_PERIODS_MANAGE)
        ->name('accounting-periods.close');
    Route::post('accounting-periods/{accountingPeriod}/reopen', [AccountingPeriodController::class, 'reopen'])
        ->middleware('permission:'.PermissionKey::ACCOUNTING_PERIODS_MANAGE)
        ->name('accounting-periods.reopen');
    Route::get('services', [ServiceCatalogController::class, 'index'])
        ->name('services.index');
    Route::post('services', [ServiceCatalogController::class, 'store'])
        ->name('services.store');
    Route::put('services/{service}', [ServiceCatalogController::class, 'update'])
        ->name('services.update');
    Route::delete('services/{service}', [ServiceCatalogController::class, 'destroy'])
        ->name('services.destroy');
    Route::get('reports/financial-summary', [FinancialReportController::class, 'financialSummary'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.financial-summary');
    Route::get('reports/profit-loss', [FinancialReportController::class, 'profitLoss'])
        ->middleware('permission:'.PermissionKey::FINANCE_PROFIT_VIEW)
        ->name('reports.profit-loss');
    Route::get('reports/profitability', [FinancialReportController::class, 'profitability'])
        ->middleware('permission:'.PermissionKey::FINANCE_PROFIT_VIEW)
        ->name('reports.profitability');
    Route::get('reports/patient-balances', [FinancialReportController::class, 'patientBalances'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.patient-balances');
    Route::get('reports/doctor-commissions', [FinancialReportController::class, 'doctorCommissions'])
        ->middleware('permission:'.PermissionKey::FINANCE_PROFIT_VIEW)
        ->name('reports.doctor-commissions');
    Route::get('reports/supplier-balances', [FinancialReportController::class, 'supplierBalances'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.supplier-balances');
    Route::get('reports/purchase-invoices', [FinancialReportController::class, 'purchaseInvoices'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.purchase-invoices');
    Route::get('reports/supplier-payments', [FinancialReportController::class, 'supplierPayments'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.supplier-payments');
    Route::get('reports/accounts-payable-aging', [FinancialReportController::class, 'accountsPayableAging'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.accounts-payable-aging');
    Route::get('reports/invoice-payment-reconciliation', [FinancialReportController::class, 'invoicePaymentReconciliation'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.invoice-payment-reconciliation');
    Route::get('reports/financial-monitor/latest', [FinancialMonitorController::class, 'latest'])
        ->middleware('permission:'.PermissionKey::FINANCE_REPORTS_VIEW)
        ->name('reports.financial-monitor.latest');
    Route::get('reports/dashboard', [ReportsController::class, 'dashboard'])
        ->middleware('permission:'.PermissionKey::REPORTS_VIEW)
        ->name('reports.dashboard');
    Route::get('reports/enterprise', [ReportsController::class, 'enterprise'])
        ->middleware('permission:'.PermissionKey::REPORTS_VIEW)
        ->name('reports.enterprise');
    Route::get('reports/medical', [ReportsController::class, 'medical'])
        ->middleware('permission:'.PermissionKey::REPORTS_MEDICAL_VIEW)
        ->name('reports.medical');
    Route::get('reports/appointments', [ReportsController::class, 'appointments'])
        ->middleware('permission:'.PermissionKey::REPORTS_VIEW)
        ->name('reports.appointments');
    Route::get('reports/financial', [ReportsController::class, 'financial'])
        ->middleware('permission:'.PermissionKey::REPORTS_FINANCIAL_VIEW)
        ->name('reports.financial');
    Route::get('reports/inventory', [ReportsController::class, 'inventory'])
        ->middleware('permission:'.PermissionKey::REPORTS_INVENTORY_VIEW)
        ->name('reports.inventory');
    Route::get('reports/hr', [ReportsController::class, 'hr'])
        ->middleware('permission:'.PermissionKey::REPORTS_HR_VIEW)
        ->name('reports.hr');
    Route::get('reports/assets', [ReportsController::class, 'assets'])
        ->middleware('permission:'.PermissionKey::REPORTS_ASSETS_VIEW)
        ->name('reports.assets');
    Route::get('reports/doctor-analytics', [ReportsController::class, 'doctorAnalytics'])
        ->middleware('permission:'.PermissionKey::REPORTS_HR_VIEW)
        ->name('reports.doctor-analytics');
    Route::get('reports/branch-analytics', [ReportsController::class, 'branchAnalytics'])
        ->middleware('permission:'.PermissionKey::REPORTS_VIEW)
        ->name('reports.branch-analytics');
    Route::get('reports/revenue-analytics', [ReportsController::class, 'revenueAnalytics'])
        ->middleware('permission:'.PermissionKey::REPORTS_FINANCIAL_VIEW)
        ->name('reports.revenue-analytics');
    Route::get('reports/accounting-analytics', [ReportsController::class, 'accountingAnalytics'])
        ->middleware('permission:'.PermissionKey::REPORTS_FINANCIAL_VIEW)
        ->name('reports.accounting-analytics');
    Route::get('reports/inventory-analytics', [ReportsController::class, 'inventoryAnalytics'])
        ->middleware('permission:'.PermissionKey::REPORTS_INVENTORY_VIEW)
        ->name('reports.inventory-analytics');
    Route::get('reports/appointment-analytics', [ReportsController::class, 'appointmentAnalytics'])
        ->middleware('permission:'.PermissionKey::REPORTS_VIEW)
        ->name('reports.appointment-analytics');
    Route::get('reports/exports', [ReportsController::class, 'exports'])
        ->middleware('permission:'.PermissionKey::REPORTS_EXPORT)
        ->name('reports.exports');
    Route::get('reports/exports/{reportExport}/download', [ReportsController::class, 'download'])
        ->middleware('permission:'.PermissionKey::REPORTS_EXPORT)
        ->name('reports.exports.download');
    Route::post('reports/export', [ReportsController::class, 'export'])
        ->middleware('permission:'.PermissionKey::REPORTS_EXPORT)
        ->name('reports.export');
    Route::get('reports/schedules', [ReportsController::class, 'schedules'])
        ->middleware('permission:'.PermissionKey::REPORTS_EXPORT)
        ->name('reports.schedules');
    Route::post('reports/schedules', [ReportsController::class, 'storeSchedule'])
        ->middleware('permission:'.PermissionKey::REPORTS_EXPORT)
        ->name('reports.schedules.store');
    Route::post('reports/schedules/process-due', [ReportsController::class, 'processDueSchedules'])
        ->middleware('permission:'.PermissionKey::REPORTS_EXPORT)
        ->name('reports.schedules.process-due');

    Route::get('visits', [VisitController::class, 'index'])
        ->middleware('permission:'.PermissionKey::VISITS_VIEW)
        ->name('visits.index');
    Route::post('visits', [VisitController::class, 'store'])
        ->middleware('permission:'.PermissionKey::VISITS_CREATE)
        ->name('visits.store');
    Route::get('visits/{visit}', [VisitController::class, 'show'])
        ->middleware('permission:'.PermissionKey::VISITS_VIEW)
        ->name('visits.show');

    Route::get('treatment-plans', [TreatmentPlanController::class, 'index'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_VIEW)
        ->name('treatment-plans.index');
    Route::post('treatment-plans', [TreatmentPlanController::class, 'store'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_CREATE)
        ->name('treatment-plans.store');
    Route::get('treatment-plans/{treatmentPlan}', [TreatmentPlanController::class, 'show'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_VIEW)
        ->name('treatment-plans.show');
    Route::put('treatment-plans/{treatmentPlan}', [TreatmentPlanController::class, 'update'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_UPDATE)
        ->name('treatment-plans.update');
    Route::delete('treatment-plans/{treatmentPlan}', [TreatmentPlanController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_DELETE)
        ->name('treatment-plans.destroy');
    Route::post('treatment-plans/{treatmentPlan}/submit', [TreatmentPlanController::class, 'submit'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_UPDATE)
        ->name('treatment-plans.submit');
    Route::post('treatment-plans/{treatmentPlan}/approve', [TreatmentPlanController::class, 'approve'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_APPROVE)
        ->name('treatment-plans.approve');
    Route::post('treatment-plans/{treatmentPlan}/reject', [TreatmentPlanController::class, 'reject'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_APPROVE)
        ->name('treatment-plans.reject');
    Route::post('treatment-plans/{treatmentPlan}/patient-accept', [TreatmentPlanController::class, 'patientAccept'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_UPDATE)
        ->name('treatment-plans.patient-accept');
    Route::post('treatment-plans/{treatmentPlan}/items/{item}/complete', [TreatmentPlanController::class, 'completeItem'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_UPDATE)
        ->name('treatment-plans.items.complete');
    Route::post('treatment-plans/{treatmentPlan}/invoice', [TreatmentPlanController::class, 'invoice'])
        ->middleware('permission:'.PermissionKey::FINANCE_INVOICES_CREATE)
        ->name('treatment-plans.invoice');
    Route::get('treatment-plans/{treatmentPlan}/pdf', [TreatmentPlanController::class, 'pdf'])
        ->middleware('permission:'.PermissionKey::TREATMENT_PLANS_VIEW)
        ->name('treatment-plans.pdf');
    Route::put('visits/{visit}', [VisitController::class, 'update'])
        ->middleware('permission:'.PermissionKey::VISITS_UPDATE)
        ->name('visits.update');
    Route::delete('visits/{visit}', [VisitController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::VISITS_DELETE)
        ->name('visits.destroy');
    Route::post('visits/{visit}/complete', [VisitController::class, 'complete'])
        ->middleware('permission:'.PermissionKey::VISITS_COMPLETE)
        ->name('visits.complete');
    Route::get('visits/{visit}/stock-usages', [VisitStockUsageController::class, 'index'])
        ->middleware([
            'permission:'.PermissionKey::VISITS_VIEW,
            'permission:'.PermissionKey::INVENTORY_VIEW,
        ])
        ->name('visits.stock-usages.index');
    Route::post('visits/{visit}/stock-usages', [VisitStockUsageController::class, 'store'])
        ->middleware([
            'permission:'.PermissionKey::VISITS_UPDATE,
            'permission:'.PermissionKey::INVENTORY_UPDATE,
        ])
        ->name('visits.stock-usages.store');

    Route::get('appointments', [AppointmentController::class, 'index'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_VIEW)
        ->name('appointments.index');
    Route::post('appointments', [AppointmentController::class, 'store'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_CREATE)
        ->name('appointments.store');
    Route::get('appointments/{appointment}', [AppointmentController::class, 'show'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_VIEW)
        ->name('appointments.show');
    Route::get('appointments/{appointment}/financial-summary', [AppointmentController::class, 'financialSummary'])
        ->middleware([
            'permission:'.PermissionKey::APPOINTMENTS_VIEW,
            'permission:'.PermissionKey::FINANCE_VIEW,
        ])
        ->name('appointments.financial-summary');
    Route::put('appointments/{appointment}', [AppointmentController::class, 'update'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_UPDATE)
        ->name('appointments.update');
    Route::delete('appointments/{appointment}', [AppointmentController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_DELETE)
        ->name('appointments.destroy');
    Route::post('appointments/{appointment}/confirm', [AppointmentController::class, 'confirm'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_UPDATE)
        ->name('appointments.confirm');
    Route::post('appointments/{appointment}/cancel', [AppointmentController::class, 'cancel'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_CANCEL)
        ->name('appointments.cancel');
    Route::post('appointments/{appointment}/reschedule', [AppointmentController::class, 'reschedule'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_RESCHEDULE)
        ->name('appointments.reschedule');
    Route::get('calendar/availability', [AppointmentController::class, 'availability'])
        ->middleware('permission:'.PermissionKey::APPOINTMENTS_VIEW)
        ->name('calendar.availability');

    Route::get('dental-chart/conditions', [DentalChartController::class, 'conditions'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('dental-chart.conditions');
    Route::get('consent-templates', [ConsentFormController::class, 'templates'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_VIEW)
        ->name('consent-templates.index');
    Route::post('consent-templates', [ConsentFormController::class, 'storeTemplate'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_MANAGE)
        ->name('consent-templates.store');
    Route::put('consent-templates/{consentTemplate}', [ConsentFormController::class, 'updateTemplate'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_MANAGE)
        ->name('consent-templates.update');
    Route::get('patient-consents/{patientConsent}', [ConsentFormController::class, 'show'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_VIEW)
        ->name('patient-consents.show');
    Route::put('patient-consents/{patientConsent}', [ConsentFormController::class, 'update'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_MANAGE)
        ->name('patient-consents.update');
    Route::post('patient-consents/{patientConsent}/record-signature', [ConsentFormController::class, 'recordSignature'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_MANAGE)
        ->name('patient-consents.record-signature');
    Route::post('patient-consents/{patientConsent}/revoke', [ConsentFormController::class, 'revoke'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_MANAGE)
        ->name('patient-consents.revoke');
    Route::get('patient-consents/{patientConsent}/pdf', [ConsentFormController::class, 'pdf'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_VIEW)
        ->name('patient-consents.pdf');
    Route::put('dental-chart/items/{dentalChartItem}', [DentalChartController::class, 'updateItem'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_UPDATE)
        ->name('dental-chart.items.update');
    Route::delete('dental-chart/items/{dentalChartItem}', [DentalChartController::class, 'destroyItem'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_DELETE)
        ->name('dental-chart.items.destroy');
    Route::put('clinical-attachments/{clinicalAttachment}', [DentalChartController::class, 'updateAttachment'])
        ->middleware('permission:'.PermissionKey::CLINICAL_ATTACHMENTS_MANAGE)
        ->name('clinical-attachments.update');
    Route::delete('clinical-attachments/{clinicalAttachment}', [DentalChartController::class, 'destroyAttachment'])
        ->middleware('permission:'.PermissionKey::CLINICAL_ATTACHMENTS_MANAGE)
        ->name('clinical-attachments.destroy');
    Route::get('clinical-attachments/{clinicalAttachment}/download', [DentalChartController::class, 'downloadAttachment'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('clinical-attachments.download');
    Route::get('clinical-lab-cases', [DentalChartController::class, 'allLabCases'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('clinical-lab-cases.index');
    Route::get('clinical-lab-cases/summary', [DentalChartController::class, 'labCaseSummary'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('clinical-lab-cases.summary');
    Route::put('clinical-lab-cases/{clinicalLabCase}', [DentalChartController::class, 'updateLabCase'])
        ->middleware('permission:'.PermissionKey::CLINICAL_LAB_CASES_MANAGE)
        ->name('clinical-lab-cases.update');
    Route::delete('clinical-lab-cases/{clinicalLabCase}', [DentalChartController::class, 'destroyLabCase'])
        ->middleware('permission:'.PermissionKey::CLINICAL_LAB_CASES_MANAGE)
        ->name('clinical-lab-cases.destroy');
    Route::put('clinical-prescriptions/{clinicalPrescription}', [DentalChartController::class, 'updatePrescription'])
        ->middleware('permission:'.PermissionKey::CLINICAL_PRESCRIPTIONS_MANAGE)
        ->name('clinical-prescriptions.update');
    Route::delete('clinical-prescriptions/{clinicalPrescription}', [DentalChartController::class, 'destroyPrescription'])
        ->middleware('permission:'.PermissionKey::CLINICAL_PRESCRIPTIONS_MANAGE)
        ->name('clinical-prescriptions.destroy');
    Route::put('clinical-notes/{clinicalNote}', [DentalChartController::class, 'updateClinicalNote'])
        ->middleware('permission:'.PermissionKey::CLINICAL_NOTES_MANAGE)
        ->name('clinical-notes.update');
    Route::delete('clinical-notes/{clinicalNote}', [DentalChartController::class, 'destroyClinicalNote'])
        ->middleware('permission:'.PermissionKey::CLINICAL_NOTES_MANAGE)
        ->name('clinical-notes.destroy');

    Route::get('patients', [PatientController::class, 'index'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patients.index');
    Route::post('patients', [PatientController::class, 'store'])
        ->middleware('permission:'.PermissionKey::PATIENTS_CREATE)
        ->name('patients.store');
    Route::get('patients/{patient}', [PatientController::class, 'show'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patients.show');
    Route::put('patients/{patient}', [PatientController::class, 'update'])
        ->middleware('permission:'.PermissionKey::PATIENTS_UPDATE)
        ->name('patients.update');
    Route::delete('patients/{patient}', [PatientController::class, 'destroy'])
        ->middleware('permission:'.PermissionKey::PATIENTS_DELETE)
        ->name('patients.destroy');
    Route::get('patients/{patient}/portal-token', [PatientPortalController::class, 'patientToken'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patients.portal-token.show');
    Route::post('patients/{patient}/portal-token/regenerate', [PatientPortalController::class, 'regenerateToken'])
        ->middleware('permission:'.PermissionKey::PATIENTS_UPDATE)
        ->name('patients.portal-token.regenerate');
    Route::put('patients/{patient}/portal-token/settings', [PatientPortalController::class, 'updateSettings'])
        ->middleware('permission:'.PermissionKey::PATIENTS_UPDATE)
        ->name('patients.portal-token.settings');
    Route::post('patients/{patient}/portal-token/revoke', [PatientPortalController::class, 'revokeToken'])
        ->middleware('permission:'.PermissionKey::PATIENTS_UPDATE)
        ->name('patients.portal-token.revoke');
    Route::get('patients/{patient}/summary', [PatientController::class, 'summary'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patients.summary');
    Route::get('patients/{patient}/summary/pdf', [PatientController::class, 'summaryPdf'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patients.summary.pdf');
    Route::get('patients/{patient}/timeline', [PatientController::class, 'timeline'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patients.timeline');
    Route::put('patients/{patient}/medical-history', [PatientController::class, 'updateMedicalHistory'])
        ->middleware('permission:'.PermissionKey::PATIENTS_MEDICAL_HISTORY_UPDATE)
        ->name('patients.medical-history.update');
    Route::get('patients/{patient}/dental-chart', [DentalChartController::class, 'show'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('patients.dental-chart.show');
    Route::get('patients/{patient}/dental-chart/export', [DentalChartController::class, 'export'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_PRINT)
        ->name('patients.dental-chart.export');
    Route::post('patients/{patient}/dental-chart/items', [DentalChartController::class, 'storeItem'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_CREATE)
        ->name('patients.dental-chart.items.store');
    Route::get('patients/{patient}/teeth/{toothNumber}/timeline', [DentalChartController::class, 'toothTimeline'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_HISTORY_VIEW)
        ->name('patients.teeth.timeline');
    Route::get('patients/{patient}/teeth/{toothNumber}/context', [DentalChartController::class, 'toothContext'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('patients.teeth.context');
    Route::post('patients/{patient}/teeth/{toothNumber}/events', [DentalChartController::class, 'storeToothEvent'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_CREATE)
        ->name('patients.teeth.events.store');
    Route::get('patients/{patient}/clinical-attachments', [DentalChartController::class, 'attachments'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('patients.clinical-attachments.index');
    Route::post('patients/{patient}/clinical-attachments', [DentalChartController::class, 'storeAttachment'])
        ->middleware('permission:'.PermissionKey::CLINICAL_ATTACHMENTS_MANAGE)
        ->name('patients.clinical-attachments.store');
    Route::get('patients/{patient}/clinical-lab-cases', [DentalChartController::class, 'labCases'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('patients.clinical-lab-cases.index');
    Route::post('patients/{patient}/clinical-lab-cases', [DentalChartController::class, 'storeLabCase'])
        ->middleware('permission:'.PermissionKey::CLINICAL_LAB_CASES_MANAGE)
        ->name('patients.clinical-lab-cases.store');
    Route::get('patients/{patient}/clinical-prescriptions', [DentalChartController::class, 'prescriptions'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('patients.clinical-prescriptions.index');
    Route::post('patients/{patient}/clinical-prescriptions', [DentalChartController::class, 'storePrescription'])
        ->middleware('permission:'.PermissionKey::CLINICAL_PRESCRIPTIONS_MANAGE)
        ->name('patients.clinical-prescriptions.store');
    Route::get('patients/{patient}/clinical-notes', [DentalChartController::class, 'clinicalNotes'])
        ->middleware('permission:'.PermissionKey::DENTAL_CHART_VIEW)
        ->name('patients.clinical-notes.index');
    Route::post('patients/{patient}/clinical-notes', [DentalChartController::class, 'storeClinicalNote'])
        ->middleware('permission:'.PermissionKey::CLINICAL_NOTES_MANAGE)
        ->name('patients.clinical-notes.store');
    Route::get('patients/{patient}/consents', [ConsentFormController::class, 'patientConsents'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_VIEW)
        ->name('patients.consents.index');
    Route::post('patients/{patient}/consents', [ConsentFormController::class, 'storePatientConsent'])
        ->middleware('permission:'.PermissionKey::CLINICAL_CONSENT_FORMS_MANAGE)
        ->name('patients.consents.store');
    Route::get('patient-tags', [PatientTagController::class, 'index'])
        ->middleware('permission:'.PermissionKey::PATIENTS_VIEW)
        ->name('patient-tags.index');
    Route::post('patient-tags', [PatientTagController::class, 'store'])
        ->middleware('permission:'.PermissionKey::PATIENTS_UPDATE)
        ->name('patient-tags.store');
});
