<?php

namespace App\Http\Requests\Concerns;

use App\Models\Doctor;

trait ResolvesDoctorUuid
{
    protected function prepareForValidation(): void
    {
        if (! $this->filled('doctor_uuid') || $this->filled('doctor_id')) {
            return;
        }

        $doctorId = Doctor::query()
            ->where('uuid', $this->string('doctor_uuid')->toString())
            ->value('id');

        if ($doctorId !== null) {
            $this->merge(['doctor_id' => $doctorId]);
        }
    }
}
