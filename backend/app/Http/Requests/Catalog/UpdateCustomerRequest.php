<?php

namespace App\Http\Requests\Catalog;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateCustomerRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if ($this->has('phone')) {
            $phone = preg_replace('/\D/', '', (string) $this->input('phone'));
            if (str_starts_with($phone, '62')) {
                $phone = '0' . substr($phone, 2);
            }
            $this->merge(['phone' => $phone]);
        }
    }

    public function rules(): array
    {
        $businessId = $this->user()->business_id;
        $customerId = $this->route('id') ?? $this->route('customer');

        return [
            'name'  => ['sometimes', 'required', 'string', 'max:255'],
            'phone' => [
                'sometimes',
                'required',
                'string',
                'digits_between:9,15',
                Rule::unique('customers', 'phone')
                    ->where('business_id', $businessId)
                    ->ignore($customerId),
            ],
        ];
    }
}
