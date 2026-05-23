# Notifications, Backup, and System Settings Module Specification

## Notifications

### Types
- Appointment reminder
- Payment due
- Installment due
- Lab work delayed
- Low stock
- Expiring inventory
- Asset maintenance due
- Sync conflict
- Backup failed
- New portal request

### Channels
- In-app
- Email
- WhatsApp link/manual first
- SMS later
- Push notifications later

### Tables
```text
notifications
notification_templates
notification_settings
```

## Backup

### Requirements
- Manual backup.
- Automatic daily backup.
- Backup database.
- Backup uploaded files metadata.
- Store backup locally and optionally on S3/MinIO.
- Restore from backup with admin permission.
- Backup logs.

### Tables
```text
backups
backup_logs
```

## Settings
Settings categories:
- Clinic profile
- Branches
- Currency
- Language
- Date/time format
- Working hours
- Invoice settings
- Receipt settings
- Dental chart colors
- Sync settings
- Backup settings
- Storage settings
- Notification templates
- Security settings

## Permissions
```text
settings.view
settings.update
backup.create
backup.restore
notifications.view
notifications.manage
```
