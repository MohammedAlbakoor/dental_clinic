<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Hr\StoreDoctorRequest;
use App\Http\Resources\DoctorResource;
use App\Models\Doctor;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DoctorController extends ApiController
{
    public function __construct(private readonly DataAccessScope $accessScope) {}

    public function index(Request $request): JsonResponse
    {
        $doctors = Doctor::query()
            ->tap(fn (Builder $query) => $this->accessScope->applyDoctorList($query, $request->user()))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(function (Builder $nested) use ($search): void {
                    $nested->where('name', 'like', $search)
                        ->orWhere('specialty', 'like', $search)
                        ->orWhere('phone', 'like', $search)
                        ->orWhere('email', 'like', $search);
                });
            })
            ->orderBy('name');

        $paginated = $doctors
            ->paginate($this->perPage($request))
            ->through(fn (Doctor $doctor): DoctorResource => new DoctorResource($doctor));

        return ApiResponse::paginated($paginated);
    }

    public function store(StoreDoctorRequest $request): JsonResponse
    {
        $doctor = Doctor::query()->create([
            ...$request->validated(),
            'color' => $request->validated('color', '#0078d4'),
            'commission_type' => $request->validated('commission_type', 'percentage'),
            'commission_value' => $request->validated('commission_value', 0),
            'status' => $request->validated('status', 'active'),
        ]);

        return ApiResponse::created(new DoctorResource($doctor), 'Doctor created.');
    }

    public function show(Request $request, Doctor $doctor): JsonResponse
    {
        abort_unless($this->accessScope->canAccessDoctor($doctor, $request->user()), 404);

        return ApiResponse::success(new DoctorResource($doctor));
    }

    public function update(StoreDoctorRequest $request, Doctor $doctor): JsonResponse
    {
        abort_unless($this->accessScope->canAccessDoctor($doctor, $request->user()), 404);

        $doctor->fill($request->validated())->save();

        return ApiResponse::success(new DoctorResource($doctor->refresh()), 'Doctor updated.');
    }
}
