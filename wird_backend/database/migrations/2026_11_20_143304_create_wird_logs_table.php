<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('wird_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('wird_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('khatmah_id')->nullable()->constrained()->nullOnDelete();
            $table->date('log_date');
            $table->integer('from_page')->nullable();
            $table->integer('to_page')->nullable();
            $table->integer('actual_units')->default(0);
            $table->integer('bonus_units')->default(0);
            $table->string('reading_mode')->default('in_app'); // in_app, physical_mushaf
            $table->text('notes')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('wird_logs');
    }
};
