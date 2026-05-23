# Laravel Backend Foundation Contract

This directory intentionally documents backend assumptions only. The Laravel
backend foundation is reserved for the next implementation prompt.

## Expected Laravel Structure

```text
app/
  Models/
  Http/
    Controllers/Api/
    Requests/
    Resources/
  Services/
  Repositories/
  Policies/
  Actions/
  Events/
  Listeners/
  Jobs/
  Observers/
  Support/
    ApiResponse.php
    Sync/
    Audit/
    Permissions/

database/
  migrations/
  seeders/
  factories/

routes/
  api.php
  auth.php
  sync.php
  portal.php
```

## Base API Response Format

All REST endpoints should return a consistent JSON envelope:

```json
{
  "success": true,
  "message": "Operation completed.",
  "data": {},
  "errors": null,
  "meta": {},
  "trace_id": "request-or-correlation-id",
  "server_time": "2026-05-14T00:00:00Z"
}
```

Validation failures should keep `success` false and place field-level messages
under `errors`. Paginated responses should place pagination details under
`meta.pagination`. Public identifiers should use UUIDs, while internal database
IDs remain server-private.
