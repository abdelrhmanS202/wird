<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Wird;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database with a standard test user and complete suite of wirds.
     */
    public function run(): void
    {
        $user = User::firstOrCreate(
            ['email' => 'test@example.com'],
            [
                'name' => 'المستخدم المبارك',
                'password' => Hash::make('password'),
                'locale' => 'ar',
                'theme_mode' => 'system',
                'timezone' => 'Africa/Cairo',
                'notifications_enabled' => true,
                'sound_enabled' => true,
            ]
        );

        // Seed comprehensive wirds for test user if not already present
        if ($user->wirds()->count() === 0) {
            $user->wirds()->createMany([
                [
                    'title' => 'ورد القرآن الكريم (5 صفحات)',
                    'type' => 'quran',
                    'schedule_type' => 'fixed_time',
                    'fixed_time' => '07:00',
                    'target_units' => 5,
                    'unit_label' => 'صفحات',
                    'current_page' => 1,
                    'frequency' => 'daily',
                    'is_active' => true,
                ],
                [
                    'title' => 'أذكار الصباح والمساء',
                    'type' => 'adhkar',
                    'schedule_type' => 'prayer_linked',
                    'prayer_name' => 'الفجر',
                    'offset_minutes' => 20,
                    'target_units' => 1,
                    'unit_label' => 'جلسة ذكر',
                    'frequency' => 'daily',
                    'is_active' => true,
                ],
                [
                    'title' => 'رياض الصالحين',
                    'type' => 'hadith',
                    'schedule_type' => 'fixed_time',
                    'fixed_time' => '08:00',
                    'target_units' => 3,
                    'unit_label' => 'أحاديث',
                    'frequency' => 'daily',
                    'is_active' => true,
                ],
                [
                    'title' => 'ورد قراءة الكتب',
                    'type' => 'reading',
                    'schedule_type' => 'fixed_time',
                    'fixed_time' => '20:00',
                    'target_units' => 10,
                    'unit_label' => 'صفحات',
                    'frequency' => 'daily',
                    'is_active' => true,
                ],
                [
                    'title' => 'ورد النوم والسكينة',
                    'type' => 'sleep',
                    'schedule_type' => 'fixed_time',
                    'fixed_time' => '22:30',
                    'target_units' => 1,
                    'unit_label' => 'جلسة سكينة',
                    'frequency' => 'daily',
                    'is_active' => true,
                ],
            ]);
        }
    }
}
