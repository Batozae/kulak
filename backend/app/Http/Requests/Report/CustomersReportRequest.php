<?php

namespace App\Http\Requests\Report;

class CustomersReportRequest extends ReportDateFilterRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'sort'  => ['sometimes', 'nullable', 'in:spend,transactions'],
            'limit' => ['sometimes', 'nullable', 'integer', 'min:1', 'max:100'],
        ]);
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'sort.in'   => 'Parameter sort harus bernilai spend atau transactions.',
            'limit.min' => 'Limit minimal 1.',
            'limit.max' => 'Limit maksimal 100.',
        ]);
    }
}
