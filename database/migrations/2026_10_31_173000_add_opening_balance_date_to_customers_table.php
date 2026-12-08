<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;
use App\Models\Customer;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('customers', function (Blueprint $table) {
            $table->date('opening_balance_date')->nullable()->after('opening_balance');
        });

        // Backfill opening_balance_date from existing opening balance journals
        $journals = DB::table('journals')
            ->where('reference_type', Customer::class)
            ->where('notes', 'Opening Balance')
            ->get();

        foreach ($journals as $journal) {
            DB::table('customers')
                ->where('id', $journal->reference_id)
                ->update(['opening_balance_date' => $journal->date]);
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('customers', function (Blueprint $table) {
            $table->dropColumn('opening_balance_date');
        });
    }
};

