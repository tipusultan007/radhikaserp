<?php

use Illuminate\Database\Migrations\Migration;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\Models\Role;
use Spatie\Permission\PermissionRegistrar;

/**
 * Backups used to be guarded by "manage users". They now have their own
 * "manage backups" permission. Every role that has "manage users" today
 * (plus Admin) receives it, so nobody loses access on deploy.
 */
return new class extends Migration
{
    public function up(): void
    {
        app(PermissionRegistrar::class)->forgetCachedPermissions();

        $permission = Permission::firstOrCreate(['name' => 'manage backups', 'guard_name' => 'web']);

        Role::where('guard_name', 'web')->get()
            ->filter(fn (Role $role) => $role->name === 'Admin' || $role->permissions->contains('name', 'manage users'))
            ->each(fn (Role $role) => $role->givePermissionTo($permission));

        app(PermissionRegistrar::class)->forgetCachedPermissions();
    }

    public function down(): void
    {
        app(PermissionRegistrar::class)->forgetCachedPermissions();

        Permission::where('name', 'manage backups')->where('guard_name', 'web')->delete();

        app(PermissionRegistrar::class)->forgetCachedPermissions();
    }
};
