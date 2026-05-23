<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

abstract class ApiController extends Controller
{
    protected const SKELETON_MESSAGE = 'Backend foundation route registered. Module implementation pending.';

    protected function perPage(Request $request, int $default = 25, int $max = 100): int
    {
        return min(max($request->integer('per_page', $default), 1), $max);
    }
}
