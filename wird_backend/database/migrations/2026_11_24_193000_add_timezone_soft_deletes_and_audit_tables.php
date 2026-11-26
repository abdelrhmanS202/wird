<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Add timezone to users table
        Schema::table('users', function (Blueprint $table) {
            if (!Schema::hasColumn('users', 'timezone')) {
                $table->string('timezone')->default('Africa/Cairo')->after('locale');
            }
        });

        // 2. Add SoftDeletes to khatmahs, wirds, and hifz_plans
        Schema::table('khatmahs', function (Blueprint $table) {
            if (!Schema::hasColumn('khatmahs', 'deleted_at')) {
                $table->softDeletes();
            }
        });

        Schema::table('wirds', function (Blueprint $table) {
            if (!Schema::hasColumn('wirds', 'deleted_at')) {
                $table->softDeletes();
            }
        });

        Schema::table('hifz_plans', function (Blueprint $table) {
            if (!Schema::hasColumn('hifz_plans', 'deleted_at')) {
                $table->softDeletes();
            }
        });

        // 3. Create daily_spiritual_audits table (محاسبة النفس اليومية)
        Schema::create('daily_spiritual_audits', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->date('audit_date');
            $table->boolean('prayers_completed')->default(false);
            $table->boolean('wird_completed')->default(false);
            $table->boolean('dhikr_completed')->default(false);
            $table->boolean('gaze_completed')->default(false);
            $table->boolean('witr_completed')->default(false);
            $table->string('wird_completion_source')->nullable(); // e.g. physical_mushaf_pledge, khatmah, daily_wird, manual_audit
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'audit_date'], 'user_audit_date_unique');
            $table->index(['user_id', 'audit_date'], 'user_audit_date_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('daily_spiritual_audits');

        Schema::table('hifz_plans', function (Blueprint $table) {
            if (Schema::hasColumn('hifz_plans', 'deleted_at')) {
                $table->dropSoftDeletes();
            }
        });

        Schema::table('wirds', function (Blueprint $table) {
            if (Schema::hasColumn('wirds', 'deleted_at')) {
                $table->dropSoftDeletes();
            }
        });

        Schema::table('khatmahs', function (Blueprint $table) {
            if (Schema::hasColumn('khatmahs', 'deleted_at')) {
                $table->dropSoftDeletes();
            }
        });

        Schema::table('users', function (Blueprint $table) {
            if (Schema::hasColumn('users', 'timezone')) {
                $table->dropColumn('timezone');
            }
        });
    }
};
