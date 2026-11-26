<?php

namespace App\Http\Requests\Hifz;

use Illuminate\Foundation\Http\FormRequest;

class StoreHifzPlanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => 'nullable|string|max:100',
            'surah_number' => 'required|integer|min:1|max:114',
            'surah_name' => 'required|string|max:100',
            'start_ayah' => 'required|integer|min:1',
            'end_ayah' => 'required|integer|gte:start_ayah',
            'target_repeats' => 'nullable|integer|min:1|max:100',
            'selected_sheikh_id' => 'nullable|string|max:50',
            'echo_pause_enabled' => 'nullable|boolean',
            'echo_pause_seconds' => 'nullable|integer|min:0|max:30',
        ];
    }
}
