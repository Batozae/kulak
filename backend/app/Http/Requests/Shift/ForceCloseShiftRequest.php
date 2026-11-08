<?php

namespace App\Http\Requests\Shift;

use Illuminate\Foundation\Http\FormRequest;

class ForceCloseShiftRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'close_note'   => ['required', 'string'],
            'counted_cash' => ['nullable', 'integer', 'min:0'],
        ];
    }
}
