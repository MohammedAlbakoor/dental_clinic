# Patient Portal Module Specification

## Goal
Generate a secure link for each patient to view allowed information such as appointments, visits, treatment plans, prescriptions, invoices, and instructions.

## Backend Tables
```text
portal_tokens
portal_access_logs
```

## Portal Token Fields
```text
id
uuid
patient_id
token_hash
expires_at nullable
is_active
allowed_sections json
requires_otp boolean
created_by
created_at
updated_at
```

## APIs
```http
GET  /portal/{token}
POST /portal/{token}/verify-otp
POST /portal/{token}/confirm-appointment
POST /portal/{token}/request-appointment
GET  /api/patients/{uuid}/portal-token
POST /api/patients/{uuid}/portal-token/regenerate
PUT  /api/patients/{uuid}/portal-token/settings
```

## Patient Can See
Configurable:
- Basic profile
- Upcoming appointments
- Previous visits summary
- Dental problems summary
- Treatment plan
- Prescriptions
- Invoices
- Payments summary
- Allowed images/files
- Doctor instructions

## Security
- Token must be random and stored hashed.
- Ability to disable link.
- Expiry optional.
- OTP optional.
- Access logs.
- Never show internal notes.
- Never show financial details unless allowed.

## UI
Mobile-first responsive portal:
- Clinic header
- Patient summary
- Upcoming appointment card
- Treatment plan cards
- Visit timeline
- Prescription downloads
- Invoice downloads if allowed
- Confirm appointment button
- Request appointment button
