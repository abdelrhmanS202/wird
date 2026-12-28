<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('daily_spiritual_audits', function (Blueprint $table) {
            if (!Schema::hasColumn('daily_spiritual_audits', 'sunnah_completed')) {
                $table->boolean('sunnah_completed')->default(false)->after('prayers_completed');
            }
            if (!Schema::hasColumn('daily_spiritual_audits', 'charity_completed')) {
                $table->boolean('charity_completed')->default(false)->after('gaze_completed');
            }
            if (!Schema::hasColumn('daily_spiritual_audits', 'family_completed')) {
                $table->boolean('family_completed')->default(false)->after('charity_completed');
            }
            if (!Schema::hasColumn('daily_spiritual_audits', 'forgiveness_completed')) {
                $table->boolean('forgiveness_completed')->default(false)->after('witr_completed');
            }
        });

        Schema::table('wirds', function (Blueprint $table) {
            $table->string('media_link', 500)->nullable()->change();
        });

        Schema::table('protection_events', function (Blueprint $table) {
            if (!Schema::hasColumn('protection_events', 'client_event_id')) {
                $table->string('client_event_id', 64)->nullable()->after('was_blocked');
                $table->unique(['user_id', 'client_event_id'], 'protection_events_user_client_event_unique');
            }
        });

        try {
            Schema::table('hifz_sessions', function (Blueprint $table) {
                $table->dropIndex('hifz_sessions_user_idx');
            });
        } catch (\Throwable) {
            // Index may already be absent
        }

        try {
            Schema::table('hifz_sessions', function (Blueprint $table) {
                $table->dropIndex('hifz_sessions_plan_idx');
            });
        } catch (\Throwable) {
            // Index may already be absent
        }
    }

    public function down(): void
    {
        try {
            Schema::table('hifz_sessions', function (Blueprint $table) {
                $table->index(['user_id'], 'hifz_sessions_user_idx');
                $table->index(['hifz_plan_id'], 'hifz_sessions_plan_idx');
            });
        } catch (\Throwable) {
            // Ignore if already exists
        }

        Schema::table('protection_events', function (Blueprint $table) {
            if (Schema::hasColumn('protection_events', 'client_event_id')) {
                try {
                    $table->dropUnique('protection_events_user_client_event_unique');
                } catch (\Throwable) {
                    // Ignore if absent
                }
                $table->dropColumn('client_event_id');
            }
        });

        Schema::table('wirds', function (Blueprint $table) {
            $table->string('media_link', 255)->nullable()->change();
        });

        Schema::table('daily_spiritual_audits', function (Blueprint $table) {
            $cols = array_filter(
                ['sunnah_completed', 'charity_completed', 'family_completed', 'forgiveness_completed'],
                fn (string $col) => Schema::hasColumn('daily_spiritual_audits', $col)
            );
            if (!empty($cols)) {
                $table->dropColumn($cols);
            }
        });
    }
};
