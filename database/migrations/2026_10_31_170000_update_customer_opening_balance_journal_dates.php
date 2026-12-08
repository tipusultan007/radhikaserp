<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use App\Models\Customer;
use App\Models\Journal;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // Update all customer opening balance journals to 20th May 2026
        DB::table('journals')
            ->where('reference_type', Customer::class)
            ->where('notes', 'Opening Balance')
            ->update([
                'date' => '2026-05-20'
            ]);
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        //
    }
};

