<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\BranchResource;
use App\Models\Branch;
use App\Models\User;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class BranchController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        /** @var User|null $user */
        $user = $request->user();
        $this->ensureDefaultBranch();

        $branches = Branch::query()
            ->where('status', 'active')
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(function (Builder $nested) use ($search): void {
                    $nested->where('name', 'like', $search)
                        ->orWhere('code', 'like', $search)
                        ->orWhere('uuid', 'like', $search);
                });
            })
            ->when(
                ! ($user?->hasPermission(PermissionKey::SETTINGS_BRANCH_MANAGE) ?? false),
                fn (Builder $query) => $query->whereHas(
                    'users',
                    fn (Builder $users) => $users->whereKey($user?->id),
                ),
            )
            ->orderByDesc('is_default')
            ->orderBy('name')
            ->get();

        if ($branches->isEmpty()) {
            $branches = Branch::query()
                ->where('status', 'active')
                ->where('is_default', true)
                ->orderBy('name')
                ->get();
        }

        return ApiResponse::success(BranchResource::collection($branches));
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'code' => ['nullable', 'string', 'max:50', Rule::unique('branches', 'code')],
            'phone' => ['nullable', 'string', 'max:50'],
            'address' => ['nullable', 'string', 'max:500'],
        ]);

        /** @var User|null $user */
        $user = $request->user();
        $code = trim((string) ($validated['code'] ?? ''));
        if ($code === '') {
            $code = $this->makeBranchCode($validated['name']);
        }

        $branch = Branch::query()->create([
            'uuid' => (string) Str::uuid(),
            'name' => $validated['name'],
            'code' => $code,
            'phone' => $validated['phone'] ?? null,
            'address' => $validated['address'] ?? null,
            'status' => 'active',
            'is_default' => false,
        ]);

        if ($user !== null) {
            $branch->users()->syncWithoutDetaching([$user->id]);
        }

        return ApiResponse::success(new BranchResource($branch), status: 201);
    }

    private function ensureDefaultBranch(): void
    {
        if (Branch::query()->exists()) {
            return;
        }

        Branch::query()->create([
            'uuid' => (string) Str::uuid(),
            'name' => 'Main Branch',
            'code' => 'MAIN',
            'status' => 'active',
            'is_default' => true,
        ]);
    }

    private function makeBranchCode(string $name): string
    {
        $base = Str::upper(Str::slug($name, '-'));
        if ($base === '') {
            $base = 'BRANCH';
        }

        $code = Str::limit($base, 40, '');
        $suffix = 1;
        while (Branch::query()->where('code', $code)->exists()) {
            $code = Str::limit($base, 34, '').'-'.$suffix;
            $suffix++;
        }

        return $code;
    }
}
