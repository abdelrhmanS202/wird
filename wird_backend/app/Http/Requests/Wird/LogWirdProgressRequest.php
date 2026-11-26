<?php

namespace App\Http\Requests\Wird;

use Illuminate\Foundation\Http\FormRequest;

class LogWirdProgressRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'from_page' => 'required|integer|min:1|max:10000',
            'to_page' => 'required|integer|min:1|max:10000|gte:from_page',
            'reading_mode' => 'nullable|string|in:in_app,physical_mushaf',
            'notes' => 'nullable|string|max:1000',
        ];
    }
}
