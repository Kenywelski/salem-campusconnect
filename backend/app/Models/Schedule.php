<?php

namespace App\Models;

use Database\Factories\ScheduleFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Schedule extends Model
{
    /** @use HasFactory<ScheduleFactory> */
    use HasFactory;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'user_id',
        'subject_code',
        'subject_name',
        'instructor',
        'day',
        'time_start',
        'time_end',
        'room',
        'units',
        'semester',
        'school_year',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function scopeCurrentSemester(Builder $query): Builder
    {
        return $query
            ->where('school_year', '2025-2026')
            ->where('semester', '1st');
    }

    public function scopeForDay(Builder $query, string $day): Builder
    {
        return $query->where('day', $day);
    }
}
