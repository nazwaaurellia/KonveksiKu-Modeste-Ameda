<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(Request $r)
    {
        $data = $r->validate([
            'name'     => 'required|string|max:100',
            'email'    => 'required|email|unique:users,email',
            'password' => 'required|string|min:8',
            'phone'    => 'nullable|string|max:20',
        ]);

        $user = User::create($data);

        return response()->json([
            'user'  => $user->fresh(),
            'token' => $user->createToken('mobile')->plainTextToken,
        ], 201);
    }

    /** Masuk dengan email ATAU nomor HP (field "login"). Field lama "email" tetap diterima. */
    public function login(Request $r)
    {
        $data = $r->validate([
            'login'    => 'required_without:email|string',
            'email'    => 'required_without:login|string',
            'password' => 'required|string',
        ]);

        $id = trim($data['login'] ?? $data['email']);

        if (str_contains($id, '@')) {
            $user = User::where('email', $id)->first();
        } else {
            $found = User::where('phone', $id)->get();
            $user = $found->count() === 1 ? $found->first() : null; // nomor ganda ditolak
        }

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return response()->json(['message' => 'Email/nomor HP atau kata sandi salah'], 422);
        }

        return response()->json([
            'user'  => $user,
            'token' => $user->createToken('mobile')->plainTextToken,
        ]);
    }

    public function me(Request $r)
    {
        return $r->user();
    }

    public function logout(Request $r)
    {
        $r->user()->currentAccessToken()->delete();
        return response()->noContent();
    }
}
