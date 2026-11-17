<?php

namespace App\Http\Requests\Attendance;

use App\Http\Requests\Report\ReportDateFilterRequest;

class AttendanceFilterRequest extends ReportDateFilterRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'user_id' => ['sometimes', 'nullable', 'integer', 'min:1'],
            'page'    => ['sometimes', 'nullable', 'integer', 'min:1'],
        ]);
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'user_id.integer' => 'User ID harus berupa angka.',
            'page.integer'    => 'Page harus berupa angka.',
        ]);
    }
}
