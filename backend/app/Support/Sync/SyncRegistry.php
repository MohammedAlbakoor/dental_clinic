<?php

namespace App\Support\Sync;

use App\Http\Resources\AppointmentResource;
use App\Http\Resources\AssetMaintenanceResource;
use App\Http\Resources\AssetResource;
use App\Http\Resources\BackupRunResource;
use App\Http\Resources\BackupScheduleResource;
use App\Http\Resources\ClinicalAttachmentResource;
use App\Http\Resources\ClinicalLabCaseResource;
use App\Http\Resources\ClinicalNoteResource;
use App\Http\Resources\ClinicalPrescriptionItemResource;
use App\Http\Resources\ClinicalPrescriptionResource;
use App\Http\Resources\ConsentTemplateResource;
use App\Http\Resources\DentalChartItemResource;
use App\Http\Resources\DentalChartItemSurfaceResource;
use App\Http\Resources\DoctorResource;
use App\Http\Resources\EmployeeAttendanceResource;
use App\Http\Resources\EmployeeLeaveResource;
use App\Http\Resources\EmployeeResource;
use App\Http\Resources\EnterpriseSettingResource;
use App\Http\Resources\InventoryItemResource;
use App\Http\Resources\InventoryMovementResource;
use App\Http\Resources\InvoiceItemResource;
use App\Http\Resources\InvoiceResource;
use App\Http\Resources\NotificationResource;
use App\Http\Resources\PatientConsentResource;
use App\Http\Resources\PatientResource;
use App\Http\Resources\PatientTagResource;
use App\Http\Resources\PaymentResource;
use App\Http\Resources\PayrollResource;
use App\Http\Resources\PurchaseResource;
use App\Http\Resources\ReportExportResource;
use App\Http\Resources\ScheduledReportResource;
use App\Http\Resources\SupplierPaymentResource;
use App\Http\Resources\SupplierResource;
use App\Http\Resources\ToothEventResource;
use App\Http\Resources\TreatmentPlanItemResource;
use App\Http\Resources\TreatmentPlanResource;
use App\Http\Resources\TreatmentPlanStageResource;
use App\Http\Resources\VisitResource;
use App\Models\Appointment;
use App\Models\Asset;
use App\Models\AssetMaintenance;
use App\Models\BackupRun;
use App\Models\BackupSchedule;
use App\Models\BankAccount;
use App\Models\Cashbox;
use App\Models\ClinicalAttachment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicalNote;
use App\Models\ClinicalPrescription;
use App\Models\ClinicalPrescriptionItem;
use App\Models\ClinicNotification;
use App\Models\ConsentTemplate;
use App\Models\DentalChartItem;
use App\Models\DentalChartItemSurface;
use App\Models\Doctor;
use App\Models\DoctorCommission;
use App\Models\Employee;
use App\Models\EmployeeAttendance;
use App\Models\EmployeeLeave;
use App\Models\EnterpriseSetting;
use App\Models\InventoryItem;
use App\Models\InventoryMovement;
use App\Models\Invoice;
use App\Models\InvoiceItem;
use App\Models\Patient;
use App\Models\PatientConsent;
use App\Models\PatientTag;
use App\Models\Payment;
use App\Models\Payroll;
use App\Models\Purchase;
use App\Models\ReportExport;
use App\Models\ScheduledReport;
use App\Models\ServiceCatalogItem;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\ToothEvent;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\TreatmentPlanStage;
use App\Models\User;
use App\Models\Visit;

final class SyncRegistry
{
    /** @var array<string, SyncEntityRegistration> */
    private array $registrations;

    public function __construct()
    {
        $this->registrations = [
            'enterprise_settings' => new SyncEntityRegistration(
                entityTable: 'enterprise_settings',
                modelClass: EnterpriseSetting::class,
                resourceClass: EnterpriseSettingResource::class,
                fillable: [
                    'category', 'key', 'scope_type', 'scope_key', 'clinic_id',
                    'branch_id', 'user_id', 'value', 'value_type', 'label',
                    'description', 'is_sensitive', 'is_overridable',
                    'sync_status', 'last_synced_at', 'device_id',
                ],
                uuidRelations: [
                    'user_uuid' => ['model' => User::class, 'column' => 'user_id'],
                ],
                eagerLoad: ['user'],
            ),
            'patients' => new SyncEntityRegistration(
                entityTable: 'patients',
                modelClass: Patient::class,
                resourceClass: PatientResource::class,
                fillable: [
                    'clinic_id', 'branch_id', 'file_number', 'full_name', 'phone',
                    'whatsapp', 'email', 'gender', 'birth_date', 'age_cached',
                    'address', 'city', 'occupation', 'marital_status',
                    'referral_source', 'avatar_file_id', 'status', 'notes',
                ],
                eagerLoad: ['tags', 'medicalHistory'],
            ),
            'patient_tags' => new SyncEntityRegistration(
                entityTable: 'patient_tags',
                modelClass: PatientTag::class,
                resourceClass: PatientTagResource::class,
                fillable: ['name', 'color'],
                versioned: false,
            ),
            'appointments' => new SyncEntityRegistration(
                entityTable: 'appointments',
                modelClass: Appointment::class,
                resourceClass: AppointmentResource::class,
                fillable: [
                    'clinic_id', 'branch_id', 'patient_id', 'doctor_id', 'chair_id',
                    'visit_id', 'title', 'appointment_type', 'start_at', 'end_at',
                    'status', 'confirmation_status', 'color', 'notes',
                    'internal_notes', 'reminder_at', 'is_waiting_list',
                    'is_emergency', 'repeat_rule',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'doctor_uuid' => ['model' => Doctor::class, 'column' => 'doctor_id'],
                ],
                eagerLoad: ['patient', 'doctor', 'branch'],
                // Flutter queues offline appointment creates/updates/deletes, so backend push is enabled and handled by AppointmentService validations.
                pushEnabled: true,
            ),
            'visits' => new SyncEntityRegistration(
                entityTable: 'visits',
                modelClass: Visit::class,
                resourceClass: VisitResource::class,
                fillable: [
                    'patient_id', 'doctor_id', 'appointment_id', 'branch_id',
                    'visit_date', 'chief_complaint', 'diagnosis', 'treatment_done',
                    'clinical_notes', 'next_visit_recommendation', 'status',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'appointment_uuid' => ['model' => Appointment::class, 'column' => 'appointment_id'],
                ],
                eagerLoad: ['patient', 'doctor', 'branch', 'appointment', 'teeth.service'],
            ),
            'dental_chart_items' => new SyncEntityRegistration(
                entityTable: 'dental_chart_items',
                modelClass: DentalChartItem::class,
                resourceClass: DentalChartItemResource::class,
                fillable: [
                    'patient_id', 'tooth_number', 'dentition_type', 'surface',
                    'condition_code', 'status', 'severity', 'color', 'notes',
                    'visit_id', 'treatment_plan_item_id', 'doctor_id',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                ],
                eagerLoad: ['patient', 'doctor', 'surfaces'],
            ),
            'dental_chart_item_surfaces' => new SyncEntityRegistration(
                entityTable: 'dental_chart_item_surfaces',
                modelClass: DentalChartItemSurface::class,
                resourceClass: DentalChartItemSurfaceResource::class,
                fillable: [
                    'dental_chart_item_id', 'surface', 'condition_code',
                    'status', 'severity', 'notes',
                ],
                uuidRelations: [
                    'dental_chart_item_uuid' => ['model' => DentalChartItem::class, 'column' => 'dental_chart_item_id'],
                ],
                eagerLoad: ['item'],
            ),
            'tooth_events' => new SyncEntityRegistration(
                entityTable: 'tooth_events',
                modelClass: ToothEvent::class,
                resourceClass: ToothEventResource::class,
                fillable: [
                    'patient_id', 'tooth_number', 'event_type', 'old_value',
                    'new_value', 'visit_id', 'doctor_id', 'amount', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                ],
                eagerLoad: ['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'],
                versioned: false,
            ),
            'clinical_attachments' => new SyncEntityRegistration(
                entityTable: 'clinical_attachments',
                modelClass: ClinicalAttachment::class,
                resourceClass: ClinicalAttachmentResource::class,
                fillable: [
                    'patient_id', 'tooth_number', 'dentition_type', 'surface',
                    'dental_chart_item_id', 'visit_id', 'treatment_plan_id',
                    'treatment_plan_item_id', 'type', 'category', 'title', 'notes',
                    'original_filename', 'stored_filename', 'mime_type', 'file_size',
                    'storage_disk', 'storage_path', 'taken_at',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'dental_chart_item_uuid' => ['model' => DentalChartItem::class, 'column' => 'dental_chart_item_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                    'treatment_plan_uuid' => ['model' => TreatmentPlan::class, 'column' => 'treatment_plan_id'],
                    'treatment_plan_item_uuid' => ['model' => TreatmentPlanItem::class, 'column' => 'treatment_plan_item_id'],
                ],
                eagerLoad: ['patient'],
            ),
            'clinical_lab_cases' => new SyncEntityRegistration(
                entityTable: 'clinical_lab_cases',
                modelClass: ClinicalLabCase::class,
                resourceClass: ClinicalLabCaseResource::class,
                fillable: [
                    'patient_id', 'doctor_id', 'tooth_number', 'tooth_numbers', 'dentition_type', 'surface',
                    'dental_chart_item_id', 'visit_id', 'treatment_plan_id',
                    'treatment_plan_item_id', 'service_id', 'lab_supplier_id', 'lab_purchase_id',
                    'lab_name', 'work_type', 'shade', 'measurements', 'expected_lab_cost',
                    'actual_lab_cost', 'lab_supplier_invoice_number', 'sent_at', 'due_at', 'delivered_at', 'received_at',
                    'fitted_at', 'status', 'cost', 'doctor_notes', 'lab_notes', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'dental_chart_item_uuid' => ['model' => DentalChartItem::class, 'column' => 'dental_chart_item_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                    'treatment_plan_uuid' => ['model' => TreatmentPlan::class, 'column' => 'treatment_plan_id'],
                    'treatment_plan_item_uuid' => ['model' => TreatmentPlanItem::class, 'column' => 'treatment_plan_item_id'],
                    'service_uuid' => ['model' => ServiceCatalogItem::class, 'column' => 'service_id'],
                    'lab_supplier_uuid' => ['model' => Supplier::class, 'column' => 'lab_supplier_id'],
                    'lab_purchase_uuid' => ['model' => Purchase::class, 'column' => 'lab_purchase_id'],
                ],
                eagerLoad: ['patient', 'doctor', 'service', 'labSupplier', 'labPurchase', 'visit'],
            ),
            'clinical_prescriptions' => new SyncEntityRegistration(
                entityTable: 'clinical_prescriptions',
                modelClass: ClinicalPrescription::class,
                resourceClass: ClinicalPrescriptionResource::class,
                fillable: [
                    'patient_id', 'tooth_number', 'dentition_type', 'surface',
                    'dental_chart_item_id', 'visit_id', 'treatment_plan_id',
                    'treatment_plan_item_id', 'doctor_id', 'prescription_number',
                    'diagnosis', 'instructions', 'status', 'issued_at',
                    'expires_at', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'dental_chart_item_uuid' => ['model' => DentalChartItem::class, 'column' => 'dental_chart_item_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                    'treatment_plan_uuid' => ['model' => TreatmentPlan::class, 'column' => 'treatment_plan_id'],
                    'treatment_plan_item_uuid' => ['model' => TreatmentPlanItem::class, 'column' => 'treatment_plan_item_id'],
                ],
                eagerLoad: ['patient', 'doctor', 'items', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'],
            ),
            'clinical_prescription_items' => new SyncEntityRegistration(
                entityTable: 'clinical_prescription_items',
                modelClass: ClinicalPrescriptionItem::class,
                resourceClass: ClinicalPrescriptionItemResource::class,
                fillable: [
                    'clinical_prescription_id', 'medication_name', 'dosage',
                    'frequency', 'duration', 'quantity', 'instructions',
                ],
                uuidRelations: [
                    'clinical_prescription_uuid' => ['model' => ClinicalPrescription::class, 'column' => 'clinical_prescription_id'],
                ],
                eagerLoad: ['prescription'],
            ),
            'clinical_notes' => new SyncEntityRegistration(
                entityTable: 'clinical_notes',
                modelClass: ClinicalNote::class,
                resourceClass: ClinicalNoteResource::class,
                fillable: [
                    'patient_id', 'tooth_number', 'dentition_type', 'surface',
                    'dental_chart_item_id', 'visit_id', 'treatment_plan_id',
                    'treatment_plan_item_id', 'note_type', 'title', 'body', 'visibility',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'dental_chart_item_uuid' => ['model' => DentalChartItem::class, 'column' => 'dental_chart_item_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                    'treatment_plan_uuid' => ['model' => TreatmentPlan::class, 'column' => 'treatment_plan_id'],
                    'treatment_plan_item_uuid' => ['model' => TreatmentPlanItem::class, 'column' => 'treatment_plan_item_id'],
                ],
                eagerLoad: ['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'],
            ),
            'consent_templates' => new SyncEntityRegistration(
                entityTable: 'consent_templates',
                modelClass: ConsentTemplate::class,
                resourceClass: ConsentTemplateResource::class,
                fillable: [
                    'code', 'title', 'description', 'body', 'version', 'is_active',
                ],
                eagerLoad: [],
            ),
            'patient_consents' => new SyncEntityRegistration(
                entityTable: 'patient_consents',
                modelClass: PatientConsent::class,
                resourceClass: PatientConsentResource::class,
                fillable: [
                    'patient_id', 'consent_template_id', 'template_code',
                    'template_version', 'title', 'body', 'status', 'signed_at',
                    'revoked_at', 'signature_method', 'signer_name',
                    'signature_payload', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'consent_template_uuid' => ['model' => ConsentTemplate::class, 'column' => 'consent_template_id'],
                ],
                eagerLoad: ['patient', 'template'],
            ),
            'treatment_plans' => new SyncEntityRegistration(
                entityTable: 'treatment_plans',
                modelClass: TreatmentPlan::class,
                resourceClass: TreatmentPlanResource::class,
                fillable: [
                    'patient_id', 'doctor_id', 'branch_id', 'plan_number', 'title',
                    'diagnosis', 'summary', 'priority', 'status', 'approval_status',
                    'estimated_total', 'progress_percent', 'approval_note', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                ],
                eagerLoad: ['patient', 'stages', 'items'],
            ),
            'treatment_plan_stages' => new SyncEntityRegistration(
                entityTable: 'treatment_plan_stages',
                modelClass: TreatmentPlanStage::class,
                resourceClass: TreatmentPlanStageResource::class,
                fillable: [
                    'treatment_plan_id', 'name', 'sequence', 'status',
                    'planned_start_at', 'planned_end_at', 'completed_at', 'notes',
                ],
                uuidRelations: [
                    'treatment_plan_uuid' => ['model' => TreatmentPlan::class, 'column' => 'treatment_plan_id'],
                ],
                eagerLoad: ['plan'],
            ),
            'treatment_plan_items' => new SyncEntityRegistration(
                entityTable: 'treatment_plan_items',
                modelClass: TreatmentPlanItem::class,
                resourceClass: TreatmentPlanItemResource::class,
                fillable: [
                    'treatment_plan_id', 'stage_id', 'patient_id', 'dental_chart_item_id',
                    'visit_id', 'service_id', 'tooth_number', 'surface', 'treatment_code',
                    'description', 'priority', 'status', 'quantity', 'unit_price',
                    'discount_value', 'tax_value', 'estimated_total', 'completed_at', 'notes',
                ],
                uuidRelations: [
                    'treatment_plan_uuid' => ['model' => TreatmentPlan::class, 'column' => 'treatment_plan_id'],
                    'stage_uuid' => ['model' => TreatmentPlanStage::class, 'column' => 'stage_id'],
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'dental_chart_item_uuid' => ['model' => DentalChartItem::class, 'column' => 'dental_chart_item_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                ],
                eagerLoad: ['plan', 'stage', 'patient', 'visit', 'service', 'dentalChartItem'],
            ),
            'invoices' => new SyncEntityRegistration(
                entityTable: 'invoices',
                modelClass: Invoice::class,
                resourceClass: InvoiceResource::class,
                fillable: [
                    'patient_id', 'visit_id', 'doctor_id', 'branch_id',
                    'invoice_number', 'invoice_date', 'due_date', 'subtotal',
                    'discount_type', 'discount_value', 'tax_value', 'total',
                    'paid_amount', 'remaining_amount', 'status', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                ],
                eagerLoad: ['patient', 'visit', 'items', 'payments'],
            ),
            'invoice_items' => new SyncEntityRegistration(
                entityTable: 'invoice_items',
                modelClass: InvoiceItem::class,
                resourceClass: InvoiceItemResource::class,
                fillable: [
                    'invoice_id', 'service_id', 'treatment_plan_item_id',
                    'visit_id', 'clinical_lab_case_id', 'tooth_number', 'surface', 'description', 'quantity',
                    'unit_price', 'catalog_unit_price', 'price_override_reason',
                    'discount_value', 'tax_value', 'total',
                ],
                uuidRelations: [
                    'invoice_uuid' => ['model' => Invoice::class, 'column' => 'invoice_id'],
                    'visit_uuid' => ['model' => Visit::class, 'column' => 'visit_id'],
                    'clinical_lab_case_uuid' => ['model' => ClinicalLabCase::class, 'column' => 'clinical_lab_case_id'],
                ],
                eagerLoad: ['invoice', 'visit', 'service', 'clinicalLabCase'],
                pushEnabled: false,
            ),
            'payments' => new SyncEntityRegistration(
                entityTable: 'payments',
                modelClass: Payment::class,
                resourceClass: PaymentResource::class,
                fillable: [
                    'patient_id', 'invoice_id', 'refunded_payment_id',
                    'branch_id', 'cashbox_id', 'bank_account_id', 'amount',
                    'is_refund', 'payment_method', 'payment_date',
                    'reference_number', 'notes',
                ],
                uuidRelations: [
                    'patient_uuid' => ['model' => Patient::class, 'column' => 'patient_id'],
                    'invoice_uuid' => ['model' => Invoice::class, 'column' => 'invoice_id'],
                    'refunded_payment_uuid' => ['model' => Payment::class, 'column' => 'refunded_payment_id'],
                ],
                eagerLoad: ['patient', 'invoice', 'refundedPayment', 'cashbox', 'bankAccount'],
            ),
            'suppliers' => new SyncEntityRegistration(
                entityTable: 'suppliers',
                modelClass: Supplier::class,
                resourceClass: SupplierResource::class,
                fillable: [
                    'name', 'contact_name', 'phone', 'email', 'address', 'tax_number',
                    'opening_balance', 'current_balance', 'status', 'notes',
                ],
            ),
            'inventory_items' => new SyncEntityRegistration(
                entityTable: 'inventory_items',
                modelClass: InventoryItem::class,
                resourceClass: InventoryItemResource::class,
                fillable: [
                    'name', 'category_id', 'sku', 'barcode', 'supplier_id',
                    'unit', 'quantity_on_hand', 'minimum_quantity',
                    'expiry_date', 'purchase_price', 'selling_price',
                    'storage_location', 'branch_id', 'status',
                ],
                uuidRelations: [
                    'supplier_uuid' => ['model' => Supplier::class, 'column' => 'supplier_id'],
                ],
                eagerLoad: ['category', 'supplier'],
            ),
            'inventory_movements' => new SyncEntityRegistration(
                entityTable: 'inventory_movements',
                modelClass: InventoryMovement::class,
                resourceClass: InventoryMovementResource::class,
                fillable: [
                    'inventory_item_id', 'branch_id', 'type', 'quantity',
                    'balance_after', 'unit_cost', 'reference_type',
                    'reference_id', 'notes', 'occurred_at',
                ],
                uuidRelations: [
                    'inventory_item_uuid' => ['model' => InventoryItem::class, 'column' => 'inventory_item_id'],
                ],
                eagerLoad: ['inventoryItem'],
                versioned: false,
                pushEnabled: false,
            ),
            'purchases' => new SyncEntityRegistration(
                entityTable: 'purchases',
                modelClass: Purchase::class,
                resourceClass: PurchaseResource::class,
                fillable: [
                    'supplier_id', 'branch_id', 'purchase_number',
                    'supplier_invoice_number', 'purchase_date', 'due_date', 'subtotal',
                    'discount_value', 'tax_value', 'total', 'paid_amount',
                    'remaining_amount', 'status', 'notes',
                ],
                uuidRelations: [
                    'supplier_uuid' => ['model' => Supplier::class, 'column' => 'supplier_id'],
                ],
                eagerLoad: ['supplier', 'items.inventoryItem', 'supplierPayments'],
            ),
            'supplier_payments' => new SyncEntityRegistration(
                entityTable: 'supplier_payments',
                modelClass: SupplierPayment::class,
                resourceClass: SupplierPaymentResource::class,
                fillable: [
                    'supplier_id', 'purchase_id', 'branch_id', 'cashbox_id',
                    'bank_account_id', 'payment_date', 'payment_method',
                    'reference_number', 'amount', 'notes',
                ],
                uuidRelations: [
                    'supplier_uuid' => ['model' => Supplier::class, 'column' => 'supplier_id'],
                    'purchase_uuid' => ['model' => Purchase::class, 'column' => 'purchase_id'],
                    'cashbox_uuid' => ['model' => Cashbox::class, 'column' => 'cashbox_id'],
                    'bank_account_uuid' => ['model' => BankAccount::class, 'column' => 'bank_account_id'],
                ],
                eagerLoad: ['supplier', 'purchase', 'cashbox', 'bankAccount'],
            ),
            'assets' => new SyncEntityRegistration(
                entityTable: 'assets',
                modelClass: Asset::class,
                resourceClass: AssetResource::class,
                fillable: [
                    'branch_id', 'category_id', 'name', 'serial_number',
                    'purchase_date', 'purchase_price', 'supplier_id',
                    'warranty_until', 'location', 'status', 'notes',
                ],
                uuidRelations: [
                    'supplier_uuid' => ['model' => Supplier::class, 'column' => 'supplier_id'],
                ],
                eagerLoad: ['category', 'supplier', 'maintenance'],
            ),
            'asset_maintenance' => new SyncEntityRegistration(
                entityTable: 'asset_maintenance',
                modelClass: AssetMaintenance::class,
                resourceClass: AssetMaintenanceResource::class,
                fillable: [
                    'asset_id', 'scheduled_date', 'completed_date', 'cost',
                    'status', 'notes',
                ],
                uuidRelations: [
                    'asset_uuid' => ['model' => Asset::class, 'column' => 'asset_id'],
                ],
                eagerLoad: ['asset'],
                versioned: false,
            ),
            'doctors' => new SyncEntityRegistration(
                entityTable: 'doctors',
                modelClass: Doctor::class,
                resourceClass: DoctorResource::class,
                fillable: [
                    'user_id', 'name', 'specialty', 'phone', 'email', 'color',
                    'commission_type', 'commission_value', 'status',
                ],
                versioned: false,
            ),
            'employees' => new SyncEntityRegistration(
                entityTable: 'employees',
                modelClass: Employee::class,
                resourceClass: EmployeeResource::class,
                fillable: [
                    'user_id', 'name', 'phone', 'email', 'job_title', 'salary',
                    'hire_date', 'branch_id', 'status',
                ],
                versioned: false,
            ),
            'employee_attendance' => new SyncEntityRegistration(
                entityTable: 'employee_attendance',
                modelClass: EmployeeAttendance::class,
                resourceClass: EmployeeAttendanceResource::class,
                fillable: [
                    'employee_id', 'attendance_date', 'check_in', 'check_out',
                    'status', 'notes',
                ],
                uuidRelations: [
                    'employee_uuid' => ['model' => Employee::class, 'column' => 'employee_id'],
                ],
                eagerLoad: ['employee'],
                versioned: false,
            ),
            'employee_leaves' => new SyncEntityRegistration(
                entityTable: 'employee_leaves',
                modelClass: EmployeeLeave::class,
                resourceClass: EmployeeLeaveResource::class,
                fillable: [
                    'employee_id', 'start_date', 'end_date', 'type', 'status', 'notes',
                ],
                uuidRelations: [
                    'employee_uuid' => ['model' => Employee::class, 'column' => 'employee_id'],
                ],
                eagerLoad: ['employee'],
                versioned: false,
            ),
            'payrolls' => new SyncEntityRegistration(
                entityTable: 'payrolls',
                modelClass: Payroll::class,
                resourceClass: PayrollResource::class,
                fillable: [
                    'year', 'month', 'payroll_date', 'gross_total',
                    'deductions_total', 'advances_total', 'net_total', 'status',
                ],
                eagerLoad: ['items'],
                versioned: false,
            ),
            'doctor_commissions' => new SyncEntityRegistration(
                entityTable: 'doctor_commissions',
                modelClass: DoctorCommission::class,
                resourceClass: null,
                fillable: [
                    'doctor_id', 'invoice_id', 'revenue_amount',
                    'commission_amount', 'commission_date', 'status', 'notes',
                ],
                uuidRelations: [
                    'doctor_uuid' => ['model' => Doctor::class, 'column' => 'doctor_id'],
                ],
                eagerLoad: ['doctor'],
                versioned: false,
                pushEnabled: false,
            ),
            'report_exports' => new SyncEntityRegistration(
                entityTable: 'report_exports',
                modelClass: ReportExport::class,
                resourceClass: ReportExportResource::class,
                fillable: [
                    'report', 'format', 'status', 'filters', 'storage_disk',
                    'storage_path', 'filename', 'mime_type', 'size_bytes',
                    'metadata', 'error_message', 'requested_by', 'started_at',
                    'completed_at',
                ],
                eagerLoad: ['requester'],
                versioned: false,
                pushEnabled: false,
            ),
            'scheduled_reports' => new SyncEntityRegistration(
                entityTable: 'scheduled_reports',
                modelClass: ScheduledReport::class,
                resourceClass: ScheduledReportResource::class,
                fillable: [
                    'name', 'report', 'format', 'enabled', 'frequency',
                    'time_of_day', 'timezone', 'filters', 'recipients',
                    'next_run_at', 'last_run_at',
                ],
                eagerLoad: ['lastExport'],
                versioned: false,
            ),
            'backup_runs' => new SyncEntityRegistration(
                entityTable: 'backup_runs',
                modelClass: BackupRun::class,
                resourceClass: BackupRunResource::class,
                fillable: [
                    'type', 'status', 'source_backup_id', 'storage_disk',
                    'storage_path', 'filename', 'format', 'checksum',
                    'size_bytes', 'include_attachments', 'cloud_enabled',
                    'cloud_disk', 'cloud_path', 'validation_status',
                    'validation_report', 'metadata', 'error_message',
                    'restore_mode', 'requested_by', 'started_at',
                    'completed_at',
                ],
                eagerLoad: ['requester', 'sourceBackup'],
                versioned: false,
                pushEnabled: false,
            ),
            'backup_schedules' => new SyncEntityRegistration(
                entityTable: 'backup_schedules',
                modelClass: BackupSchedule::class,
                resourceClass: BackupScheduleResource::class,
                fillable: [
                    'name', 'enabled', 'frequency', 'time_of_day', 'timezone',
                    'target_disk', 'cloud_enabled', 'cloud_disk',
                    'include_attachments', 'retention_days', 'next_run_at',
                    'last_run_at',
                ],
                eagerLoad: ['lastBackup'],
                versioned: false,
            ),
            'notifications' => new SyncEntityRegistration(
                entityTable: 'notifications',
                modelClass: ClinicNotification::class,
                resourceClass: NotificationResource::class,
                fillable: [
                    'user_id', 'actor_id', 'type', 'category', 'priority',
                    'status', 'channel', 'title', 'body', 'data', 'action_url',
                    'source_type', 'source_id', 'scheduled_for', 'delivered_at',
                    'read_at', 'dismissed_at', 'expires_at', 'push_ready',
                    'push_payload',
                ],
                eagerLoad: ['actor'],
                pushEnabled: false,
            ),
        ];
    }

    public function get(string $entityTable): ?SyncEntityRegistration
    {
        return $this->registrations[$entityTable] ?? null;
    }

    /**
     * @return array<int, string>
     */
    public function tables(): array
    {
        return array_keys($this->registrations);
    }
}
