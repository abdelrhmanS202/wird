<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('wirds', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('title');
            $table->string('type'); // quran, reading, youtube, custom, hadith
            $table->string('schedule_type')->default('fixed_time'); // fixed_time, prayer_linked
            $table->time('fixed_time')->nullable();
            $table->string('prayer_name')->nullable(); // fajr, dhuhr, asr, maghrib, isha
            $table->integer('offset_minutes')->default(0);
            $table->integer('pre_alarm_minutes')->default(10); // 10 minutes warm up
            $table->integer('target_units')->default(1);
            $table->string('unit_label')->default('صفحة'); // صفحة, فيديو, دقيقة
            $table->string('frequency')->default('daily'); // daily, every_other_day, weekly, custom_days
            $table->json('selected_days')->nullable(); // e.g. [0, 1, 3] for Sun, Mon, Wed
            $table->string('duration_plan')->default('lifetime'); // week, month, three_months, lifetime
            $table->string('media_link')->nullable(); // YouTube or audio link
            $table->integer('current_page')->default(1); // For Quran wird progress
            $table->boolean('pending_physical_pledge')->default(false);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('wirds');
    }
};
