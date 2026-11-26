<?php

namespace App\Http\Requests\Wird;

use Illuminate\Foundation\Http\FormRequest;

class UpdateWirdRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => 'sometimes|required|string|max:255',
            'type' => 'sometimes|required|string|in:quran,reading,youtube,custom,hadith,sleep,adhkar,hifz',
            'schedule_type' => 'nullable|string|in:fixed_time,prayer_linked',
            'fixed_time' => 'nullable|string',
            'prayer_name' => 'nullable|string',
            'offset_minutes' => 'nullable|integer',
            'pre_alarm_minutes' => 'nullable|integer',
            'target_units' => 'nullable|integer|min:1',
            'unit_label' => 'nullable|string|max:50',
            'frequency' => 'nullable|string|in:daily,weekly,custom_days,every_other_day',
            'selected_days' => 'nullable|array',
            'selected_days.*' => 'integer|between:0,6',
            'duration_plan' => 'nullable|string',
            'media_link' => 'nullable|string|max:500',
            'current_page' => 'nullable|integer|min:1',
            'is_active' => 'nullable|boolean',
        ];
    }
}
