<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Update Khatmahs: add is_active column and composite indexes
        Schema::table('khatmahs', function (Blueprint $table) {
            if (!Schema::hasColumn('khatmahs', 'is_active')) {
                $table->boolean('is_active')->default(true)->after('is_completed');
            }
            $table->index(['user_id', 'is_active'], 'khatmahs_user_active_idx');
            $table->index(['user_id', 'is_completed'], 'khatmahs_user_completed_idx');
        });

        // 2. Update Wirds: add composite indexes
        Schema::table('wirds', function (Blueprint $table) {
            $table->index(['user_id', 'is_active'], 'wirds_user_active_idx');
            $table->index(['user_id', 'type'], 'wirds_user_type_idx');
        });

        // 3. Update Wird Logs: critical performance indexes for fast dashboard lookups
        Schema::table('wird_logs', function (Blueprint $table) {
            $table->index(['user_id', 'log_date'], 'wird_logs_user_date_idx');
            $table->index(['wird_id', 'log_date'], 'wird_logs_wird_date_idx');
            $table->index(['khatmah_id', 'log_date'], 'wird_logs_khatmah_date_idx');
        });

        // 4. Update Hifz Plans: active and status indexes
        Schema::table('hifz_plans', function (Blueprint $table) {
            $table->index(['user_id', 'is_active'], 'hifz_plans_user_active_idx');
            $table->index(['user_id', 'status'], 'hifz_plans_user_status_idx');
        });

        // 5. Update Hifz Sessions: lookup indexes
        Schema::table('hifz_sessions', function (Blueprint $table) {
            $table->index(['user_id'], 'hifz_sessions_user_idx');
            $table->index(['hifz_plan_id'], 'hifz_sessions_plan_idx');
        });
    }

    public function down(): void
    {
        Schema::table('hifz_sessions', function (Blueprint $table) {
            $table->dropIndex('hifz_sessions_user_idx');
            $table->dropIndex('hifz_sessions_plan_idx');
        });

        Schema::table('hifz_plans', function (Blueprint $table) {
            $table->dropIndex('hifz_plans_user_active_idx');
            $table->dropIndex('hifz_plans_user_status_idx');
        });

        Schema::table('wird_logs', function (Blueprint $table) {
            $table->dropIndex('wird_logs_user_date_idx');
            $table->dropIndex('wird_logs_wird_date_idx');
            $table->dropIndex('wird_logs_khatmah_date_idx');
        });

        Schema::table('wirds', function (Blueprint $table) {
            $table->dropIndex('wirds_user_active_idx');
            $table->dropIndex('wirds_user_type_idx');
        });

        Schema::table('khatmahs', function (Blueprint $table) {
            $table->dropIndex('khatmahs_user_active_idx');
            $table->dropIndex('khatmahs_user_completed_idx');
            if (Schema::hasColumn('khatmahs', 'is_active')) {
                $table->dropColumn('is_active');
            }
        });
    }
};
