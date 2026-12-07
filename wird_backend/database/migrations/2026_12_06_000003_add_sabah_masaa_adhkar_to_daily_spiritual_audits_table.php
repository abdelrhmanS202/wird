<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('daily_spiritual_audits', function (Blueprint $table) {
            $table->boolean('sabah_adhkar_completed')->default(false)->after('dhikr_completed');
            $table->boolean('masaa_adhkar_completed')->default(false)->after('sabah_adhkar_completed');
        });
    }

    public function down(): void
    {
        Schema::table('daily_spiritual_audits', function (Blueprint $table) {
            $table->dropColumn(['sabah_adhkar_completed', 'masaa_adhkar_completed']);
        });
    }
};
