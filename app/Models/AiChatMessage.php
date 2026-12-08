<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class AiChatMessage extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'role',
        'message',
        'actions_taken',
    ];

    protected $casts = [
        'actions_taken' => 'array',
    ];

    /**
     * User who participated in the conversation.
     */
    public function user()
    {
        return $this->belongsTo(User::class);
    }
}

