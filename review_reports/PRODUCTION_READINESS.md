# Production Readiness Report

Date: 2026-05-18

Scope: production stack, security hardening, health checks, queue/storage readiness, and backup restore drill. Feature logic for patients, appointments, invoices, and clinical workflows was not changed.

## Passed

- Laravel production baseline exists:
  - Docker Compose includes PHP-FPM, Nginx, PostgreSQL, Redis, and MinIO.
  - Docker PHP image installs `pdo_pgsql` and now installs/enables `redis`.
  - Queue worker service is defined for Redis queue processing.
  - Scheduler service dispatches due backup/report processing commands every minute.
  - Container `bootstrap/cache` is isolated from the bind-mounted source tree so local dev package discovery cannot break production Artisan commands.
- `.env.example` is production-oriented and contains no real secrets:
  - `APP_ENV=production`
  - `APP_DEBUG=false`
  - `DB_CONNECTION=pgsql`
  - `CACHE_STORE=redis`
  - `QUEUE_CONNECTION=redis`
  - `SESSION_DRIVER=redis`
  - CORS uses an explicit allow-list placeholder.
- Health endpoint now checks:
  - database connectivity
  - default storage writable/readable/delete path
  - cache put/get/delete
  - queue connection configuration
- Backup drill is covered by tests:
  - creates a backup
  - verifies backup file exists
  - validates backup contents/checksum
  - rejects restore without confirmation
  - restores from backup in test mode
  - rejects restore for users without `backups.restore`
- Sensitive file downloads remain behind authenticated API routes:
  - clinical attachment downloads use controller authorization route flow.
  - invoice attachment downloads use controller route flow.
  - report export downloads use controller route flow.
- Local Docker production drill was executed successfully:
  - PostgreSQL 16 container started with localhost-only port binding.
  - Redis 7 container started with localhost-only port binding.
  - MinIO started with localhost-only API/console bindings.
  - All Laravel migrations ran successfully against PostgreSQL.
  - Required seed data was inserted.
  - `/api/health` returned `ok` for database, S3 storage, Redis cache, and Redis queue.
  - Redis cache put/get/delete returned `ok`.
  - S3/MinIO write/read/delete returned `ok`.
  - Redis queue worker processed scheduled backup/report jobs.
  - A backup was queued, written to MinIO/S3, validated, then restored in merge mode successfully.
  - Backup file verified in MinIO at `backups/2026/05/backup_20260518_130454_019e3b30-80d0-7138-9343-318026417852.json`.

## Still Not Production-Proven Locally

- Real production DNS, TLS, firewall rules, and managed service credentials cannot be proven from this local machine.
- Real production CORS/session/Sanctum domains still require the final deployed frontend/API hostnames.
- Clinical/invoice/report domain file writes are still hardcoded to `local` in these paths:
  - clinical attachments: `DentalChartService`
  - invoice attachments: `InvoiceController`
  - report exports: `ReportExportService`
- Composer now locks `league/flysystem-aws-s3-v3`, and backups/default storage were exercised against MinIO/S3. Moving clinical/invoice/report write paths from `local` to configured private disks should be handled as a separate focused storage migration, because it changes feature storage behavior.

## Needs Manual Setup

1. Generate real secrets on the production host:

```bash
cp .env.example .env
php artisan key:generate --force
```

2. Replace all placeholders:

```text
APP_URL
DB_PASSWORD
SESSION_DOMAIN
SANCTUM_STATEFUL_DOMAINS
CORS_ALLOWED_ORIGINS
MAIL_* credentials
AWS_* credentials if object storage is enabled
MINIO_ROOT_PASSWORD if using bundled MinIO
```

3. Run migrations and seed required roles/permissions:

```bash
php artisan config:clear
php artisan migrate --force
php artisan db:seed --force
```

4. Start production services:

```bash
APP_ENV_FILE=.env.production docker compose --env-file .env.production up -d --build
docker compose exec api php artisan config:cache
docker compose exec api php artisan route:cache
docker compose exec api php artisan view:cache
```

5. Run queue workers and scheduled processing:

```bash
docker compose logs -f queue
docker compose logs -f scheduler
```

6. Run a real backup restore drill on staging before using a real clinic database:

```bash
curl -H "Authorization: Bearer <admin-token>" -X POST https://api.example-clinic.test/api/backups
curl -H "Authorization: Bearer <admin-token>" -X POST https://api.example-clinic.test/api/backups/<uuid>/validate
curl -H "Authorization: Bearer <admin-token>" -X POST https://api.example-clinic.test/api/backups/<uuid>/restore \
  -H "Content-Type: application/json" \
  -d '{"mode":"merge","backup_uuid":"<uuid>","confirm_backup_uuid":"<uuid>"}'
```

## Exact Verification Commands

```bash
php artisan test --filter=Backup
php artisan test --filter=Health
php artisan config:clear
php artisan route:list --path=api
vendor/bin/pint --test
APP_ENV_FILE=.env.production docker compose --env-file .env.production config
```

## Risks Before Real Clinic Use

- Object storage is not fully productionized for clinical/invoice/report files because domain write paths still use `local`. Backups can target configured disks, but clinical file storage needs a focused storage migration prompt.
- Production CORS/session/Sanctum values must match the deployed frontend domains exactly.
- Keep PostgreSQL, Redis, and MinIO bound to private interfaces. The compose defaults bind host ports to `127.0.0.1`.
- Use external managed PostgreSQL/Redis/object storage for real production if possible, with encrypted backups and rotation.
