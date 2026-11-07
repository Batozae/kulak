<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class PinChangedMiddleware
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && $user->must_change_pin) {
            return response()->json([
                'message' => 'Anda harus mengganti PIN sebelum melanjutkan.',
                'code'    => 'pin_change_required',
            ], 403);
        }

        return $next($request);
    }
}
