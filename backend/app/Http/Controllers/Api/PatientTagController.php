<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Patients\StorePatientTagRequest;
use App\Http\Resources\PatientTagResource;
use App\Models\PatientTag;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\ApiResponse;
use App\Support\Audit\AuditEvent;
use Illuminate\Http\JsonResponse;

class PatientTagController extends ApiController
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    public function index(): JsonResponse
    {
        $tags = PatientTag::query()
            ->orderBy('name')
            ->get();

        return ApiResponse::success(PatientTagResource::collection($tags));
    }

    public function store(StorePatientTagRequest $request): JsonResponse
    {
        $tag = PatientTag::query()->create([
            'name' => $request->string('name')->toString(),
            'color' => $request->string('color', '#64748b')->toString(),
        ]);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->auditLogService->record(
            new AuditEvent('patient_tags.created', PatientTag::class, (string) $tag->id, [
                'name' => $tag->name,
            ]),
            $actor,
        );

        return ApiResponse::created(new PatientTagResource($tag), 'Patient tag created.');
    }
}
