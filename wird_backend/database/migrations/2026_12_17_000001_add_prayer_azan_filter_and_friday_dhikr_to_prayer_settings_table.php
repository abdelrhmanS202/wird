<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (!Schema::hasColumn('prayer_settings', 'azan_enabled_prayers')) {
                $table->json('azan_enabled_prayers')->nullable()->after('azan_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'general_dhikr_friday_enabled')) {
                $table->boolean('general_dhikr_friday_enabled')->default(true)->after('general_dhikr_custom_sound_url');
            }
            if (!Schema::hasColumn('prayer_settings', 'general_dhikr_friday_thursday_night')) {
                $table->boolean('general_dhikr_friday_thursday_night')->default(true)->after('general_dhikr_friday_enabled');
            }
            if (!Schema::hasColumn('prayer_settings', 'general_dhikr_friday_interval_minutes')) {
                $table->unsignedSmallInteger('general_dhikr_friday_interval_minutes')->default(60)->after('general_dhikr_friday_thursday_night');
            }
            if (!Schema::hasColumn('prayer_settings', 'general_dhikr_friday_sound_id')) {
                $table->string('general_dhikr_friday_sound_id', 64)->default('yaaimsale')->after('general_dhikr_friday_interval_minutes');
            }
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            $columns = [
                'azan_enabled_prayers',
                'general_dhikr_friday_enabled',
                'general_dhikr_friday_thursday_night',
                'general_dhikr_friday_interval_minutes',
                'general_dhikr_friday_sound_id',
            ];
            $existing = array_filter($columns, fn (string $col) => Schema::hasColumn('prayer_settings', $col));
            if (!empty($existing)) {
                $table->dropColumn($existing);
            }
        });
    }
};
