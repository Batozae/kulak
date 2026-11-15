<?php

namespace App\Http\Requests\Report;

class TrendReportRequest extends ReportDateFilterRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'granularity' => ['sometimes', 'nullable', 'in:day,week,month'],
        ]);
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'granularity.in' => 'Granularity harus bernilai day, week, atau month.',
        ]);
    }
}
