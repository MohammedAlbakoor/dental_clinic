# Assets Module Specification

## Goal
Manage clinic assets such as dental chairs, X-ray devices, sterilizers, compressors, computers, furniture, and maintenance schedules.

## Tables
```text
assets
asset_categories
asset_maintenance
asset_depreciation
```

## Asset Fields
```text
id
uuid
branch_id
category_id
name
serial_number
purchase_date
purchase_price
supplier_id nullable
warranty_until nullable
location
status: active | maintenance | retired | broken
notes
created_at
updated_at
deleted_at
sync_version
```

## Features
- Add/edit asset.
- Track warranty.
- Maintenance schedule.
- Maintenance alerts.
- Maintenance cost.
- Depreciation calculation.
- Asset status history.

## Screens
- AssetsList
- AssetDetails
- AddAsset
- MaintenanceCalendar
- MaintenanceReports

## Permissions
```text
assets.view
assets.create
assets.update
assets.delete
assets.maintenance.manage
```
