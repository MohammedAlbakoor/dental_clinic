<?php

namespace App\Jobs;

use App\Services\Backups\BackupService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class CreateBackupJob implements ShouldQueue
{
    use Queueable;

    public int $tries = 2;

    public function __construct(public readonly string $backupUuid) {}

    public function handle(BackupService $backups): void
    {
        $backups->performBackup($this->backupUuid);
    }
}
