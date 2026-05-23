# Dental Clinic API

Laravel backend for the Dental Clinic ERP.

Implemented:

- Consistent API response envelope in `App\Support\ApiResponse`
- Base API controller helpers
- JSON exception rendering for API requests
- Pagination response metadata format
- Auth routes
- Sync routes
- Portal routes
- Permission middleware
- Base policy structure
- Audit log service
- Business module APIs for clinical, scheduling, finance, inventory, HR, assets, reports, notifications, backups, settings, and patient portal workflows
- Docker-ready assumptions for Nginx, PHP-FPM, PostgreSQL, Redis, and MinIO

## API Envelope

```json
{
  "success": true,
  "message": "OK",
  "data": {},
  "errors": null,
  "meta": {},
  "trace_id": "request-or-correlation-id",
  "server_time": "2026-05-14T00:00:00Z"
}
```

Paginated responses place pagination data under `meta.pagination`.

## Local Checks

```bash
composer test
php artisan route:list --path=api
```

## Local Environment and Secrets

Copy `.env.local.example` to `.env` for local development, then run
`php artisan key:generate`. Do not commit `.env`, SQLite databases, private
clinical attachments, generated reports, or backups. See
`LOCAL_ENVIRONMENT_SECURITY.md` for the full local security checklist.

## Local Database and Admin Login

For a repeatable development login, run migrations and seeders without wiping
existing data:

```bash
php artisan migrate
php artisan db:seed
```

The default seeded admin account is:

- Email: `admin@example.com`
- Password: `password`

Set `ADMIN_PASSWORD` in your local `.env` before running `php artisan db:seed`
to use a different development password. The `users.password` model cast hashes
the value during seeding, so it is not stored as plain text. Do not use
`migrate:fresh` unless you intentionally want to delete the current database.

## Docker Assumptions

The included `docker-compose.yml` is a development-ready baseline. Production
deployment should provide real secrets through the host environment or a secret
manager, keep `APP_DEBUG=false`, and mount persistent volumes for PostgreSQL,
Redis, MinIO, and Laravel storage.

## Production CORS

Set `CORS_ALLOWED_ORIGINS` in production to a comma-separated list of exact
frontend origins, for example `https://clinic.example-clinic.test`. The backend
fails closed in production when this value is missing and ignores `*` there.
Keep `SANCTUM_STATEFUL_DOMAINS`, `SESSION_DOMAIN`, and `APP_URL` aligned with
the same production hostnames.

## Password Recovery

Authenticated users can change their own password through
`POST /api/auth/change-password`. The endpoint requires the current password,
`password`, and `password_confirmation`; new passwords must be at least 10
characters and include uppercase, lowercase, numeric, and symbol characters.

Forgot-password emails are initiated with `POST /api/auth/forgot-password`.
Reset links use Laravel's named `password.reset` web route and include `token`
plus the `email` query parameter. A client reset screen or external web page
should collect those values and submit the final reset to
`POST /api/auth/reset-password` with `email`, `token`, `password`, and
`password_confirmation`. Configure `MAIL_*` values before enabling this in
production.

## Patient Portal Link Security

Patient portal access is currently token-link based. Plain tokens are returned
only at generation time and only a SHA-256 hash is stored. Tokens expire by
default, can be revoked, are rate limited on public routes, and every portal
view or appointment action is written to `portal_access_logs`. Portal payloads
are assembled from patient-facing summary fields only; internal notes are not
returned.

OTP is intentionally not enforced yet because the project does not currently
define a trusted SMS/email delivery channel, OTP challenge table, retry limits,
or recovery flow. The public `GET /api/portal/status` endpoint exposes this
decision under `capabilities.otp_verification` and lists the active controls
under `security_model`. Before using portal links for highly sensitive
production workflows, implement OTP with a verified delivery channel and keep
token expiry/revoke controls enabled.

## Production Queues and Report Exports

Report exports and scheduled reports are queue jobs. In production, do not use
`QUEUE_CONNECTION=sync` because large PDF/XLSX exports will run during the HTTP
request and can block users. Use an async queue driver such as Redis or database,
then run a queue worker, for example:

```bash
php artisan queue:work --queue=default --tries=2 --timeout=300
```

HTTP report filters are limited to a maximum 366-day date range. For larger
archives, split the range or create scheduled async exports.

## Financial Concurrency Checks

The default test profile uses in-memory SQLite, which is useful for regression
coverage but does not prove row-level lock behavior. Before enabling stricter
financial constraints on production data, run the audit and the financial
concurrency tests against the same database engine used in production, such as
PostgreSQL or MySQL:

```bash
php artisan finance:audit-data
php artisan test --filter=FinancialConcurrencyRegressionTest
```

The relevant services lock invoice, purchase, supplier, and document sequence
rows with `lockForUpdate()` inside transactions. On SQLite this lock is not a
true row-level production lock, so final go-live verification should use a real
PostgreSQL/MySQL test database with production-like connection settings.
