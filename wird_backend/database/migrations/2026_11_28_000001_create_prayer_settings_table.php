<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('prayer_settings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->onDelete('cascade');
            $table->string('azan_voice', 64)->default('makkah');
            $table->string('pre_prayer_sound', 64)->default('takbeer_gentle');
            $table->string('custom_azan_name', 255)->nullable();
            $table->string('custom_azan_url', 500)->nullable();
            $table->string('custom_pre_sound_name', 255)->nullable();
            $table->string('custom_pre_sound_url', 500)->nullable();
            $table->boolean('azan_enabled')->default(true);
            $table->boolean('pre_alert_enabled')->default(true);
            $table->unsignedInteger('pre_alert_minutes')->default(15);
            $table->boolean('ring_on_silent')->default(true);
            $table->boolean('flip_to_silence')->default(true);
            $table->boolean('use_fajr_special_azan')->default(true);
            $table->string('city', 120)->default('العاشر من رمضان');
            $table->string('country', 120)->default('مصر');
            $table->unsignedInteger('calculation_method')->default(5);
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->boolean('use_gps')->default(false);
            $table->string('full_address', 500)->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('prayer_settings');
    }
};
