<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Lupa kata sandi: kode 6 angka dikirim ke email akun, berlaku 15 menit.
 * Mailer bawaan proyek ini adalah "log", jadi kode tampil di storage/logs/laravel.log.
 * Untuk email sungguhan, isi MAIL_* di .env dengan SMTP.
 */
class PasswordResetController extends Controller
{
    /** Cari akun lewat email, atau lewat nomor HP bila hanya satu akun yang memakainya. */
    private function findUser(string $login): ?User
    {
        $login = trim($login);

        if (str_contains($login, '@')) {
            return User::where('email', $login)->first();
        }

        $matches = User::where('phone', $login)->limit(2)->get();

        return $matches->count() === 1 ? $matches->first() : null;
    }

    private function validCode(User $user, string $code): bool
    {
        $limit = 'reset-check:' . $user->id;
        abort_if(RateLimiter::tooManyAttempts($limit, 5), 429, 'Terlalu banyak percobaan. Minta kode baru nanti.');

        $row = DB::table('password_reset_tokens')->where('email', $user->email)->first();

        $ok = $row
            && $row->created_at
            && Carbon::parse($row->created_at)->gt(now()->subMinutes(15))
            && Hash::check($code, $row->token);

        if (! $ok) {
            RateLimiter::hit($limit, 900);
        }

        return (bool) $ok;
    }

    /** POST /api/forgot-password {login} : kirim kode. Jawabannya sama walau akun tidak ada. */
    public function forgot(Request $r)
    {
        $data = $r->validate(['login' => 'required|string|max:255']);

        $generic = ['message' => 'Jika akunnya ada, kode verifikasi dikirim ke email yang terdaftar.'];

        $user = $this->findUser($data['login']);
        if (! $user) {
            return $generic;
        }

        $limit = 'reset-send:' . $user->id;
        if (RateLimiter::tooManyAttempts($limit, 3)) {
            return $generic;
        }
        RateLimiter::hit($limit, 600);

        $code = (string) random_int(100000, 999999);

        DB::table('password_reset_tokens')->updateOrInsert(
            ['email' => $user->email],
            ['token' => Hash::make($code), 'created_at' => now()]
        );

        Mail::raw('Kode verifikasi KonveksiKu Anda: ' . $code . '. Berlaku 15 menit.', function ($m) use ($user) {
            $m->to($user->email)->subject('Kode verifikasi KonveksiKu');
        });

        return $generic;
    }

    /** POST /api/verify-reset-code {login, code} : cek kode saja (belum dipakai). */
    public function verify(Request $r)
    {
        $data = $r->validate([
            'login' => 'required|string|max:255',
            'code'  => 'required|digits:6',
        ]);

        $user = $this->findUser($data['login']);

        if (! $user || ! $this->validCode($user, $data['code'])) {
            return response()->json(['message' => 'Kode salah atau kedaluwarsa'], 422);
        }

        return ['valid' => true];
    }

    /** POST /api/reset-password {login, code, password} : atur kata sandi baru. */
    public function reset(Request $r)
    {
        $data = $r->validate([
            'login'    => 'required|string|max:255',
            'code'     => 'required|digits:6',
            'password' => 'required|string|min:8',
        ]);

        $user = $this->findUser($data['login']);

        if (! $user || ! $this->validCode($user, $data['code'])) {
            return response()->json(['message' => 'Kode salah atau kedaluwarsa'], 422);
        }

        $user->update(['password' => $data['password']]);
        $user->tokens()->delete();

        DB::table('password_reset_tokens')->where('email', $user->email)->delete();
        RateLimiter::clear('reset-check:' . $user->id);

        return ['message' => 'Kata sandi diganti. Silakan masuk.'];
    }
}
