<?php

namespace App\Http\Requests\Report;

use Carbon\Carbon;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class ReportDateFilterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'from' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'to'   => ['sometimes', 'nullable', 'date_format:Y-m-d'],
        ];
    }

    public function messages(): array
    {
        return [
            'from.date_format' => 'Format tanggal awal (from) harus Y-m-d.',
            'to.date_format'   => 'Format tanggal akhir (to) harus Y-m-d.',
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function ($validator) {
            if ($validator->errors()->isNotEmpty()) {
                return;
            }

            $tz = 'Asia/Jakarta';
            $today = Carbon::now($tz)->startOfDay();

            $fromStr = $this->query('from', $this->input('from'));
            $toStr = $this->query('to', $this->input('to'));

            $from = $fromStr ? Carbon::createFromFormat('Y-m-d', $fromStr, $tz)->startOfDay() : null;
            $to = $toStr ? Carbon::createFromFormat('Y-m-d', $toStr, $tz)->startOfDay() : null;

            if ($from === null && $to === null) {
                $effectiveTo = $today;
                $effectiveFrom = $today->copy()->subDays(29);
            } elseif ($from === null) {
                $effectiveTo = $to;
                $effectiveFrom = $to->copy()->subDays(29);
            } elseif ($to === null) {
                $effectiveFrom = $from;
                $effectiveTo = $today;
            } else {
                $effectiveFrom = $from;
                $effectiveTo = $to;
            }

            if ($effectiveTo->lt($effectiveFrom)) {
                $validator->errors()->add('to', 'Tanggal akhir (to) harus sama dengan atau setelah tanggal awal (from).');
            } elseif (($effectiveFrom->diffInDays($effectiveTo) + 1) > 366) {
                $validator->errors()->add('to', 'Rentang tanggal maksimal 366 hari.');
            }
        });
    }

    public function dateRange(): array
    {
        $tz = 'Asia/Jakarta';
        $today = Carbon::now($tz)->startOfDay();

        $fromStr = $this->query('from', $this->input('from'));
        $toStr = $this->query('to', $this->input('to'));

        $from = $fromStr ? Carbon::createFromFormat('Y-m-d', $fromStr, $tz)->startOfDay() : null;
        $to = $toStr ? Carbon::createFromFormat('Y-m-d', $toStr, $tz)->startOfDay() : null;

        if ($from === null && $to === null) {
            $effectiveTo = $today;
            $effectiveFrom = $today->copy()->subDays(29);
        } elseif ($from === null) {
            $effectiveTo = $to;
            $effectiveFrom = $to->copy()->subDays(29);
        } elseif ($to === null) {
            $effectiveFrom = $from;
            $effectiveTo = $today;
        } else {
            $effectiveFrom = $from;
            $effectiveTo = $to;
        }

        return [
            'from_string' => $effectiveFrom->toDateString(),
            'to_string'   => $effectiveTo->toDateString(),
            'from_carbon' => $effectiveFrom,
            'to_carbon'   => $effectiveTo,
            'start_utc'   => $effectiveFrom->copy()->utc(),
            'end_utc'     => $effectiveTo->copy()->endOfDay()->utc(),
            'days'        => (int) ($effectiveFrom->diffInDays($effectiveTo) + 1),
        ];
    }
}
