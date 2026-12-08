<?php

namespace App\Console\Commands;

use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use App\Models\Customer;
use App\Models\ChartOfAccount;
use App\Models\Journal;
use App\Models\Sale;

#[Signature('customers:recalculate-balances')]
#[Description('Recalculate balances for all customers')]
class RecalculateCustomerBalances extends Command
{
    /**
     * Execute the console command.
     */
    public function handle()
    {
        $customers = Customer::all();
        $count = $customers->count();

        $this->info("Found {$count} customers. Starting recalculation...");
        
        $bar = $this->output->createProgressBar($count);
        $bar->start();

        foreach ($customers as $customer) {
            $this->recalculateBalances($customer);
            $bar->advance();
        }

        $bar->finish();
        $this->newLine();
        $this->info('All customer balances recalculated successfully!');
    }

    private function recalculateBalances(Customer $customer)
    {
        // Single source of truth for customer balances.
        $customer->recalculateBalances();
    }
}
