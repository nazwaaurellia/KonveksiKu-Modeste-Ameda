<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /** Membuat akun admin kalau belum ada. Email dan sandi bisa diatur lewat ADMIN_EMAIL dan ADMIN_PASSWORD di .env. */
    public function run(): void
    {
        if (User::where('role', 'admin')->exists()) {
            return;
        }

        $admin = new User([
            'name'     => 'Admin',
            'email'    => env('ADMIN_EMAIL', 'admin@konveksiku.test'),
            'password' => env('ADMIN_PASSWORD', 'admin12345'),
        ]);
        $admin->role = 'admin';
        $admin->save();
    }
}
