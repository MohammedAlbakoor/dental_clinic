<?php

namespace App\Support\Sync;

enum SyncOperation: string
{
    case Create = 'create';
    case Update = 'update';
    case Delete = 'delete';
}
