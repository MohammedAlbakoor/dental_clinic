<?php

return [
    'item_statuses' => ['active', 'inactive', 'discontinued'],
    'supplier_statuses' => ['active', 'inactive'],
    'purchase_statuses' => ['draft', 'unpaid', 'partially_paid', 'paid', 'cancelled'],
    'movement_types' => ['opening', 'purchase', 'purchase_reversal', 'adjustment', 'transfer_out', 'transfer_in', 'usage'],
    'stock_adjustment_reasons' => ['count_correction', 'damage', 'expired', 'lost', 'usage', 'other'],
    'low_stock_window_days' => 30,
    'expiry_alert_days' => 60,
    'allow_negative_stock' => false,
    'default_categories' => [
        'anesthetics',
        'restoratives',
        'endodontics',
        'impression',
        'infection_control',
        'instruments',
        'lab_materials',
        'office',
        'other',
    ],
];
