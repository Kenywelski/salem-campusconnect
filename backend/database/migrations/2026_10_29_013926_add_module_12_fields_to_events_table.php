<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('events', function (Blueprint $table) {
            $table->string('status', 20)->default('upcoming')->after('category');
            $table->boolean('is_free')->default(true)->after('status');
            $table->string('contact_email')->nullable()->after('is_free');
            $table->date('registration_deadline')->nullable()->after('contact_email');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('events', function (Blueprint $table) {
            $table->dropColumn(['status', 'is_free', 'contact_email', 'registration_deadline']);
        });
    }
};
