<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/**
 * Profil pengguna yang sedang login (pelanggan maupun admin).
 */
class ProfileController extends Controller
{
    private function emailKey(int $userId, string $email): string
    {
        return 'email-code:' . $userId . ':' . sha1(mb_strtolower($email));
    }

    /** POST /api/me/email-code : kirim kode 6 angka ke email BARU sebelum email diganti. */
    public function emailCode(Request $r)
    {
        $user = $r->user();
        $data = $r->validate([
            'email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id)],
        ]);

        $limit = 'email-code-send:' . $user->id;
        if (RateLimiter::tooManyAttempts($limit, 3)) {
            return response()->json(['message' => 'Terlalu sering meminta kode. Coba lagi beberapa menit lagi.'], 429);
        }
        RateLimiter::hit($limit, 600);

        $code = (string) random_int(100000, 999999);
        Cache::put($this->emailKey($user->id, $data['email']), Hash::make($code), now()->addMinutes(15));

        Mail::raw('Kode verifikasi KonveksiKu Anda: ' . $code . '. Berlaku 15 menit.', function ($m) use ($data) {
            $m->to($data['email'])->subject('Kode verifikasi email KonveksiKu');
        });

        return ['message' => 'Kode verifikasi dikirim ke ' . $data['email']];
    }

    private function checkEmailCode(int $userId, string $email, ?string $code): void
    {
        $limit = 'email-code-check:' . $userId;
        abort_if(RateLimiter::tooManyAttempts($limit, 5), 429, 'Terlalu banyak percobaan. Coba lagi nanti.');

        $hash = Cache::get($this->emailKey($userId, $email));

        if (! $code || ! $hash || ! Hash::check($code, $hash)) {
            RateLimiter::hit($limit, 900);
            abort(422, 'Kode verifikasi salah atau kedaluwarsa');
        }

        RateLimiter::clear($limit);
        Cache::forget($this->emailKey($userId, $email));
    }

    /** PUT /api/me : ubah nama, email, nomor HP. Mengganti email wajib menyertakan code. */
    public function update(Request $r)
    {
        $user = $r->user();

        $data = $r->validate([
            'name'  => 'required|string|max:100',
            'email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id)],
            'phone' => 'nullable|string|max:20',
            'code'  => 'nullable|digits:6',
        ]);

        $email = trim($data['email']);

        if (mb_strtolower($email) !== mb_strtolower($user->email)) {
            $this->checkEmailCode($user->id, $email, $data['code'] ?? null);
        }

        $phone = trim($data['phone'] ?? '');

        $user->update([
            'name'  => trim($data['name']),
            'email' => $email,
            'phone' => $phone !== '' ? $phone : null,
        ]);

        return $user->fresh();
    }

    /** PUT /api/me/password : ganti kata sandi. Perangkat lain otomatis keluar. */
    public function password(Request $r)
    {
        $user = $r->user();

        $data = $r->validate([
            'current_password' => 'required|string',
            'password'         => 'required|string|min:8|different:current_password',
        ]);

        if (! Hash::check($data['current_password'], $user->password)) {
            return response()->json(['message' => 'Kata sandi saat ini salah'], 422);
        }

        $user->update(['password' => $data['password']]);
        $user->tokens()->where('id', '!=', $user->currentAccessToken()->id)->delete();

        return ['message' => 'Kata sandi diganti'];
    }

    /** POST /api/me/avatar : unggah foto profil (kolom: photo). */
    public function avatarUpload(Request $r)
    {
        $r->validate(['photo' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120']);

        $user = $r->user();
        $f = $r->file('photo');
        $path = $f->storeAs('avatars', $user->id . '-' . time() . '.' . $f->extension());

        if ($user->avatar_path && $user->avatar_path !== $path) {
            Storage::delete($user->avatar_path);
        }

        $user->forceFill(['avatar_path' => $path])->save();

        return $user->fresh();
    }

    /** GET /api/me/avatar : foto profilku. */
    public function avatarShow(Request $r)
    {
        $p = $r->user()->avatar_path;
        abort_unless($p && Storage::exists($p), 404, 'Belum ada foto profil');

        return Storage::response($p);
    }

    /** DELETE /api/me/avatar : hapus foto profil. */
    public function avatarDelete(Request $r)
    {
        $user = $r->user();

        if ($user->avatar_path) {
            Storage::delete($user->avatar_path);
        }

        $user->forceFill(['avatar_path' => null])->save();

        return $user->fresh();
    }
}
