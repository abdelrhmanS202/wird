<?php

namespace App\Http\Requests\Khatmah;

use Illuminate\Foundation\Http\FormRequest;

class StoreKhatmahRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => 'nullable|string|max:100',
            'target_days' => 'required|integer|min:1|max:365',
            'start_page' => 'nullable|integer|min:1|max:604',
        ];
    }
}
