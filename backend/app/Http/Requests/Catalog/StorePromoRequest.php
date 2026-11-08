<?php

namespace App\Http\Requests\Catalog;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePromoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;

        return [
            'name'         => ['required', 'string', 'max:255'],
            'type'         => ['required', 'string', Rule::in(['percent', 'nominal'])],
            'scope'        => ['required', 'string', Rule::in(['product', 'transaction'])],
            'product_id'   => [
                Rule::requiredIf(fn () => $this->input('scope') === 'product'),
                'nullable',
                Rule::prohibitedIf(fn () => $this->input('scope') === 'transaction'),
                Rule::exists('products', 'id')->where('business_id', $businessId),
            ],
            'value'        => [
                'required',
                'integer',
                fn ($attribute, $value, $fail) => match ($this->input('type')) {
                    'percent' => ($value < 1 || $value > 100) ? $fail('Nilai diskon persen harus antara 1 sampai 100.') : null,
                    'nominal' => ($value <= 0) ? $fail('Nilai diskon nominal harus lebih dari 0.') : null,
                    default   => null,
                },
            ],
            'min_purchase' => ['nullable', 'integer', 'min:0'],
            'starts_at'    => ['nullable', 'date'],
            'ends_at'      => ['nullable', 'date', 'after_or_equal:starts_at'],
            'is_active'    => ['nullable', 'boolean'],
        ];
    }
}
