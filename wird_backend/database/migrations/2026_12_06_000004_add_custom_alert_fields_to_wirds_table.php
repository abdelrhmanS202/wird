<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('wirds', function (Blueprint $table) {
            $table->boolean('block_social_media')->default(false)->after('sleep_snooze_minutes');
            $table->unsignedInteger('block_before_minutes')->default(0)->after('block_social_media');
            $table->string('alert_sound_raw', 80)->nullable()->after('block_before_minutes');
            $table->string('alert_ring_mode', 30)->default('app_sound')->after('alert_sound_raw');
            $table->boolean('ring_on_silent')->default(true)->after('alert_ring_mode');
            $table->boolean('boost_volume')->default(false)->after('ring_on_silent');
            $table->string('custom_sound_name', 150)->nullable()->after('boost_volume');
        });
    }

    public function down(): void
    {
        Schema::table('wirds', function (Blueprint $table) {
            $table->dropColumn([
                'block_social_media',
                'block_before_minutes',
                'alert_sound_raw',
                'alert_ring_mode',
                'ring_on_silent',
                'boost_volume',
                'custom_sound_name',
            ]);
        });
    }
};
