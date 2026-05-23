# Appointments Module Specification

## Goal
Build a professional appointment calendar for dental clinics with doctor, chair, branch, status, reminders, conflict prevention, and offline support.

## Backend Tables

### appointments
```text
id
uuid
clinic_id
branch_id
patient_id
doctor_id
chair_id nullable
visit_id nullable
title
appointment_type
start_at
end_at
status: new | confirmed | arrived | no_show | cancelled | postponed | in_treatment | completed
confirmation_status: pending | confirmed | declined
color
notes
internal_notes
reminder_at nullable
created_by
updated_by
created_at
updated_at
deleted_at
sync_version
```

### appointment_status_logs
```text
id
appointment_id
old_status
new_status
changed_by
notes
created_at
```

## APIs
```http
GET    /api/appointments?from=&to=&doctor_id=&branch_id=&status=
POST   /api/appointments
GET    /api/appointments/{uuid}
PUT    /api/appointments/{uuid}
DELETE /api/appointments/{uuid}
POST   /api/appointments/{uuid}/confirm
POST   /api/appointments/{uuid}/cancel
POST   /api/appointments/{uuid}/reschedule
GET    /api/calendar/availability
```

## Calendar Views
- Day view
- Week view
- Month view
- Doctor columns
- Chair columns
- Branch filter
- Waiting list

## Features
- Create appointment quickly from calendar slot.
- Drag and drop to reschedule.
- Resize to change duration.
- Detect conflicts.
- Prevent booking outside doctor working hours.
- Color by doctor/status/type.
- Quick status update.
- Appointment detail side panel.
- Link appointment to patient, visit, invoice, treatment plan.
- Repeat appointments.
- Emergency appointment flag.
- Appointment reminders.
- WhatsApp message shortcut.

## Flutter Screens
- AppointmentsCalendarPage
- AppointmentDetailPanel
- CreateAppointmentDialog
- RescheduleAppointmentDialog
- WaitingListPanel

## Riverpod Providers
```text
appointmentsCalendarProvider
appointmentDetailsProvider(uuid)
appointmentFormControllerProvider
calendarFiltersProvider
availabilityProvider
```

## Offline Requirements
- Create/update appointments offline.
- Detect local conflicts offline.
- Sync later.
- If remote conflict appears after sync, mark conflict and show review.

## Permissions
```text
appointments.view
appointments.create
appointments.update
appointments.delete
appointments.reschedule
appointments.cancel
```

## UX Details
- Hover appointment shows tooltip.
- Click opens side panel.
- Double-click slot creates appointment.
- Status chips use clear colors.
- Drag-drop must ask confirmation if conflict exists.
- Today indicator must be visible.
