<?php

namespace App\Http\Requests\AuditLog;

use App\Http\Requests\Report\ReportDateFilterRequest;

class AuditLogFilterRequest extends ReportDateFilterRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'action'  => ['sometimes', 'nullable', 'string', 'max:100'],
            'user_id' => ['sometimes', 'nullable', 'integer', 'min:1'],
            'page'    => ['sometimes', 'nullable', 'integer', 'min:1'],
        ]);
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'action.string'   => 'Action harus berupa teks.',
            'user_id.integer' => 'User ID harus berupa angka.',
            'page.integer'    => 'Page harus berupa angka.',
        ]);
    }
}
