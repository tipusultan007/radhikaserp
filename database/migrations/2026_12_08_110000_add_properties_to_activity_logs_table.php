<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * The LogsActivity trait writes activity_logs.properties, and existing databases
 * have that column, but no migration ever created it. This fills the gap for fresh
 * installs (and the test database) and does nothing where the column already exists.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasColumn('activity_logs', 'properties')) {
            Schema::table('activity_logs', function (Blueprint $table) {
                $table->json('properties')->nullable()->after('description');
            });
        }
    }

    public function down(): void
    {
        // Intentionally left in place: existing databases had this column before this migration.
    }
};
