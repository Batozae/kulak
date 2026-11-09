<?php

namespace App\Http\Requests\Sale;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class PaySaleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;

        return [
            'payment'           => ['required', 'array'],
            'payment.method'    => ['required', 'string', Rule::in(['cash', 'qris'])],
            'payment.amount'    => ['required', 'integer', 'min:1'],
            'payment.reference' => ['nullable', 'string', 'max:255'],

            'items'             => ['nullable', 'array', 'min:1'],
            'items.*.product_id'=> [
                'required',
                'integer',
                Rule::exists('products', 'id')->where('business_id', $businessId),
            ],
            'items.*.qty'       => ['required', 'integer', 'min:1'],
        ];
    }
}
