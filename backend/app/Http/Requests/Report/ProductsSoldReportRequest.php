<?php

namespace App\Http\Requests\Report;

class ProductsSoldReportRequest extends ReportDateFilterRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'sort'  => ['sometimes', 'nullable', 'in:qty,revenue,profit'],
            'limit' => ['sometimes', 'nullable', 'integer', 'min:1', 'max:100'],
        ]);
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'sort.in'   => 'Parameter sort harus bernilai qty, revenue, atau profit.',
            'limit.min' => 'Limit minimal 1.',
            'limit.max' => 'Limit maksimal 100.',
        ]);
    }
}
