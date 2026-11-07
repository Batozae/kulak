<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\CashierLoginRequest;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Requests\Auth\ResendOtpRequest;
use App\Http\Requests\Auth\UpdateMeRequest;
use App\Http\Requests\Auth\UpdatePinRequest;
use App\Http\Requests\Auth\VerifyOtpRequest;
use App\Http\Requests\Auth\VerifyPinRequest;
use App\Http\Resources\UserResource;
use App\Services\AuthService;
use App\Services\RegisterService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(
        private AuthService $auth,
        private RegisterService $register,
    ) {}

    public function register(RegisterRequest $request): JsonResponse
    {
        $this->register->initiateRegistration($request->validated());

        return response()->json(['data' => ['message' => 'Kode OTP telah dikirim ke email Anda.']], 200);
    }

    public function verifyOtp(VerifyOtpRequest $request): JsonResponse
    {
        $result = $this->register->verifyOtp(
            $request->email,
            $request->code,
        );

        return response()->json([
            'data' => [
                'token' => $result['token'],
                'user'  => new UserResource($result['user']),
            ],
        ], 201);
    }

    public function resendOtp(ResendOtpRequest $request): JsonResponse
    {
        $this->register->resendOtpFromPayload($request->email);

        return response()->json(['data' => ['message' => 'Kode OTP baru telah dikirim.']]);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $result = $this->auth->loginOwner(
            $request->email,
            $request->password,
            $request->input('device_name', 'mobile'),
        );

        return response()->json([
            'data' => [
                'token' => $result['token'],
                'user'  => new UserResource($result['user']),
            ],
        ]);
    }

    public function loginCashier(CashierLoginRequest $request): JsonResponse
    {
        $result = $this->auth->loginCashier(
            $request->username,
            $request->pin,
            $request->input('device_name', 'mobile'),
        );

        return response()->json([
            'data' => [
                'token' => $result['token'],
                'user'  => new UserResource($result['user']),
            ],
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'data' => new UserResource($request->user()->load('business')),
        ]);
    }

    public function updateMe(UpdateMeRequest $request): JsonResponse
    {
        $request->user()->update($request->validated());

        return response()->json([
            'data' => new UserResource($request->user()->fresh()->load('business')),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['data' => ['message' => 'Berhasil keluar.']]);
    }

    public function updatePin(UpdatePinRequest $request): JsonResponse
    {
        $user = $request->user();

        // Jika sudah punya pin, wajib verifikasi pin lama
        if ($user->pin !== null) {
            if (! $request->current_pin || ! Hash::check($request->current_pin, $user->pin)) {
                throw ValidationException::withMessages(['current_pin' => ['PIN saat ini tidak sesuai.']]);
            }

            // Harus beda dari PIN lama
            if (Hash::check($request->pin, $user->pin)) {
                throw ValidationException::withMessages(['pin' => ['PIN baru tidak boleh sama dengan PIN lama.']]);
            }
        }

        $user->update([
            'pin'            => Hash::make($request->pin),
            'must_change_pin' => false,
        ]);

        return response()->json(['data' => ['message' => 'PIN berhasil diperbarui.']]);
    }

    public function verifyPin(VerifyPinRequest $request): JsonResponse
    {
        $user = $request->user();

        if ($user->pin === null) {
            return response()->json(['message' => 'PIN belum diatur.'], 409);
        }

        if (! Hash::check($request->pin, $user->pin)) {
            throw ValidationException::withMessages(['pin' => ['PIN tidak sesuai.']]);
        }

        return response()->json(['data' => ['valid' => true]]);
    }
}
