<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class UserCustomAudio extends Model
{
    use HasFactory;

    protected $table = 'user_custom_audios';

    protected $fillable = [
        'user_id',
        'category',
        'display_name',
        'file_path',
        'public_url',
    ];

    protected $hidden = [
        'file_path',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
