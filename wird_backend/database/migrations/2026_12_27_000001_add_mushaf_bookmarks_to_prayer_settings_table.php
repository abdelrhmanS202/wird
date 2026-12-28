<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (!Schema::hasColumn('prayer_settings', 'mushaf_bookmarks')) {
                $table->json('mushaf_bookmarks')->nullable()->after('mushaf_bookmark_page');
            }
        });
    }

    public function down(): void
    {
        Schema::table('prayer_settings', function (Blueprint $table) {
            if (Schema::hasColumn('prayer_settings', 'mushaf_bookmarks')) {
                $table->dropColumn('mushaf_bookmarks');
            }
        });
    }
};
