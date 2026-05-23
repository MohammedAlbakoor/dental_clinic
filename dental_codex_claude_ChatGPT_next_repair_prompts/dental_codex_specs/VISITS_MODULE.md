# Visits Module Specification

## Goal
Manage clinical visits/reviews for each patient and connect them to dental chart, treatment plans, prescriptions, files, invoices, and payments.

## Backend Tables

### visits
```text
id
uuid
patient_id
doctor_id
appointment_id nullable
branch_id
visit_date
chief_complaint
diagnosis
treatment_done
clinical_notes
next_visit_recommendation
status: draft | completed | cancelled
created_by
updated_by
created_at
updated_at
deleted_at
sync_version
```

### visit_teeth
```text
id
visit_id
tooth_number
surface nullable
condition_before nullable
condition_after nullable
treatment_code nullable
notes
```

## APIs
```http
GET    /api/visits?patient_id=&doctor_id=&from=&to=
POST   /api/visits
GET    /api/visits/{uuid}
PUT    /api/visits/{uuid}
DELETE /api/visits/{uuid}
POST   /api/visits/{uuid}/complete
```

## Visit Form
Fields:
- Patient
- Doctor
- Date/time
- Appointment link
- Chief complaint
- Diagnosis
- Teeth involved
- Surfaces involved
- Treatment done
- Notes
- Images/X-rays
- Prescription
- Invoice items
- Payment
- Next appointment suggestion

## UI Requirements
- Visit details page.
- Create visit from appointment.
- Create visit from patient profile.
- Select teeth from odontogram mini-view.
- Add files/images directly.
- Add prescription directly.
- Add invoice items directly.
- Complete visit button.

## Timeline Integration
Every visit appears in patient timeline and tooth timeline.

## Offline Requirements
- Visits can be created offline.
- Related tooth changes are queued together.
- Visit completion syncs with dental chart updates.

## Permissions
```text
visits.view
visits.create
visits.update
visits.delete
visits.complete
```
