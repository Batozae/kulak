<?php

namespace App\Http\Requests\Report;

use Illuminate\Validation\Rule;

class ExportProductsSoldRequest extends ProductsSoldReportRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'format' => ['required', 'string', Rule::in(['pdf', 'csv'])],
        ]);
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'format.required' => 'Format ekspor wajib diisi (pdf atau csv).',
            'format.in' => 'Format ekspor harus bernilai pdf atau csv.',
        ]);
    }
}
