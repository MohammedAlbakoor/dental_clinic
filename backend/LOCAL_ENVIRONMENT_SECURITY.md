# Local Environment and Private Data

This backend uses a local `.env` file for runtime secrets. Do not commit or share
that file.

## Local setup

1. Copy `.env.local.example` to `.env`.
2. Run `php artisan key:generate`.
3. Set local database values. For SQLite, keep `DB_DATABASE=database/database.sqlite`.
4. Run migrations and seeders as needed.

Keep local debug disabled by default:

```env
APP_DEBUG=false
LOG_LEVEL=warning
```

Enable debug mode only for short local debugging sessions, then switch it back
before sharing logs or screenshots.

## Production setup

- Use `.env.example` or `.env.production` as a checklist only.
- Generate a unique production `APP_KEY`; never reuse a local key.
- Replace every placeholder password or object-storage credential.
- Keep `APP_DEBUG=false`.
- Use private object storage for clinical attachments, generated reports, and
backups.
- Do not create public web-server symlinks or copies for `storage/app/private`.
  Laravel `storage:link` must point only to `storage/app/public`.

## Private files

The following paths are local/private and must not be committed, copied into
Docker images, or shared as project source:

- `storage/app/private/clinical_attachments`
- `storage/app/private/reports`
- `storage/app/private/backups`
- `public/private` or `public/public` if those folders are created by local
tools; they must not contain patient files, reports, backups, or copied storage
contents.
- `database/*.sqlite`
- `.env` and `.env.*` files, except the committed examples

If any `.env`, clinical attachment, report, backup, or SQLite database has been
shared outside the trusted local machine, treat it as exposed: rotate secrets,
regenerate the app key if appropriate, revoke affected portal tokens, and move
patient files to a controlled private storage location.
