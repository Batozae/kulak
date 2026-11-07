<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Mail\OtpMail;
use App\Models\Business;
use App\Models\OtpCode;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Validation\ValidationException;

class RegisterService
{
    /**
     * Mulai proses pendaftaran: simpan OTP, kirim email.
     * Kode lama untuk email yang sama dimatikan (used_at = now).
     */
    public function initiateRegistration(array $data): void
    {
        // Matikan semua OTP lama yang belum terpakai untuk email ini
        OtpCode::where('email', $data['email'])
            ->whereNull('used_at')
            ->update(['used_at' => now()]);

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        OtpCode::create([
            'email'     => $data['email'],
            'code_hash' => Hash::make($code),
            'payload'   => [
                'business_name' => $data['business_name'],
                'name'          => $data['name'],
                'email'         => $data['email'],
                'password_hash' => Hash::make($data['password']),
            ],
            'expires_at' => now()->addMinutes(5),
        ]);

        Mail::to($data['email'])->send(new OtpMail($code, $data['name']));
    }

    /**
     * Verifikasi OTP dan buat akun jika valid.
     *
     * @return array{token: string, user: User}
     */
    public function verifyOtp(string $email, string $code): array
    {
        $otp = OtpCode::where('email', $email)
            ->whereNull('used_at')
            ->latest()
            ->first();

        if (! $otp) {
            throw ValidationException::withMessages(['code' => ['Kode OTP tidak valid atau sudah kadaluarsa.']]);
        }

        if ($otp->attempts >= 5) {
            throw ValidationException::withMessages(['code' => ['Kode OTP sudah tidak berlaku karena terlalu banyak percobaan.']]);
        }

        if ($otp->isExpired()) {
            throw ValidationException::withMessages(['code' => ['Kode OTP tidak valid atau sudah kadaluarsa.']]);
        }

        if (! Hash::check($code, $otp->code_hash)) {
            $otp->increment('attempts');
            if ($otp->attempts >= 5) {
                throw ValidationException::withMessages(['code' => ['Kode OTP sudah tidak berlaku karena terlalu banyak percobaan.']]);
            }
            throw ValidationException::withMessages(['code' => ['Kode OTP tidak valid atau sudah kadaluarsa.']]);
        }

        return DB::transaction(function () use ($otp) {
            $payload = $otp->payload;

            // Cek ulang keunikan email dalam transaksi
            if (User::where('email', $payload['email'])->exists()) {
                throw ValidationException::withMessages(['email' => ['Email sudah terdaftar.']]);
            }

            $business = Business::create(['name' => $payload['business_name']]);

            $user = User::create([
                'business_id' => $business->id,
                'name'        => $payload['name'],
                'email'       => $payload['email'],
                'password'    => $payload['password_hash'],
                'role'        => UserRole::Owner,
                'is_active'   => true,
                'must_change_pin' => false,
            ]);

            $otp->update(['used_at' => now()]);

            $token = $user->createToken('mobile')->plainTextToken;

            return ['token' => $token, 'user' => $user->load('business')];
        });
    }

    /**
     * Kirim ulang OTP. Hanya jika ada OTP tertunda yang belum dipakai untuk email ini.
     */
    public function resendOtp(string $email): void
    {
        $existing = OtpCode::where('email', $email)
            ->whereNull('used_at')
            ->latest()
            ->first();

        if (! $existing) {
            throw ValidationException::withMessages(['email' => ['Tidak ada pendaftaran yang tertunda untuk email ini.']]);
        }

        // Ambil payload dari OTP lama
        $payload = $existing->payload;

        $this->initiateRegistration([
            'business_name' => $payload['business_name'],
            'name'          => $payload['name'],
            'email'         => $email,
            'password'      => '', // password_hash akan dipakai langsung
            '_raw_payload'  => $payload,
        ]);
    }

    /**
     * Versi resend yang memakai payload langsung (untuk menghindari double-hash password).
     */
    public function resendOtpFromPayload(string $email): void
    {
        $existing = OtpCode::where('email', $email)
            ->whereNull('used_at')
            ->latest()
            ->first();

        if (! $existing) {
            throw ValidationException::withMessages(['email' => ['Tidak ada pendaftaran yang tertunda untuk email ini.']]);
        }

        $payload = $existing->payload;
        $name    = $payload['name'];

        // Matikan OTP lama
        OtpCode::where('email', $email)
            ->whereNull('used_at')
            ->update(['used_at' => now()]);

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        OtpCode::create([
            'email'      => $email,
            'code_hash'  => Hash::make($code),
            'payload'    => $payload, // pertahankan password_hash asli
            'expires_at' => now()->addMinutes(5),
        ]);

        Mail::to($email)->send(new OtpMail($code, $name));
    }
}
