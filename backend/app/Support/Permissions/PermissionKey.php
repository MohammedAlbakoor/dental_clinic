<?php

namespace App\Support\Permissions;

final class PermissionKey
{
    public const PATIENTS_VIEW = 'patients.view';

    public const PATIENTS_CREATE = 'patients.create';

    public const PATIENTS_UPDATE = 'patients.update';

    public const PATIENTS_DELETE = 'patients.delete';

    public const PATIENTS_MEDICAL_HISTORY_VIEW = 'patients.medical_history.view';

    public const PATIENTS_MEDICAL_HISTORY_UPDATE = 'patients.medical_history.update';

    public const PATIENTS_FINANCIAL_VIEW = 'patients.financial.view';

    public const PATIENTS_STATUS_OVERRIDE = 'patients.status_override';

    public const DENTAL_CHART_VIEW = 'dental_chart.view';

    public const DENTAL_CHART_CREATE = 'dental_chart.create';

    public const DENTAL_CHART_UPDATE = 'dental_chart.update';

    public const DENTAL_CHART_DELETE = 'dental_chart.delete';

    public const DENTAL_CHART_HISTORY_VIEW = 'dental_chart.history.view';

    public const DENTAL_CHART_PRINT = 'dental_chart.print';

    public const CLINICAL_ATTACHMENTS_MANAGE = 'clinical.attachments.manage';

    public const CLINICAL_LAB_CASES_MANAGE = 'clinical.lab_cases.manage';

    public const CLINICAL_PRESCRIPTIONS_MANAGE = 'clinical.prescriptions.manage';

    public const CLINICAL_NOTES_MANAGE = 'clinical.notes.manage';

    public const CLINICAL_CONSENT_FORMS_VIEW = 'clinical.consent_forms.view';

    public const CLINICAL_CONSENT_FORMS_MANAGE = 'clinical.consent_forms.manage';

    public const APPOINTMENTS_VIEW = 'appointments.view';

    public const APPOINTMENTS_CREATE = 'appointments.create';

    public const APPOINTMENTS_UPDATE = 'appointments.update';

    public const APPOINTMENTS_DELETE = 'appointments.delete';

    public const APPOINTMENTS_RESCHEDULE = 'appointments.reschedule';

    public const APPOINTMENTS_CANCEL = 'appointments.cancel';

    public const VISITS_VIEW = 'visits.view';

    public const VISITS_CREATE = 'visits.create';

    public const VISITS_UPDATE = 'visits.update';

    public const VISITS_DELETE = 'visits.delete';

    public const VISITS_COMPLETE = 'visits.complete';

    public const VISITS_EMERGENCY_OVERRIDE = 'visits.emergency_override';

    public const TREATMENT_PLANS_VIEW = 'treatment_plans.view';

    public const TREATMENT_PLANS_CREATE = 'treatment_plans.create';

    public const TREATMENT_PLANS_UPDATE = 'treatment_plans.update';

    public const TREATMENT_PLANS_DELETE = 'treatment_plans.delete';

    public const TREATMENT_PLANS_APPROVE = 'treatment_plans.approve';

    public const FINANCE_VIEW = 'finance.view';

    public const FINANCE_CREATE = 'finance.create';

    public const FINANCE_UPDATE = 'finance.update';

    public const FINANCE_DELETE = 'finance.delete';

    public const FINANCE_INVOICES_CREATE = 'finance.invoices.create';

    public const FINANCE_INVOICES_UPDATE = 'finance.invoices.update';

    public const FINANCE_INVOICES_DELETE = 'finance.invoices.delete';

    public const FINANCE_INVOICES_VOID = 'finance.invoices.void';

    public const FINANCE_INVOICES_EXPORT = 'finance.invoices.export';

    public const FINANCE_PAYMENTS_CREATE = 'finance.payments.create';

    public const FINANCE_PAYMENTS_UPDATE = 'finance.payments.update';

    public const FINANCE_PAYMENTS_DELETE = 'finance.payments.delete';

    public const FINANCE_PAYMENTS_REFUND = 'finance.payments.refund';

    public const FINANCE_EXPENSES_CREATE = 'finance.expenses.create';

    public const FINANCE_REPORTS_VIEW = 'finance.reports.view';

    public const FINANCE_REPORTS_EXPORT = 'finance.reports.export';

    public const FINANCE_PROFIT_VIEW = 'finance.profit.view';

    public const FINANCE_DISCOUNTS_APPLY = 'finance.discounts.apply';

    public const FINANCE_PRICES_OVERRIDE = 'finance.prices.override';

    public const ACCOUNTING_PERIODS_MANAGE = 'accounting_periods.manage';

    public const INVENTORY_VIEW = 'inventory.view';

    public const INVENTORY_CREATE = 'inventory.create';

    public const INVENTORY_UPDATE = 'inventory.update';

    public const INVENTORY_DELETE = 'inventory.delete';

    public const PURCHASES_VIEW = 'purchases.view';

    public const PURCHASES_CREATE = 'purchases.create';

    public const PURCHASES_UPDATE = 'purchases.update';

    public const PURCHASES_DELETE = 'purchases.delete';

    public const PURCHASES_VOID = 'purchases.void';

    public const SUPPLIERS_VIEW = 'suppliers.view';

    public const SUPPLIERS_CREATE = 'suppliers.create';

    public const SUPPLIERS_UPDATE = 'suppliers.update';

    public const SUPPLIERS_DELETE = 'suppliers.delete';

    public const SUPPLIERS_LEDGER_VIEW = 'suppliers.ledger.view';

    public const SUPPLIER_PAYMENTS_VIEW = 'supplier_payments.view';

    public const SUPPLIER_PAYMENTS_CREATE = 'supplier_payments.create';

    public const SUPPLIER_PAYMENTS_UPDATE = 'supplier_payments.update';

    public const SUPPLIER_PAYMENTS_DELETE = 'supplier_payments.delete';

    public const SUPPLIER_PAYMENTS_VOID = 'supplier_payments.void';

    public const ASSETS_VIEW = 'assets.view';

    public const ASSETS_CREATE = 'assets.create';

    public const ASSETS_UPDATE = 'assets.update';

    public const ASSETS_DELETE = 'assets.delete';

    public const ASSETS_MAINTENANCE_MANAGE = 'assets.maintenance.manage';

    public const DOCTORS_VIEW = 'doctors.view';

    public const DOCTORS_CREATE = 'doctors.create';

    public const DOCTORS_UPDATE = 'doctors.update';

    public const EMPLOYEES_VIEW = 'employees.view';

    public const EMPLOYEES_CREATE = 'employees.create';

    public const EMPLOYEES_UPDATE = 'employees.update';

    public const EMPLOYEE_LEAVES_VIEW = 'employee_leaves.view';

    public const EMPLOYEE_LEAVES_MANAGE = 'employee_leaves.manage';

    public const PAYROLL_VIEW = 'payroll.view';

    public const PAYROLL_MANAGE = 'payroll.manage';

    public const COMMISSIONS_VIEW = 'commissions.view';

    public const COMMISSIONS_MANAGE = 'commissions.manage';

    public const REPORTS_VIEW = 'reports.view';

    public const REPORTS_MEDICAL_VIEW = 'reports.medical.view';

    public const REPORTS_FINANCIAL_VIEW = 'reports.financial.view';

    public const REPORTS_PROFIT_VIEW = 'reports.profit.view';

    public const REPORTS_INVENTORY_VIEW = 'reports.inventory.view';

    public const REPORTS_HR_VIEW = 'reports.hr.view';

    public const REPORTS_ASSETS_VIEW = 'reports.assets.view';

    public const REPORTS_EXPORT = 'reports.export';

    public const SETTINGS_VIEW = 'settings.view';

    public const SETTINGS_MANAGE = 'settings.manage';

    public const SETTINGS_CLINIC_MANAGE = 'settings.clinic.manage';

    public const SETTINGS_BRANCH_MANAGE = 'settings.branch.manage';

    public const SETTINGS_THEME_MANAGE = 'settings.theme.manage';

    public const SETTINGS_PRINTER_MANAGE = 'settings.printer.manage';

    public const SETTINGS_NOTIFICATIONS_MANAGE = 'settings.notifications.manage';

    public const SETTINGS_BACKUP_MANAGE = 'settings.backup.manage';

    public const SETTINGS_LOCALIZATION_MANAGE = 'settings.localization.manage';

    public const SETTINGS_SECURITY_MANAGE = 'settings.security.manage';

    public const SETTINGS_USER_PREFERENCES_MANAGE = 'settings.user_preferences.manage';

    public const BACKUPS_VIEW = 'backups.view';

    public const BACKUPS_MANAGE = 'backups.manage';

    public const BACKUPS_RESTORE = 'backups.restore';

    public const USERS_MANAGE = 'users.manage';

    public const SYNC_MANAGE = 'sync.manage';

    public const NOTIFICATIONS_VIEW = 'notifications.view';

    public const NOTIFICATIONS_MANAGE = 'notifications.manage';

    public const NOTIFICATION_PREFERENCES_MANAGE = 'notifications.preferences.manage';

    public static function foundation(): array
    {
        return self::all();
    }

    public static function all(): array
    {
        return [
            self::PATIENTS_VIEW,
            self::PATIENTS_CREATE,
            self::PATIENTS_UPDATE,
            self::PATIENTS_DELETE,
            self::PATIENTS_MEDICAL_HISTORY_VIEW,
            self::PATIENTS_MEDICAL_HISTORY_UPDATE,
            self::PATIENTS_FINANCIAL_VIEW,
            self::PATIENTS_STATUS_OVERRIDE,
            self::DENTAL_CHART_VIEW,
            self::DENTAL_CHART_CREATE,
            self::DENTAL_CHART_UPDATE,
            self::DENTAL_CHART_DELETE,
            self::DENTAL_CHART_HISTORY_VIEW,
            self::DENTAL_CHART_PRINT,
            self::CLINICAL_ATTACHMENTS_MANAGE,
            self::CLINICAL_LAB_CASES_MANAGE,
            self::CLINICAL_PRESCRIPTIONS_MANAGE,
            self::CLINICAL_NOTES_MANAGE,
            self::CLINICAL_CONSENT_FORMS_VIEW,
            self::CLINICAL_CONSENT_FORMS_MANAGE,
            self::APPOINTMENTS_VIEW,
            self::APPOINTMENTS_CREATE,
            self::APPOINTMENTS_UPDATE,
            self::APPOINTMENTS_DELETE,
            self::APPOINTMENTS_RESCHEDULE,
            self::APPOINTMENTS_CANCEL,
            self::VISITS_VIEW,
            self::VISITS_CREATE,
            self::VISITS_UPDATE,
            self::VISITS_DELETE,
            self::VISITS_COMPLETE,
            self::VISITS_EMERGENCY_OVERRIDE,
            self::TREATMENT_PLANS_VIEW,
            self::TREATMENT_PLANS_CREATE,
            self::TREATMENT_PLANS_UPDATE,
            self::TREATMENT_PLANS_DELETE,
            self::TREATMENT_PLANS_APPROVE,
            self::FINANCE_VIEW,
            self::FINANCE_CREATE,
            self::FINANCE_UPDATE,
            self::FINANCE_DELETE,
            self::FINANCE_INVOICES_CREATE,
            self::FINANCE_INVOICES_UPDATE,
            self::FINANCE_INVOICES_DELETE,
            self::FINANCE_INVOICES_VOID,
            self::FINANCE_INVOICES_EXPORT,
            self::FINANCE_PAYMENTS_CREATE,
            self::FINANCE_PAYMENTS_UPDATE,
            self::FINANCE_PAYMENTS_DELETE,
            self::FINANCE_PAYMENTS_REFUND,
            self::FINANCE_EXPENSES_CREATE,
            self::FINANCE_REPORTS_VIEW,
            self::FINANCE_REPORTS_EXPORT,
            self::FINANCE_PROFIT_VIEW,
            self::FINANCE_DISCOUNTS_APPLY,
            self::FINANCE_PRICES_OVERRIDE,
            self::ACCOUNTING_PERIODS_MANAGE,
            self::INVENTORY_VIEW,
            self::INVENTORY_CREATE,
            self::INVENTORY_UPDATE,
            self::INVENTORY_DELETE,
            self::PURCHASES_VIEW,
            self::PURCHASES_CREATE,
            self::PURCHASES_UPDATE,
            self::PURCHASES_DELETE,
            self::PURCHASES_VOID,
            self::SUPPLIERS_VIEW,
            self::SUPPLIERS_CREATE,
            self::SUPPLIERS_UPDATE,
            self::SUPPLIERS_DELETE,
            self::SUPPLIERS_LEDGER_VIEW,
            self::SUPPLIER_PAYMENTS_VIEW,
            self::SUPPLIER_PAYMENTS_CREATE,
            self::SUPPLIER_PAYMENTS_UPDATE,
            self::SUPPLIER_PAYMENTS_DELETE,
            self::SUPPLIER_PAYMENTS_VOID,
            self::ASSETS_VIEW,
            self::ASSETS_CREATE,
            self::ASSETS_UPDATE,
            self::ASSETS_DELETE,
            self::ASSETS_MAINTENANCE_MANAGE,
            self::DOCTORS_VIEW,
            self::DOCTORS_CREATE,
            self::DOCTORS_UPDATE,
            self::EMPLOYEES_VIEW,
            self::EMPLOYEES_CREATE,
            self::EMPLOYEES_UPDATE,
            self::EMPLOYEE_LEAVES_VIEW,
            self::EMPLOYEE_LEAVES_MANAGE,
            self::PAYROLL_VIEW,
            self::PAYROLL_MANAGE,
            self::COMMISSIONS_VIEW,
            self::COMMISSIONS_MANAGE,
            self::REPORTS_VIEW,
            self::REPORTS_MEDICAL_VIEW,
            self::REPORTS_FINANCIAL_VIEW,
            self::REPORTS_PROFIT_VIEW,
            self::REPORTS_INVENTORY_VIEW,
            self::REPORTS_HR_VIEW,
            self::REPORTS_ASSETS_VIEW,
            self::REPORTS_EXPORT,
            self::SETTINGS_VIEW,
            self::SETTINGS_MANAGE,
            self::SETTINGS_CLINIC_MANAGE,
            self::SETTINGS_BRANCH_MANAGE,
            self::SETTINGS_THEME_MANAGE,
            self::SETTINGS_PRINTER_MANAGE,
            self::SETTINGS_NOTIFICATIONS_MANAGE,
            self::SETTINGS_BACKUP_MANAGE,
            self::SETTINGS_LOCALIZATION_MANAGE,
            self::SETTINGS_SECURITY_MANAGE,
            self::SETTINGS_USER_PREFERENCES_MANAGE,
            self::BACKUPS_VIEW,
            self::BACKUPS_MANAGE,
            self::BACKUPS_RESTORE,
            self::USERS_MANAGE,
            self::SYNC_MANAGE,
            self::NOTIFICATIONS_VIEW,
            self::NOTIFICATIONS_MANAGE,
            self::NOTIFICATION_PREFERENCES_MANAGE,
        ];
    }
}
