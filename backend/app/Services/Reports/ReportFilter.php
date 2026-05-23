<?php

namespace App\Services\Reports;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;

final readonly class ReportFilter
{
    public function __construct(
        public Carbon $from,
        public Carbon $to,
        public ?int $branchId = null,
        public ?int $doctorId = null,
        public ?int $patientId = null,
        public string $groupBy = 'day',
        public ?array $allowedBranchIds = null,
        public ?array $allowedDoctorIds = null,
    ) {}

    public static function fromArray(array $data, ?array $allowedBranchIds = null, ?array $allowedDoctorIds = null): self
    {
        $from = isset($data['from'])
            ? Carbon::parse((string) $data['from'])->startOfDay()
            : now()->startOfMonth();
        $to = isset($data['to'])
            ? Carbon::parse((string) $data['to'])->endOfDay()
            : now()->endOfMonth();

        return new self(
            from: $from,
            to: $to,
            branchId: isset($data['branch_id']) ? (int) $data['branch_id'] : null,
            doctorId: isset($data['doctor_id']) ? (int) $data['doctor_id'] : null,
            patientId: isset($data['patient_id']) ? (int) $data['patient_id'] : null,
            groupBy: in_array(($data['group_by'] ?? 'day'), ['day', 'week', 'month'], true)
                ? (string) ($data['group_by'] ?? 'day')
                : 'day',
            allowedBranchIds: $allowedBranchIds,
            allowedDoctorIds: $allowedDoctorIds,
        );
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(): array
    {
        return [
            'from' => $this->from->toDateString(),
            'to' => $this->to->toDateString(),
            'branch_id' => $this->branchId,
            'doctor_id' => $this->doctorId,
            'patient_id' => $this->patientId,
            'group_by' => $this->groupBy,
        ];
    }

    public function apply(Builder $query, string $dateColumn, array $columns = []): Builder
    {
        $query->whereBetween($dateColumn, [$this->from, $this->to]);

        return $this->applyDimensions($query, $columns);
    }

    public function applyDimensions(Builder $query, array $columns = []): Builder
    {
        if ($this->allowedBranchIds !== null && in_array('branch_id', $columns, true)) {
            $query->whereIn('branch_id', $this->allowedBranchIds);
        }
        if ($this->allowedDoctorIds !== null && in_array('doctor_id', $columns, true)) {
            $query->whereIn('doctor_id', $this->allowedDoctorIds);
        }
        if ($this->branchId !== null && in_array('branch_id', $columns, true)) {
            $query->where('branch_id', $this->branchId);
        }
        if ($this->doctorId !== null && in_array('doctor_id', $columns, true)) {
            $query->where('doctor_id', $this->doctorId);
        }
        if ($this->patientId !== null && in_array('patient_id', $columns, true)) {
            $query->where('patient_id', $this->patientId);
        }

        return $query;
    }
}
