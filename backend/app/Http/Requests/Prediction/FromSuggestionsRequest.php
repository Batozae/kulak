<?php

namespace App\Http\Requests\Prediction;

use Illuminate\Foundation\Http\FormRequest;

class FromSuggestionsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'supplier_id' => ['sometimes', 'integer', 'min:1'],
            'product_ids' => ['sometimes', 'array'],
            'product_ids.*' => ['integer', 'min:1', 'distinct'],
        ];
    }
}
