<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Command;

/** Mengganti email, nama, dan kata sandi akun admin. */
class GantiAdmin extends Command
{
    protected $signature = 'konveksiku:admin';
    protected $description = 'Ganti email dan kata sandi akun admin';

    public function handle(): int
    {
        $admins = User::where('role', 'admin')->orderBy('id')->get();
        if ($admins->isEmpty()) {
            $this->error('Belum ada akun admin.');
            return self::FAILURE;
        }

        $admin = $admins->first();
        if ($admins->count() > 1) {
            $pilih = $this->choice('Admin yang mana?', $admins->pluck('email')->all(), 0);
            $admin = $admins->firstWhere('email', $pilih);
        }

        $this->line("Akun sekarang: {$admin->name} <{$admin->email}>");

        $name = $this->ask('Nama', $admin->name);
        $email = trim($this->ask('Email baru (pakai Gmail yang benar-benar kamu punya)', $admin->email));
        if (! filter_var($email, FILTER_VALIDATE_EMAIL)) {
            $this->error('Format email tidak valid.');
            return self::FAILURE;
        }
        if (User::where('email', $email)->where('id', '!=', $admin->id)->exists()) {
            $this->error('Email itu sudah dipakai akun lain.');
            return self::FAILURE;
        }

        $pass = $this->secret('Kata sandi baru (kosongkan kalau tidak diganti, minimal 8 karakter)');
        if ($pass !== null && $pass !== '') {
            if (mb_strlen($pass) < 8) {
                $this->error('Kata sandi minimal 8 karakter.');
                return self::FAILURE;
            }
            if ($pass !== $this->secret('Ulangi kata sandi baru')) {
                $this->error('Kedua kata sandi tidak sama.');
                return self::FAILURE;
            }
            $admin->password = $pass;   // di-hash otomatis oleh cast 'hashed'
        }

        $admin->name = $name;
        $admin->email = $email;
        $admin->save();
        $admin->tokens()->delete();     // semua perangkat harus masuk ulang

        $this->info("Tersimpan. Masuk dengan: {$admin->email}");
        return self::SUCCESS;
    }
}
