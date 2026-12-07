<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('protection_events', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->onDelete('cascade');
            $table->date('event_date');
            $table->string('event_type', 50); // blocked_search, blocked_site, blocked_app, temptation_attempt
            $table->string('target', 255)->nullable(); // domain, keyword, or app name
            $table->string('category', 50)->nullable(); // research_site, keyword, app
            $table->boolean('was_blocked')->default(true);
            $table->timestamps();

            $table->index(['user_id', 'event_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('protection_events');
    }
};
