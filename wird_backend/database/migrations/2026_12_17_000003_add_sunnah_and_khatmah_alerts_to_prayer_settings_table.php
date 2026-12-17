<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (!Schema::hasColumn('prayer_settings', 'sunnah_monday_thursday_enabled')) {
                $table->boolean('sunnah_monday_thursday_enabled')->default(true)->after('mushaf_bookmark_page');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_white_days_enabled')) {
                $table->boolean('sunnah_white_days_enabled')->default(true)->after('sunnah_monday_thursday_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_friday_eve_enabled')) {
                $table->boolean('sunnah_friday_eve_enabled')->default(true)->after('sunnah_white_days_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_suhoor_enabled')) {
                $table->boolean('sunnah_suhoor_enabled')->default(true)->after('sunnah_friday_eve_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_suhoor_minutes_before_fajr')) {
                $table->unsignedSmallInteger('sunnah_suhoor_minutes_before_fajr')->default(45)->after('sunnah_suhoor_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_evening_reminder_time')) {
                $table->string('sunnah_evening_reminder_time', 8)->default('21:00')->after('sunnah_suhoor_minutes_before_fajr');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_kahf_friday_enabled')) {
                $table->boolean('sunnah_kahf_friday_enabled')->default(true)->after('sunnah_evening_reminder_time');
            }
            if (!Schema::hasColumn('prayer_settings', 'sunnah_arafah_ashura_enabled')) {
                $table->boolean('sunnah_arafah_ashura_enabled')->default(true)->after('sunnah_kahf_friday_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'khatmah_daily_reminder_enabled')) {
                $table->boolean('khatmah_daily_reminder_enabled')->default(true)->after('sunnah_arafah_ashura_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'wird_overdue_reminder_enabled')) {
                $table->boolean('wird_overdue_reminder_enabled')->default(true)->after('khatmah_daily_reminder_enabled');
            }
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            $columns = [
                'sunnah_monday_thursday_enabled',
                'sunnah_white_days_enabled',
                'sunnah_friday_eve_enabled',
                'sunnah_suhoor_enabled',
                'sunnah_suhoor_minutes_before_fajr',
                'sunnah_evening_reminder_time',
                'sunnah_kahf_friday_enabled',
                'sunnah_arafah_ashura_enabled',
                'khatmah_daily_reminder_enabled',
                'wird_overdue_reminder_enabled',
            ];
            $existing = array_filter($columns, fn (string $col) => Schema::hasColumn('prayer_settings', $col));
            if (!empty($existing)) {
                $table->dropColumn($existing);
            }
        });
    }
};
