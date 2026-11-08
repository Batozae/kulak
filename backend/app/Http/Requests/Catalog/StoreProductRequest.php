<?php

namespace App\Http\Requests\Catalog;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreProductRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;

        return [
            'name'              => ['required', 'string', 'max:255'],
            'category_id'       => [
                'required',
                'integer',
                Rule::exists('categories', 'id')->where('business_id', $businessId),
            ],
            'supplier_id'       => [
                'nullable',
                'integer',
                Rule::exists('suppliers', 'id')->where('business_id', $businessId),
            ],
            'barcode'           => [
                'nullable',
                'string',
                'max:100',
                Rule::unique('products', 'barcode')->where('business_id', $businessId),
            ],
            'sell_price'        => ['required', 'integer', 'min:0'],
            'avg_cost'          => ['nullable', 'integer', 'min:0'],
            'unit'              => ['nullable', 'string', 'max:20'],
            'min_stock'         => ['nullable', 'integer', 'min:0'],
            'target_cover_days' => ['nullable', 'integer', 'min:0'],
            'is_active'         => ['nullable', 'boolean'],
        ];
    }
}
