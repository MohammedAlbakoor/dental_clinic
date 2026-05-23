<?php

namespace Tests\Feature;

use Tests\TestCase;

class ApiFoundationTest extends TestCase
{
    public function test_health_endpoint_uses_api_envelope(): void
    {
        $this->getJson('/api/health')
            ->assertOk()
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'service',
                    'status',
                    'version',
                    'environment',
                    'debug',
                    'checks' => ['database', 'storage', 'cache', 'queue'],
                ],
                'errors',
                'meta',
                'trace_id',
                'server_time',
            ])
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', 'ok')
            ->assertJsonPath('data.checks.database.status', 'ok')
            ->assertJsonPath('data.checks.storage.status', 'ok')
            ->assertJsonPath('data.checks.cache.status', 'ok')
            ->assertJsonPath('data.checks.queue.status', 'ok');
    }

    public function test_portal_status_endpoint_uses_api_envelope(): void
    {
        $this->getJson('/api/portal/status')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', 'available')
            ->assertJsonPath('data.token_required', true)
            ->assertJsonStructure([
                'success',
                'message',
                'data' => ['status', 'token_required', 'public_routes', 'management_routes'],
                'errors',
                'meta',
                'trace_id',
                'server_time',
            ]);
    }
}
