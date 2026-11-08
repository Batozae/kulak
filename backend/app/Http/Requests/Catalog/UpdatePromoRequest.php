<?php

namespace App\Http\Requests\Catalog;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdatePromoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;

        return [
            'name'         => ['sometimes', 'required', 'string', 'max:255'],
            'type'         => ['sometimes', 'required', 'string', Rule::in(['percent', 'nominal'])],
            'scope'        => ['sometimes', 'required', 'string', Rule::in(['product', 'transaction'])],
            'product_id'   => [
                'nullable',
                Rule::requiredIf(fn () => $this->input('scope') === 'product'),
                Rule::prohibitedIf(fn () => $this->input('scope') === 'transaction'),
                Rule::exists('products', 'id')->where('business_id', $businessId),
            ],
            'value'        => [
                'sometimes',
                'required',
                'integer',
                function ($attribute, $value, $fail) {
                    $type = $this->input('type', $this->route('promo')?->type);
                    if ($type === 'percent' && ($value < 1 || $value > 100)) {
                        $fail('Nilai diskon persen harus antara 1 sampai 100.');
                    }
                    if ($type === 'nominal' && $value <= 0) {
                        $fail('Nilai diskon nominal harus lebih dari 0.');
                    }
                },
            ],
            'min_purchase' => ['sometimes', 'nullable', 'integer', 'min:0'],
            'starts_at'    => ['sometimes', 'nullable', 'date'],
            'ends_at'      => ['sometimes', 'nullable', 'date', 'after_or_equal:starts_at'],
            'is_active'    => ['sometimes', 'nullable', 'boolean'],
        ];
    }
}
