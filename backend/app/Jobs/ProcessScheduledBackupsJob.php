<?php

namespace App\Jobs;

use App\Services\Backups\BackupService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class ProcessScheduledBackupsJob implements ShouldQueue
{
    use Queueable;

    public function handle(BackupService $backups): void
    {
        $backups->processDueSchedules();
    }
}
