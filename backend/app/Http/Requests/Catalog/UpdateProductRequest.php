<?php

namespace App\Http\Requests\Catalog;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateProductRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;
        $productId = $this->route('id') ?? $this->route('product');

        return [
            'name'              => ['sometimes', 'required', 'string', 'max:255'],
            'category_id'       => [
                'sometimes',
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
                Rule::unique('products', 'barcode')
                    ->where('business_id', $businessId)
                    ->ignore($productId),
            ],
            'sell_price'        => ['sometimes', 'required', 'integer', 'min:0'],
            'avg_cost'          => ['sometimes', 'nullable', 'integer', 'min:0'],
            'unit'              => ['sometimes', 'required', 'string', 'max:20'],
            'min_stock'         => ['sometimes', 'nullable', 'integer', 'min:0'],
            'target_cover_days' => ['sometimes', 'nullable', 'integer', 'min:0'],
            'is_active'         => ['sometimes', 'nullable', 'boolean'],
        ];
    }
}
