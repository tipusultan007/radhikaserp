<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use RuntimeException;

abstract class TestCase extends BaseTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        // Safety net: tests wipe the database, so never run them against a real one.
        $database = config('database.connections.' . config('database.default') . '.database');
        if (!str_ends_with((string) $database, '_test')) {
            throw new RuntimeException("Refusing to run tests against database '{$database}'. Tests must use a *_test database (see phpunit.xml).");
        }
    }
}
