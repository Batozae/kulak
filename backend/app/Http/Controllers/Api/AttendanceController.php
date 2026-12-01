<?php

namespace App\Http\Controllers\Api;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Requests\Attendance\AttendanceFilterRequest;
use App\Http\Requests\Attendance\ClockInRequest;
use App\Http\Resources\AttendanceResource;
use App\Services\AttendanceService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AttendanceController extends Controller
{
    public function __construct(private AttendanceService $attendanceService) {}

    public function clockIn(ClockInRequest $request): JsonResponse
    {
        $attendance = $this->attendanceService->clockIn(
            $request->user(),
            $request->validated('note')
        );

        return response()->json([
            'data' => new AttendanceResource($attendance),
        ], 201);
    }

    public function clockOut(Request $request): JsonResponse
    {
        $attendance = $this->attendanceService->clockOut($request->user());

        return response()->json([
            'data' => new AttendanceResource($attendance),
        ]);
    }

    public function index(AttendanceFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $rawUserId = $request->validated('user_id');
        $filterUserId = $request->user()->role === UserRole::Cashier
            ? $request->user()->id
            : (($rawUserId !== null && $rawUserId !== '') ? (int) $rawUserId : null);

        $paginator = $this->attendanceService->list(
            $request->user(),
            $filterUserId,
            $range['start_utc'],
            $range['end_utc'],
            15
        );

        return response()->json([
            'data' => AttendanceResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
                'last_page' => $paginator->lastPage(),
                'from' => $range['from_string'],
                'to' => $range['to_string'],
            ],
        ]);
    }
}
