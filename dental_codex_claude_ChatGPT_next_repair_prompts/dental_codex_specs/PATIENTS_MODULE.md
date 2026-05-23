# Patients Module Specification

## Goal
Create a complete patient management module. The patient profile is the center of the clinical workflow.

## Backend Tables

### patients
```text
id
uuid
clinic_id
branch_id
file_number
full_name
phone
whatsapp
email
gender: male | female | other
birth_date
age_cached
address
city
occupation
marital_status
referral_source
avatar_file_id
status: active | inactive | blocked | vip
notes
created_by
updated_by
created_at
updated_at
deleted_at
sync_version
```

### patient_medical_histories
```text
id
uuid
patient_id
chronic_diseases json
allergies json
current_medications json
previous_surgeries text
pregnancy_status nullable
has_diabetes boolean
has_hypertension boolean
has_heart_disease boolean
is_smoker boolean
medical_notes text
created_at
updated_at
```

### patient_tags
```text
id
uuid
name
color
created_at
updated_at
```

### patient_tag_links
```text
patient_id
tag_id
```

## APIs
```http
GET    /api/patients
POST   /api/patients
GET    /api/patients/{uuid}
PUT    /api/patients/{uuid}
DELETE /api/patients/{uuid}
GET    /api/patients/{uuid}/summary
GET    /api/patients/{uuid}/timeline
GET    /api/patient-tags
POST   /api/patient-tags
```

## List Screen Requirements
Patient list must include:
- Search by name
- Search by phone/WhatsApp
- Search by file number
- Filter by status
- Filter by doctor
- Filter by branch
- Filter by tags
- Filter patients with debt
- Filter patients inactive for X days
- Sort by newest, name, last visit, debt amount
- Table view and card view

Columns:
- Avatar
- File number
- Full name
- Phone
- Last visit
- Next appointment
- Balance
- Status
- Tags
- Actions

## Patient Profile Layout
Header:
- Avatar
- Name
- File number
- Status badge
- Phone/WhatsApp quick action
- Current balance
- Next appointment
- Quick actions: add visit, add appointment, add payment, upload file

Tabs:
1. Overview
2. Dental Chart
3. Visits
4. Appointments
5. Treatment Plans
6. Payments
7. Invoices
8. Images & X-rays
9. Prescriptions
10. Lab Works
11. Consent Forms
12. Notes
13. Timeline

Overview cards:
- Medical alerts
- Current treatment plan
- Financial summary
- Last visit
- Next appointment
- Recent images

## Timeline
Unified patient timeline showing:
- Patient creation
- Appointments
- Visits
- Dental chart changes
- Payments
- Invoices
- Uploaded files
- Prescriptions
- Lab works
- Notes

## Flutter Requirements
Feature folder:
```text
features/patients/
  data/models
  data/repositories
  data/datasources
  domain/entities
  presentation/pages
  presentation/widgets
  presentation/providers
```

Screens:
- PatientsListPage
- PatientProfilePage
- CreatePatientPage or dialog
- EditPatientPage or dialog
- PatientTimelinePage/widget
- MedicalHistoryForm

Riverpod:
```text
patientsListProvider
patientDetailsProvider(uuid)
patientFormControllerProvider
patientTimelineProvider(uuid)
patientTagsProvider
```

## Offline Requirements
- Patient CRUD works offline.
- Local SQLite tables mirror patient data.
- Queue create/update/delete operations.
- Show sync badge per patient row if pending.
- Avoid duplicate file numbers; generate local temporary file number if offline.

## UX Details
- On patient creation success, open profile.
- Medical alerts must be visually highlighted.
- VIP patients have clear badge.
- Patients with debt have warning indicator.
- Empty state includes Add Patient button.
- Table rows have hover state.
- Profile tabs should keep state.

## Permissions
```text
patients.view
patients.create
patients.update
patients.delete
patients.medical_history.view
patients.medical_history.update
patients.financial.view
```

## Audit Logs
Log:
- Create patient
- Update patient
- Delete patient
- Medical history changes
- Tag changes
