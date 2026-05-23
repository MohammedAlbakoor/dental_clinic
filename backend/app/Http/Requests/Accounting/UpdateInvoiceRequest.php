<?php

namespace App\Http\Requests\Accounting;

use App\Http\Requests\Concerns\ResolvesDoctorUuid;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class UpdateInvoiceRequest extends FormRequest
{
    use ResolvesDoctorUuid;

    public function rules(): array
    {
        return [
            'patient_id' => ['sometimes', 'integer', 'exists:patients,id'],
            'patient_uuid' => ['sometimes', 'string', 'exists:patients,uuid'],
            'visit_id' => ['sometimes', 'nullable', 'integer', 'exists:visits,id'],
            'visit_uuid' => ['sometimes', 'nullable', 'uuid', 'exists:visits,uuid'],
            'doctor_id' => ['sometimes', 'nullable', 'integer'],
            'doctor_uuid' => ['sometimes', 'nullable', 'uuid', 'exists:doctors,uuid'],
            'branch_id' => ['sometimes', 'nullable', 'integer'],
            'invoice_date' => ['sometimes', 'date'],
            'due_date' => ['sometimes', 'nullable', 'date'],
            'discount_type' => ['sometimes', 'nullable', Rule::in(config('accounting.discount_types'))],
            'discount_value' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'tax_value' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'status' => ['sometimes', Rule::in(config('accounting.invoice_statuses')), Rule::notIn(['unpaid', 'partially_paid', 'paid'])],
            'notes' => ['sometimes', 'nullable', 'string'],
            'reason' => ['sometimes', 'nullable', 'string', 'max:500'],
            'items' => ['sometimes', 'array', 'min:1'],
            'items.*.service_id' => [
                'nullable',
                'integer',
                Rule::exists('services', 'id')->whereNull('deleted_at'),
            ],
            'items.*.treatment_plan_item_id' => ['nullable', 'integer', 'exists:treatment_plan_items,id'],
            'items.*.visit_id' => ['nullable', 'integer', 'exists:visits,id'],
            'items.*.visit_uuid' => ['nullable', 'uuid', 'exists:visits,uuid'],
            'items.*.clinical_lab_case_id' => ['nullable', 'integer', 'exists:clinical_lab_cases,id'],
            'items.*.clinical_lab_case_uuid' => ['nullable', 'uuid', 'exists:clinical_lab_cases,uuid'],
            'items.*.tooth_number' => ['nullable', 'string', 'max:8'],
            'items.*.surface' => ['nullable', 'string', 'max:40'],
            'items.*.description' => ['required_with:items', 'string', 'max:255'],
            'items.*.quantity' => ['required_with:items', 'numeric', 'min:0.01'],
            'items.*.unit_price' => ['required_with:items', 'numeric', 'min:0'],
            'items.*.price_override_reason' => ['nullable', 'string', 'max:500'],
            'items.*.discount_value' => ['nullable', 'numeric', 'min:0'],
            'items.*.tax_value' => ['nullable', 'numeric', 'min:0'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            if (in_array($this->input('status'), ['unpaid', 'partially_paid', 'paid'], true)) {
                $validator->errors()->add('status', 'Invoice payment status is calculated from payments and cannot be set manually.');
            }
        });
    }
}
