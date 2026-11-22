<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('protection_settings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->onDelete('cascade');
            $table->boolean('is_web_protection_enabled')->default(true);
            $table->boolean('is_app_protection_enabled')->default(true);
            $table->boolean('is_keyword_filtering_enabled')->default(true);
            $table->boolean('block_social_during_prayer')->default(true);
            $table->unsignedInteger('prayer_block_duration_minutes')->default(30);
            $table->boolean('block_social_during_wird')->default(true);
            $table->unsignedInteger('social_reminder_interval_minutes')->default(15);
            $table->string('preferred_dns_provider')->default('cloudflare_family');
            $table->unsignedInteger('block_duration_minutes')->default(0);
            $table->json('temptation_apps')->nullable();
            $table->json('custom_websites')->nullable();
            $table->json('custom_keywords')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('protection_settings');
    }
};
