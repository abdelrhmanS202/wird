<?php

namespace App\Http\Requests\Hifz;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class StoreHifzPlanRequest extends FormRequest
{
    private const SURAH_AYAH_COUNTS = [
        1 => 7, 2 => 286, 3 => 200, 4 => 176, 5 => 120, 6 => 165, 7 => 206, 8 => 75, 9 => 129, 10 => 109,
        11 => 123, 12 => 111, 13 => 43, 14 => 52, 15 => 99, 16 => 128, 17 => 111, 18 => 110, 19 => 98, 20 => 135,
        21 => 112, 22 => 78, 23 => 118, 24 => 64, 25 => 77, 26 => 227, 27 => 93, 28 => 88, 29 => 69, 30 => 60,
        31 => 34, 32 => 30, 33 => 73, 34 => 54, 35 => 45, 36 => 83, 37 => 182, 38 => 88, 39 => 75, 40 => 85,
        41 => 54, 42 => 53, 43 => 89, 44 => 59, 45 => 37, 46 => 35, 47 => 38, 48 => 29, 49 => 18, 50 => 45,
        51 => 60, 52 => 49, 53 => 62, 54 => 55, 55 => 78, 56 => 96, 57 => 29, 58 => 22, 59 => 24, 60 => 13,
        61 => 14, 62 => 11, 63 => 11, 64 => 18, 65 => 12, 66 => 12, 67 => 30, 68 => 52, 69 => 52, 70 => 44,
        71 => 28, 72 => 28, 73 => 20, 74 => 56, 75 => 40, 76 => 31, 77 => 50, 78 => 40, 79 => 46, 80 => 42,
        81 => 29, 82 => 19, 83 => 36, 84 => 25, 85 => 22, 86 => 17, 87 => 19, 88 => 26, 89 => 30, 90 => 20,
        91 => 15, 92 => 21, 93 => 11, 94 => 8, 95 => 8, 96 => 19, 97 => 5, 98 => 8, 99 => 8, 100 => 11,
        101 => 11, 102 => 8, 103 => 3, 104 => 9, 105 => 5, 106 => 4, 107 => 7, 108 => 3, 109 => 6, 110 => 3,
        111 => 5, 112 => 4, 113 => 5, 114 => 6,
    ];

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
            'start_ayah' => 'required|integer|min:1|max:286',
            'end_ayah' => 'required|integer|min:1|max:286|gte:start_ayah',
            'target_repeats' => 'nullable|integer|min:1|max:100',
            'selected_sheikh_id' => 'nullable|string|max:50',
            'echo_pause_enabled' => 'nullable|boolean',
            'echo_pause_seconds' => 'nullable|integer|min:0|max:30',
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $v): void {
            $surah = (int) $this->input('surah_number');
            $maxAyahs = self::SURAH_AYAH_COUNTS[$surah] ?? null;
            if ($maxAyahs === null) {
                return;
            }
            if ((int) $this->input('start_ayah') > $maxAyahs) {
                $v->errors()->add('start_ayah', "آية البداية تتجاوز عدد آيات السورة ({$maxAyahs}).");
            }
            if ((int) $this->input('end_ayah') > $maxAyahs) {
                $v->errors()->add('end_ayah', "آية النهاية تتجاوز عدد آيات السورة ({$maxAyahs}).");
            }
        });
    }
}
