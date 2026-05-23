<?php

use App\Jobs\ProcessScheduledBackupsJob;
use App\Jobs\ProcessScheduledReportsJob;
use App\Jobs\ProcessAppointmentRemindersJob;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('backups:process-due', function () {
    ProcessScheduledBackupsJob::dispatch();
    $this->info('Scheduled backup processing dispatched.');
})->purpose('Dispatch due backup schedules');

Artisan::command('reports:process-due', function () {
    ProcessScheduledReportsJob::dispatch();
    $this->info('Scheduled report processing dispatched.');
})->purpose('Dispatch due scheduled reports');

Artisan::command('appointments:process-reminders', function () {
    ProcessAppointmentRemindersJob::dispatch();
    $this->info('Appointment reminder processing dispatched.');
})->purpose('Dispatch due appointment reminders');

Schedule::command('finance:monitor')->dailyAt('02:00');
