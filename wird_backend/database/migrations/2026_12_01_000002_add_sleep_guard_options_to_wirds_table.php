<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('wirds', function (Blueprint $table) {
            if (!Schema::hasColumn('wirds', 'sleep_guard_mode')) {
                $table->string('sleep_guard_mode', 30)->default('auto_block')->after('pre_alarm_minutes');
            }
            if (!Schema::hasColumn('wirds', 'sleep_snooze_minutes')) {
                $table->unsignedSmallInteger('sleep_snooze_minutes')->default(10)->after('sleep_guard_mode');
            }
        });
    }

    public function down(): void
    {
        Schema::table('wirds', function (Blueprint $table) {
            if (Schema::hasColumn('wirds', 'sleep_snooze_minutes')) {
                $table->dropColumn('sleep_snooze_minutes');
            }
            if (Schema::hasColumn('wirds', 'sleep_guard_mode')) {
                $table->dropColumn('sleep_guard_mode');
            }
        });
    }
};
