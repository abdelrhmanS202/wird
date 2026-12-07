<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            $table->boolean('general_dhikr_enabled')->default(false)->after('full_address');
            $table->unsignedSmallInteger('general_dhikr_interval_minutes')->default(60)->after('general_dhikr_enabled');
            $table->string('general_dhikr_phrase_mode', 32)->default('auto')->after('general_dhikr_interval_minutes');
            $table->string('general_dhikr_quiet_start', 8)->nullable()->default('23:00')->after('general_dhikr_phrase_mode');
            $table->string('general_dhikr_quiet_end', 8)->nullable()->default('05:00')->after('general_dhikr_quiet_start');
            $table->string('general_dhikr_sound_id', 64)->nullable()->default('soft_chime')->after('general_dhikr_quiet_end');
            $table->string('general_dhikr_custom_sound_name', 255)->nullable()->after('general_dhikr_sound_id');
            $table->string('general_dhikr_custom_sound_url', 500)->nullable()->after('general_dhikr_custom_sound_name');
            $table->string('wird_custom_sound_name', 255)->nullable()->after('general_dhikr_custom_sound_url');
            $table->string('wird_custom_sound_url', 500)->nullable()->after('wird_custom_sound_name');
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            $table->dropColumn([
                'general_dhikr_enabled',
                'general_dhikr_interval_minutes',
                'general_dhikr_phrase_mode',
                'general_dhikr_quiet_start',
                'general_dhikr_quiet_end',
                'general_dhikr_sound_id',
                'general_dhikr_custom_sound_name',
                'general_dhikr_custom_sound_url',
                'wird_custom_sound_name',
                'wird_custom_sound_url',
            ]);
        });
    }
};
