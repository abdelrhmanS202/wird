<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('hifz_plans', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('title')->nullable();
            $table->unsignedSmallInteger('surah_number')->default(1);
            $table->string('surah_name')->default('الفاتحة');
            $table->unsignedSmallInteger('start_ayah')->default(1);
            $table->unsignedSmallInteger('end_ayah')->default(7);
            $table->unsignedSmallInteger('target_repeats')->default(5);
            $table->unsignedSmallInteger('completed_repeats')->default(0);
            $table->string('selected_sheikh_id')->default('minshawy');
            $table->boolean('echo_pause_enabled')->default(true);
            $table->unsignedSmallInteger('echo_pause_seconds')->default(3);
            $table->string('status')->default('in_progress'); // in_progress, completed, needs_review
            $table->unsignedTinyInteger('mastery_score')->default(0); // 0 to 100
            $table->boolean('is_active')->default(true);
            $table->timestamp('last_practiced_at')->nullable();
            $table->timestamp('next_review_at')->nullable();
            $table->timestamps();
        });

        Schema::create('hifz_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('hifz_plan_id')->constrained('hifz_plans')->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('session_type')->default('sheikh_listening'); // sheikh_listening, echo_repetition, self_test
            $table->unsignedSmallInteger('repetitions_completed')->default(1);
            $table->unsignedInteger('duration_seconds')->default(0);
            $table->unsignedTinyInteger('test_score')->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('hifz_sessions');
        Schema::dropIfExists('hifz_plans');
    }
};
