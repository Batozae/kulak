<?php

namespace App\Http\Requests\Stock;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreOpnameRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $b = $this->user()->business_id;

        return [
            'note'                => ['nullable', 'string', 'max:255'],
            'items'               => ['required', 'array', 'min:1'],
            'items.*.product_id'  => ['required', 'integer', 'distinct',
                Rule::exists('products', 'id')->where('business_id', $b)],
            'items.*.counted_qty' => ['required', 'integer', 'min:0'],
            'items.*.reason'      => ['nullable', 'string', 'max:255'],
        ];
    }
}
