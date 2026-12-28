<?php

namespace App\Models;

use Carbon\Carbon;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable([
    'name',
    'email',
    'password',
    'locale',
    'theme_mode',
    'timezone',
    'notifications_enabled',
    'sound_enabled',
])]
#[Hidden(['password', 'remember_token', 'google_sub'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'is_super_admin' => 'boolean',
            'notifications_enabled' => 'boolean',
            'sound_enabled' => 'boolean',
        ];
    }

    public function khatmahs()
    {
        return $this->hasMany(Khatmah::class);
    }

    public function wirds()
    {
        return $this->hasMany(Wird::class);
    }

    public function wirdLogs()
    {
        return $this->hasMany(WirdLog::class);
    }

    public function hifzPlans()
    {
        return $this->hasMany(HifzPlan::class);
    }

    public function hifzSessions()
    {
        return $this->hasMany(HifzSession::class);
    }

    public function protectionSetting()
    {
        return $this->hasOne(ProtectionSetting::class);
    }

    public function prayerSetting()
    {
        return $this->hasOne(PrayerSetting::class);
    }

    public function spiritualAudits()
    {
        return $this->hasMany(DailySpiritualAudit::class);
    }

    public function tasbihLogs()
    {
        return $this->hasMany(DailyTasbihLog::class);
    }

    public function customAudios()
    {
        return $this->hasMany(UserCustomAudio::class);
    }

    public function protectionEvents()
    {
        return $this->hasMany(ProtectionEvent::class);
    }

    public function userToday(): Carbon
    {
        $tz = $this->timezone ?: config('app.timezone', 'Africa/Cairo');
        try {
            return Carbon::now($tz);
        } catch (\Throwable $e) {
            return Carbon::now('Africa/Cairo');
        }
    }

    public function userDateString(): string
    {
        return $this->userToday()->toDateString();
    }

    public function parseUserDate(?string $raw): string
    {
        $today = $this->userDateString();
        if ($raw === null || trim($raw) === '') {
            return $today;
        }
        $trimmed = trim($raw);
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $trimmed)) {
            return $trimmed;
        }
        $tz = $this->timezone ?: config('app.timezone', 'Africa/Cairo');
        try {
            return Carbon::parse($trimmed)->setTimezone($tz)->toDateString();
        } catch (\Throwable) {
            return $today;
        }
    }

    public function isSuperAdmin(): bool
    {
        return (bool) $this->is_super_admin;
    }
}
