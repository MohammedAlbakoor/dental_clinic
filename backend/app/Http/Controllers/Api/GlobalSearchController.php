<?php

namespace App\Http\Controllers\Api;

use App\Models\Appointment;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\TreatmentPlan;
use App\Models\User;
use App\Models\Visit;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class GlobalSearchController extends ApiController
{
    public function __construct(private readonly DataAccessScope $accessScope) {}

    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'q' => ['required', 'string', 'min:2', 'max:120'],
            'limit' => ['nullable', 'integer', 'min:1', 'max:10'],
        ]);

        $query = trim((string) $data['q']);
        $limit = (int) ($data['limit'] ?? 4);
        $user = $request->user();

        $sections = [
            'patients' => $this->patients($query, $limit, $user),
            'appointments' => $this->appointments($query, $limit, $user),
            'visits' => $this->visits($query, $limit, $user),
            'invoices' => $this->invoices($query, $limit, $user),
            'treatment_plans' => $this->treatmentPlans($query, $limit, $user),
        ];

        $results = collect($sections)
            ->flatMap(fn (array $section): array => $section['items'])
            ->values()
            ->all();

        return ApiResponse::success($results, meta: [
            'query' => $query,
            'limit' => $limit,
            'sections' => collect($sections)
                ->map(fn (array $section): array => [
                    'enabled' => $section['enabled'],
                    'count' => $section['count'],
                ])
                ->all(),
        ]);
    }

    private function patients(string $search, int $limit, ?User $user): array
    {
        if (! ($user?->hasPermission(PermissionKey::PATIENTS_VIEW) ?? false)) {
            return $this->disabledSection();
        }

        $term = $this->likeTerm($search);
        $query = Patient::query()
            ->tap(fn (Builder $builder) => $this->accessScope->applyPatient($builder, $user))
            ->where(function (Builder $builder) use ($term): void {
                $builder->where('full_name', 'like', $term)
                    ->orWhere('file_number', 'like', $term)
                    ->orWhere('phone', 'like', $term)
                    ->orWhere('whatsapp', 'like', $term)
                    ->orWhere('email', 'like', $term);
            })
            ->latest();

        return $this->section((clone $query)->count(), $query->limit($limit)->get()->map(
            fn (Patient $patient): array => $this->result(
                module: 'patients',
                uuid: $patient->uuid,
                title: $patient->full_name,
                subtitle: collect([$patient->file_number, $patient->phone])->filter()->implode(' - '),
                route: '/patients/'.$patient->uuid,
            )
        )->all());
    }

    private function appointments(string $search, int $limit, ?User $user): array
    {
        if (! ($user?->hasPermission(PermissionKey::APPOINTMENTS_VIEW) ?? false)) {
            return $this->disabledSection();
        }

        $term = $this->likeTerm($search);
        $query = Appointment::query()
            ->with('patient')
            ->tap(fn (Builder $builder) => $this->accessScope->applyAppointment($builder, $user))
            ->where(function (Builder $builder) use ($term): void {
                $builder->where('title', 'like', $term)
                    ->orWhere('appointment_type', 'like', $term)
                    ->orWhere('status', 'like', $term)
                    ->orWhere('confirmation_status', 'like', $term)
                    ->orWhere('notes', 'like', $term)
                    ->orWhereHas('patient', function (Builder $patient) use ($term): void {
                        $patient->where('full_name', 'like', $term)
                            ->orWhere('phone', 'like', $term)
                            ->orWhere('file_number', 'like', $term);
                    });
            })
            ->latest('start_at');

        return $this->section((clone $query)->count(), $query->limit($limit)->get()->map(
            fn (Appointment $appointment): array => $this->result(
                module: 'appointments',
                uuid: $appointment->uuid,
                title: $appointment->title,
                subtitle: collect([
                    $appointment->patient?->full_name,
                    $appointment->start_at?->toDateString(),
                    $appointment->status,
                ])->filter()->implode(' - '),
                route: '/appointments',
            )
        )->all());
    }

    private function visits(string $search, int $limit, ?User $user): array
    {
        if (! ($user?->hasPermission(PermissionKey::VISITS_VIEW) ?? false)) {
            return $this->disabledSection();
        }

        $term = $this->likeTerm($search);
        $query = Visit::query()
            ->with('patient')
            ->tap(fn (Builder $builder) => $this->accessScope->applyVisit($builder, $user))
            ->where(function (Builder $builder) use ($term): void {
                $builder->where('chief_complaint', 'like', $term)
                    ->orWhere('diagnosis', 'like', $term)
                    ->orWhere('treatment_done', 'like', $term)
                    ->orWhere('clinical_notes', 'like', $term)
                    ->orWhere('status', 'like', $term)
                    ->orWhereHas('patient', function (Builder $patient) use ($term): void {
                        $patient->where('full_name', 'like', $term)
                            ->orWhere('file_number', 'like', $term);
                    });
            })
            ->latest('visit_date');

        return $this->section((clone $query)->count(), $query->limit($limit)->get()->map(
            fn (Visit $visit): array => $this->result(
                module: 'visits',
                uuid: $visit->uuid,
                title: $visit->patient?->full_name ?: ($visit->chief_complaint ?: $visit->status),
                subtitle: collect([
                    $visit->visit_date?->toDateString(),
                    $visit->diagnosis,
                    $visit->status,
                ])->filter()->implode(' - '),
                route: '/visits/'.$visit->uuid,
            )
        )->all());
    }

    private function invoices(string $search, int $limit, ?User $user): array
    {
        if (! ($user?->hasPermission(PermissionKey::FINANCE_VIEW) ?? false)) {
            return $this->disabledSection();
        }

        $term = $this->likeTerm($search);
        $query = Invoice::query()
            ->with('patient')
            ->tap(fn (Builder $builder) => $this->accessScope->applyInvoice($builder, $user))
            ->where(function (Builder $builder) use ($term): void {
                $builder->where('invoice_number', 'like', $term)
                    ->orWhere('status', 'like', $term)
                    ->orWhere('notes', 'like', $term)
                    ->orWhere('total', 'like', $term)
                    ->orWhereHas('patient', function (Builder $patient) use ($term): void {
                        $patient->where('full_name', 'like', $term)
                            ->orWhere('file_number', 'like', $term);
                    });
            })
            ->latest('invoice_date');

        return $this->section((clone $query)->count(), $query->limit($limit)->get()->map(
            fn (Invoice $invoice): array => $this->result(
                module: 'invoices',
                uuid: $invoice->uuid,
                title: $invoice->invoice_number,
                subtitle: collect([
                    $invoice->patient?->full_name,
                    $invoice->status,
                    number_format((float) $invoice->total, 2, '.', ''),
                ])->filter()->implode(' - '),
                route: '/invoices/'.$invoice->uuid,
            )
        )->all());
    }

    private function treatmentPlans(string $search, int $limit, ?User $user): array
    {
        if (! ($user?->hasPermission(PermissionKey::TREATMENT_PLANS_VIEW) ?? false)) {
            return $this->disabledSection();
        }

        $term = $this->likeTerm($search);
        $query = TreatmentPlan::query()
            ->with('patient')
            ->tap(fn (Builder $builder) => $this->accessScope->applyTreatmentPlan($builder, $user))
            ->where(function (Builder $builder) use ($term): void {
                $builder->where('plan_number', 'like', $term)
                    ->orWhere('title', 'like', $term)
                    ->orWhere('diagnosis', 'like', $term)
                    ->orWhere('summary', 'like', $term)
                    ->orWhere('notes', 'like', $term)
                    ->orWhere('status', 'like', $term)
                    ->orWhere('approval_status', 'like', $term)
                    ->orWhereHas('patient', function (Builder $patient) use ($term): void {
                        $patient->where('full_name', 'like', $term)
                            ->orWhere('file_number', 'like', $term);
                    });
            })
            ->latest();

        return $this->section((clone $query)->count(), $query->limit($limit)->get()->map(
            fn (TreatmentPlan $plan): array => $this->result(
                module: 'treatment_plans',
                uuid: $plan->uuid,
                title: $plan->title,
                subtitle: collect([
                    $plan->patient?->full_name,
                    $plan->status,
                    $plan->progress_percent.'%',
                ])->filter()->implode(' - '),
                route: '/treatment-plans',
            )
        )->all());
    }

    private function result(string $module, string $uuid, string $title, string $subtitle, string $route): array
    {
        return compact('module', 'uuid', 'title', 'subtitle', 'route');
    }

    private function section(int $count, array $items): array
    {
        return ['enabled' => true, 'count' => $count, 'items' => $items];
    }

    private function disabledSection(): array
    {
        return ['enabled' => false, 'count' => 0, 'items' => []];
    }

    private function likeTerm(string $search): string
    {
        return '%'.addcslashes($search, "\\%_").'%';
    }
}
