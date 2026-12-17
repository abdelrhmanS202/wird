<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (!Schema::hasColumn('prayer_settings', 'hadith_treasures_daily_enabled')) {
                $table->boolean('hadith_treasures_daily_enabled')->default(true)->after('wird_overdue_reminder_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'hadith_treasures_sunrise_sunset_enabled')) {
                $table->boolean('hadith_treasures_sunrise_sunset_enabled')->default(true)->after('hadith_treasures_daily_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'hadith_treasures_daily_time')) {
                $table->string('hadith_treasures_daily_time', 8)->default('15:30')->after('hadith_treasures_sunrise_sunset_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'hadith_treasures_selected_ids')) {
                $table->json('hadith_treasures_selected_ids')->nullable()->after('hadith_treasures_daily_time');
            }
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            $columns = [
                'hadith_treasures_daily_enabled',
                'hadith_treasures_sunrise_sunset_enabled',
                'hadith_treasures_daily_time',
                'hadith_treasures_selected_ids',
            ];
            $existing = array_filter($columns, fn (string $col) => Schema::hasColumn('prayer_settings', $col));
            if (!empty($existing)) {
                $table->dropColumn($existing);
            }
        });
    }
};
