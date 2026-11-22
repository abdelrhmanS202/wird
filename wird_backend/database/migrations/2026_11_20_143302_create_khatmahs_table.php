<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('khatmahs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->integer('target_days')->default(30);
            $table->integer('start_page')->default(1);
            $table->integer('current_page')->default(1);
            $table->integer('daily_target_pages')->default(20);
            $table->date('start_date');
            $table->date('expected_end_date');
            $table->boolean('is_completed')->default(false);
            $table->integer('bonus_pages')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('khatmahs');
    }
};
