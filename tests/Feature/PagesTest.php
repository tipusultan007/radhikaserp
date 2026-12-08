<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PagesTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // The activity log falls back to user #1 (KNOWN-ISSUES B8) and the seeder creates logged users.
        if (!User::whereKey(1)->exists()) {
            User::factory()->createQuietly(['id' => 1]);
        }
        $this->seed(RolesAndPermissionsSeeder::class);
        $user = User::factory()->createQuietly();
        $user->assignRole('Admin');
        $this->actingAs($user);
    }

    public function test_dashboard_renders_with_the_sidebar(): void
    {
        $this->get('/')->assertOk()->assertSee('Radhikas Trade International');
    }

    public function test_old_theme_demo_urls_are_gone(): void
    {
        $this->get('/ui/buttons')->assertNotFound();
        $this->get('/widgets')->assertNotFound();
        $this->get('/pages/profile')->assertNotFound();
    }
}
