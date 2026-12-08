<?php

namespace App\Exceptions;

use RuntimeException;

/**
 * Thrown by SaleService when a sale would push a customer over their credit limit.
 * $check holds the details returned by Customer::checkCreditLimit().
 */
class CreditLimitExceededException extends RuntimeException
{
    public function __construct(public readonly array $check)
    {
        parent::__construct($check['reason'] ?? 'Credit limit exceeded.');
    }
}
