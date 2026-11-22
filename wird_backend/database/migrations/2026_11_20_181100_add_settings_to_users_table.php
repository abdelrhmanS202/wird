<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('locale')->default('ar')->after('is_super_admin');
            $table->string('theme_mode')->default('system')->after('locale');
            $table->boolean('notifications_enabled')->default(true)->after('theme_mode');
            $table->boolean('sound_enabled')->default(true)->after('notifications_enabled');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['locale', 'theme_mode', 'notifications_enabled', 'sound_enabled']);
        });
    }
};
