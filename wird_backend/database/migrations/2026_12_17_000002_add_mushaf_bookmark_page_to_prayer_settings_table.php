<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (!Schema::hasColumn('prayer_settings', 'mushaf_bookmark_page')) {
                $table->unsignedSmallInteger('mushaf_bookmark_page')->nullable()->after('wird_custom_sound_url');
            }
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (Schema::hasColumn('prayer_settings', 'mushaf_bookmark_page')) {
                $table->dropColumn('mushaf_bookmark_page');
            }
        });
    }
};
