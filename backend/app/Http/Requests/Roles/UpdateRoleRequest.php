<?php

namespace App\Http\Requests\Roles;

use App\Models\Role;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateRoleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $roleId = $this->route('role')?->id;

        return [
            'name' => ['sometimes', 'required', 'string', 'max:120', Rule::unique('roles', 'name')->ignore($roleId)],
            'description' => ['nullable', 'string', 'max:1000'],
            'branch_scope_mode' => ['sometimes', Rule::in([Role::SCOPE_UNRESTRICTED, Role::SCOPE_SCOPED])],
            'doctor_scope_mode' => ['sometimes', Rule::in([Role::SCOPE_UNRESTRICTED, Role::SCOPE_SCOPED])],
            'permissions' => ['sometimes', 'array'],
            'permissions.*' => ['string', 'exists:permissions,key'],
        ];
    }
}
