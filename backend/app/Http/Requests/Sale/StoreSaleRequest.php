<?php

namespace App\Http\Requests\Sale;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreSaleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;

        return [
            'idempotency_key' => ['required', 'string', 'min:8', 'max:64'],
            'status'          => ['required', 'string', Rule::in(['completed', 'pending'])],
            'customer_id'     => [
                'nullable',
                'integer',
                Rule::exists('customers', 'id')->where('business_id', $businessId),
            ],
            'items'           => ['required', 'array', 'min:1'],
            'items.*.product_id' => [
                'required',
                'integer',
                Rule::exists('products', 'id')->where('business_id', $businessId),
            ],
            'items.*.qty'     => ['required', 'integer', 'min:1'],

            // Payment: wajib bila completed, dilarang bila pending
            'payment'         => [
                Rule::requiredIf(fn () => $this->input('status') === 'completed'),
                Rule::prohibitedIf(fn () => $this->input('status') === 'pending'),
                'array',
            ],
            'payment.method'  => [
                Rule::requiredIf(fn () => $this->input('status') === 'completed'),
                'string',
                Rule::in(['cash', 'qris']),
            ],
            'payment.amount'  => [
                Rule::requiredIf(fn () => $this->input('status') === 'completed'),
                'integer',
                'min:1',
            ],
            'payment.reference' => ['nullable', 'string', 'max:255'],
        ];
    }
}
