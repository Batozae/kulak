<?php

namespace App\Http\Requests\Catalog;

use Illuminate\Foundation\Http\FormRequest;

class UpdateSupplierRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name'           => ['sometimes', 'required', 'string', 'max:255'],
            'phone'          => ['nullable', 'string', 'max:50'],
            'lead_time_days' => ['sometimes', 'required', 'integer', 'min:0'],
        ];
    }
}
