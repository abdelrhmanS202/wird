<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (!Schema::hasColumn('prayer_settings', 'fajr_azan_voice')) {
                $table->string('fajr_azan_voice', 64)->nullable()->after('use_fajr_special_azan');
            }
            if (!Schema::hasColumn('prayer_settings', 'fajr_pre_prayer_sound')) {
                $table->string('fajr_pre_prayer_sound', 64)->default('fajr_dedicated')->after('fajr_azan_voice');
            }
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (Schema::hasColumn('prayer_settings', 'fajr_pre_prayer_sound')) {
                $table->dropColumn('fajr_pre_prayer_sound');
            }
            if (Schema::hasColumn('prayer_settings', 'fajr_azan_voice')) {
                $table->dropColumn('fajr_azan_voice');
            }
        });
    }
};
