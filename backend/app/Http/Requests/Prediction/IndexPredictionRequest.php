<?php

namespace App\Http\Requests\Prediction;

use Illuminate\Foundation\Http\FormRequest;

class IndexPredictionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'needs_restock' => ['sometimes', 'in:0,1'],
            'supplier_id' => ['sometimes', 'integer', 'min:1'],
            'abc' => ['sometimes', 'in:A,B,C'],
            'page' => ['sometimes', 'integer', 'min:1'],
        ];
    }
}
