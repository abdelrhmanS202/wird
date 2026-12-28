<?php

namespace App\Http\Requests\Khatmah;

use Illuminate\Foundation\Http\FormRequest;

class LogKhatmahProgressRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'khatmah_id' => 'nullable|integer|min:1',
            'from_page' => 'required|integer|min:1|max:604',
            'to_page' => 'required|integer|min:1|max:604|gte:from_page',
            'log_date' => 'nullable|date',
            'notes' => 'nullable|string|max:500',
        ];
    }
}
