<?php

namespace App\Http\Controllers\Api;

use App\Models\Doctor;
use App\Models\DoctorCommission;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class CommissionController extends ApiController
{
    public function index(): JsonResponse
    {
        return ApiResponse::success(
            DoctorCommission::query()
                ->with('doctor')
                ->latest('commission_date')
                ->get()
                ->map(fn (DoctorCommission $commission): array => [
                    'uuid' => $commission->uuid,
                    'doctor_uuid' => $commission->doctor?->uuid,
                    'doctor_name' => $commission->doctor?->name,
                    'revenue_amount' => (float) $commission->revenue_amount,
                    'commission_amount' => (float) $commission->commission_amount,
                    'commission_date' => $commission->commission_date?->toISOString(),
                    'status' => $commission->status,
                ])
                ->values(),
        );
    }

    public function performance(): JsonResponse
    {
        return ApiResponse::success(
            Doctor::query()
                ->with('commissions')
                ->get()
                ->map(fn (Doctor $doctor): array => [
                    'doctor_uuid' => $doctor->uuid,
                    'doctor_name' => $doctor->name,
                    'commission_type' => $doctor->commission_type,
                    'commission_value' => (float) $doctor->commission_value,
                    'commission_due' => round((float) $doctor->commissions->sum('commission_amount'), 2),
                ])
                ->values(),
        );
    }
}
