<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Drop redundant non-unique indexes already covered by identical unique indexes
        Schema::table('daily_spiritual_audits', function (Blueprint $table) {
            try {
                $table->dropIndex('user_audit_date_idx');
            } catch (\Throwable) {
                // Index may already be absent on some environments
            }
        });

        Schema::table('daily_tasbih_logs', function (Blueprint $table) {
            try {
                $table->dropIndex('user_tasbih_date_idx');
            } catch (\Throwable) {
                // Index may already be absent on some environments
            }
        });

        // 2. Add missing composite indexes for high-frequency user-scoped queries
        Schema::table('wird_logs', function (Blueprint $table) {
            $table->index(['user_id', 'wird_id', 'log_date'], 'wird_logs_user_wird_date_idx');
            $table->index(['user_id', 'khatmah_id', 'log_date'], 'wird_logs_user_khatmah_date_idx');
        });

        Schema::table('hifz_sessions', function (Blueprint $table) {
            $table->index(['user_id', 'hifz_plan_id', 'id'], 'hifz_sessions_user_plan_id_idx');
        });

        Schema::table('user_custom_audios', function (Blueprint $table) {
            $table->index(['user_id', 'created_at'], 'user_custom_audios_user_created_idx');
        });
    }

    public function down(): void
    {
        Schema::table('user_custom_audios', function (Blueprint $table) {
            $table->dropIndex('user_custom_audios_user_created_idx');
        });

        Schema::table('hifz_sessions', function (Blueprint $table) {
            $table->dropIndex('hifz_sessions_user_plan_id_idx');
        });

        Schema::table('wird_logs', function (Blueprint $table) {
            $table->dropIndex('wird_logs_user_wird_date_idx');
            $table->dropIndex('wird_logs_user_khatmah_date_idx');
        });

        Schema::table('daily_tasbih_logs', function (Blueprint $table) {
            $table->index(['user_id', 'log_date'], 'user_tasbih_date_idx');
        });

        Schema::table('daily_spiritual_audits', function (Blueprint $table) {
            $table->index(['user_id', 'audit_date'], 'user_audit_date_idx');
        });
    }
};
