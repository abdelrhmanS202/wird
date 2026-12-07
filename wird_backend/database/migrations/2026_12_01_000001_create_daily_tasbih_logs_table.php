<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('daily_tasbih_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->date('log_date');
            $table->unsignedInteger('count')->default(0);
            $table->unsignedInteger('target_count')->default(500);
            $table->string('source', 30)->default('app');
            $table->boolean('milestone_500_reached')->default(false);
            $table->timestamps();

            $table->unique(['user_id', 'log_date'], 'user_tasbih_date_unique');
            $table->index(['user_id', 'log_date'], 'user_tasbih_date_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('daily_tasbih_logs');
    }
};
