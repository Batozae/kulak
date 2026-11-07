<?php

namespace App\Http\Middleware;

use App\Enums\UserRole;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class OwnerMiddleware
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()?->role !== UserRole::Owner) {
            return response()->json(['message' => 'Akses hanya untuk pemilik usaha.'], 403);
        }

        return $next($request);
    }
}
