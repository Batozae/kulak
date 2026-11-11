<?php

namespace App\Http\Requests\Stock;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SavePurchaseInvoiceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $b = $this->user()->business_id;

        return [
            'supplier_id'          => ['required', 'integer', Rule::exists('suppliers', 'id')->where('business_id', $b)],
            'invoice_date'         => ['required', 'date_format:Y-m-d'],
            'reference_no'         => ['nullable', 'string', 'max:100'],
            'items'                => ['required', 'array', 'min:1'],
            'items.*.product_id'   => ['required', 'integer', 'distinct',
                Rule::exists('products', 'id')->where('business_id', $b)->where('is_active', true)],
            'items.*.qty'          => ['required', 'integer', 'min:1'],
            'items.*.unit_cost'    => ['required', 'integer', 'min:0'],
        ];
    }
}
