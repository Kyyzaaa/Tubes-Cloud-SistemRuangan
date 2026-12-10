<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AddServerHeader
{
    /**
     * Attach the current web server node identifier to every response
     * to aid Load Balancer verification and troubleshooting.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        $serverNode = config('app.server_node') ?: gethostname();

        $response->headers->set('X-Served-By', (string) $serverNode);

        return $response;
    }
}
