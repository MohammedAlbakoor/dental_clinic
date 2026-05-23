<?php

namespace App\Jobs;

use App\Services\Backups\BackupService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class RestoreBackupJob implements ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public function __construct(public readonly string $restoreUuid) {}

    public function handle(BackupService $backups): void
    {
        $backups->performRestore($this->restoreUuid);
    }
}
