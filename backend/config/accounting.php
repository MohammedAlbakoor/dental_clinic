<?php

return [
    'invoice_statuses' => [
        'draft',
        'unpaid',
        'partially_paid',
        'paid',
        'cancelled',
        'refunded',
    ],
    'discount_types' => [
        'fixed',
        'percentage',
    ],
    'payment_methods' => [
        'cash',
        'card',
        'bank_transfer',
        'insurance',
        'installment',
        'wallet',
        'other',
    ],
    'cashbox_statuses' => [
        'active',
        'closed',
        'archived',
    ],
    'expense_categories' => [
        'supplies',
        'rent',
        'utilities',
        'salary',
        'lab',
        'marketing',
        'maintenance',
        'other',
    ],
    'doctor_commission_rate' => 0.30,
];
