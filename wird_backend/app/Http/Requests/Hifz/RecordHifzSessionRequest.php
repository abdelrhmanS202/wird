<?php

namespace App\Http\Requests\Hifz;

use Illuminate\Foundation\Http\FormRequest;

class RecordHifzSessionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'hifz_plan_id' => 'required|integer',
            'session_type' => 'required|string|in:sheikh_listening,echo_repetition,self_test',
            'repetitions_completed' => 'nullable|integer|min:1',
            'duration_seconds' => 'nullable|integer|min:0',
            'test_score' => 'nullable|integer|min:0|max:100',
        ];
    }
}
