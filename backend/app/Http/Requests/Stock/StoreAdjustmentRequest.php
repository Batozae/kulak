<?php

namespace App\Http\Requests\Stock;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreAdjustmentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $b = $this->user()->business_id;

        return [
            'product_id' => ['required', 'integer', Rule::exists('products', 'id')->where('business_id', $b)],
            'qty'        => ['required', 'integer', 'min:1'],
            'reason'     => ['required', 'string', 'max:255'],
        ];
    }
}
