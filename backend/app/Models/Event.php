<?php

namespace App\Models;

use Database\Factories\EventFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Event extends Model
{
    /** @use HasFactory<EventFactory> */
    use HasFactory;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'user_id',
        'title',
        'description',
        'location',
        'event_date',
        'time_start',
        'time_end',
        'capacity',
        'category',
        'status',
        'is_free',
        'contact_email',
        'registration_deadline',
    ];

    /**
     * @var list<string>
     */
    protected $appends = [
        'date',
        'rsvp_count',
        'seats_available',
        'is_full',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'event_date' => 'date',
            'registration_deadline' => 'date',
            'capacity' => 'integer',
            'is_free' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function organizer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function rsvps(): HasMany
    {
        return $this->hasMany(EventRsvp::class);
    }

    public function attendees(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'event_rsvps')
            ->withPivot('status', 'rsvp_at');
    }

    public function scopeByCategory(Builder $query, string $category): Builder
    {
        return $query->where('category', $category);
    }

    public function scopeFree(Builder $query): Builder
    {
        return $query->where('is_free', true);
    }

    /**
     * @return Attribute<string|null, never>
     */
    protected function date(): Attribute
    {
        return Attribute::get(function (): ?string {
            return $this->event_date?->toDateString();
        });
    }

    /**
     * @return Attribute<int, never>
     */
    protected function rsvpCount(): Attribute
    {
        return Attribute::get(function (): int {
            if (array_key_exists('rsvp_count', $this->attributes)) {
                return (int) $this->attributes['rsvp_count'];
            }

            return $this->rsvps()
                ->where('status', 'confirmed')
                ->count();
        });
    }

    /**
     * @return Attribute<int, never>
     */
    protected function seatsAvailable(): Attribute
    {
        return Attribute::get(function (): int {
            return max(0, (int) $this->capacity - $this->rsvp_count);
        });
    }

    /**
     * @return Attribute<bool, never>
     */
    protected function isFull(): Attribute
    {
        return Attribute::get(function (): bool {
            return $this->seats_available <= 0;
        });
    }
}
