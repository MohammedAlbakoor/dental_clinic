<?php

return [
    'statuses' => [
        'new',
        'confirmed',
        'arrived',
        'no_show',
        'cancelled',
        'postponed',
        'in_treatment',
        'completed',
    ],

    'confirmation_statuses' => [
        'pending',
        'confirmed',
        'declined',
    ],

    'appointment_types' => [
        'consultation',
        'treatment',
        'follow_up',
        'emergency',
        'hygiene',
        'waiting_list',
    ],

    'status_colors' => [
        'new' => '#2563eb',
        'confirmed' => '#16a34a',
        'arrived' => '#0891b2',
        'no_show' => '#64748b',
        'cancelled' => '#dc2626',
        'postponed' => '#d97706',
        'in_treatment' => '#7c3aed',
        'completed' => '#0f766e',
    ],

    'working_hours' => [
        'start' => '08:00',
        'end' => '18:00',
        'slot_minutes' => 30,
    ],

    'conflict_blocking_statuses' => [
        'new',
        'confirmed',
        'arrived',
        'postponed',
        'in_treatment',
    ],
];
