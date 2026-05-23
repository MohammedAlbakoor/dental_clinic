# Advanced Dental Chart / Odontogram Module Specification

## Goal
The dental chart must be the central clinical feature, not a static drawing. It must show all teeth when entering a patient profile, allow selecting every tooth, recording problems, treatments, previous history, images, visits, and treatment plans.

## Main Requirement
When opening a patient profile, show a full interactive dental chart directly in the Dental Chart tab and optionally a compact summary on Overview.

## Visual Requirements
- Show upper and lower teeth.
- Support permanent and deciduous teeth.
- Use international tooth numbering.
- Tooth selection by click/tap.
- Multi-select teeth.
- Hover tooltip for each tooth.
- Selected tooth zoom/highlight animation.
- Status colors by condition.
- Fluent UI styling.
- Dark/light mode.
- RTL/LTR compatible.
- Smooth animation and clear clinical appearance.

## Tooth Surfaces
Each tooth can have surfaces:
```text
occlusal
mesial
distal
buccal
lingual
cervical
root
```

## Tooth Conditions
```text
healthy
caries
deep_caries
temporary_filling
filling
root_canal
pulpitis
crown
veneer
bridge
implant
extraction
missing
fracture
sensitivity
gingivitis
periodontal_pocket
abscess
orthodontic
tartar_cleaning
whitening
retreatment_needed
follow_up
```

## Status Colors
Default colors:
- Red: urgent problem
- Orange: treatment needed
- Green: completed treatment
- Blue: follow up
- Gray: missing/extracted
- Purple: cosmetic
- Yellow: temporary

Colors must be configurable from settings.

## Backend Tables

### dental_chart_items
```text
id
uuid
patient_id
tooth_number
dentition_type: permanent | deciduous
surface nullable
condition_code
status: current | planned | in_progress | completed | cancelled | historical
severity: low | medium | high | urgent
color
notes
visit_id nullable
treatment_plan_item_id nullable
doctor_id
created_by
updated_by
created_at
updated_at
deleted_at
sync_version
```

### tooth_events
```text
id
uuid
patient_id
tooth_number
event_type: diagnosis | treatment | image | xray | note | status_change | plan
old_value json nullable
new_value json nullable
visit_id nullable
doctor_id
amount nullable
notes
created_at
created_by
```

## APIs
```http
GET    /api/patients/{patientUuid}/dental-chart
POST   /api/patients/{patientUuid}/dental-chart/items
PUT    /api/dental-chart/items/{uuid}
DELETE /api/dental-chart/items/{uuid}
GET    /api/patients/{patientUuid}/teeth/{toothNumber}/timeline
POST   /api/patients/{patientUuid}/teeth/{toothNumber}/events
GET    /api/dental-chart/conditions
```

## UI Layout
Dental Chart Page/Tab:
- Top toolbar:
  - dentition selector permanent/deciduous
  - filter current/planned/completed
  - show/hide history
  - print/export
  - add diagnosis
  - add treatment
- Main area:
  - full odontogram
- Right side panel:
  - selected tooth details
  - condition list
  - timeline
  - related visits
  - related files/images
  - related treatment plan items
  - quick actions

## Tooth Side Panel
When clicking a tooth, open side panel with:
1. Tooth number and name
2. Current status
3. Current problems
4. Previous treatments
5. Planned treatments
6. Images and X-rays
7. Tooth timeline
8. Related appointments/visits
9. Financial summary for this tooth
10. Notes

## Quick Actions
- Add problem
- Add treatment
- Mark as completed
- Add image/X-ray
- Add note
- Add to treatment plan
- Create invoice item
- Print tooth report

## Hover Tooltip
On hover show:
- Tooth number
- Current condition
- Last treatment
- Last visit date
- Doctor
- Warning if follow-up needed

## Timeline
Each tooth has independent timeline:
- Date
- Event type
- Doctor
- Visit link
- Notes
- Images
- Cost if relevant

## Integration Rules
Dental chart links with:
- Visits
- Treatment plans
- Invoices
- Files/images
- Lab works
- Prescriptions if related
- Reports

## Offline Requirements
- Add/update chart items offline.
- Queue operations.
- Conflict resolution is critical.
- If two devices edit same tooth same field, create conflict.
- Show pending sync marker on changed tooth.

## Permissions
```text
dental_chart.view
dental_chart.create
dental_chart.update
dental_chart.delete
dental_chart.history.view
dental_chart.print
```

## Reports
Generate:
- Full dental status report
- Tooth-specific report
- Treatment plan visual report
- Before/after report
- PDF export

## Done Criteria
- All teeth visible.
- Each tooth selectable.
- Tooth conditions can be added.
- Previous work is visible.
- Tooth timeline works.
- Offline changes work.
- Sync-safe.
- UI is polished and clinical.
