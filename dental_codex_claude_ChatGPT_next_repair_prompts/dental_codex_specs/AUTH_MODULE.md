# Auth & Permissions Module Specification

## Goal
Implement secure authentication, session management, roles, permissions, branch access, doctor access, and permission-aware UI.

## Backend Requirements

### Tables
```text
users
roles
permissions
role_permission
user_branch
user_doctor_access
personal_access_tokens or jwt_sessions
audit_logs
```

### User Fields
```text
id
uuid
name
email
phone
password
avatar
status: active | inactive | blocked
role_id
last_login_at
last_login_ip
created_at
updated_at
deleted_at
```

### Role Fields
```text
id
uuid
name
description
is_system
created_at
updated_at
```

### Permission Format
Use permission keys:
```text
patients.view
patients.create
patients.update
patients.delete
appointments.view
appointments.create
appointments.update
appointments.delete
finance.view
finance.create
finance.update
finance.delete
reports.view
settings.manage
users.manage
sync.manage
```

### APIs
```http
POST /api/auth/login
POST /api/auth/logout
POST /api/auth/refresh
GET  /api/auth/me
GET  /api/roles
POST /api/roles
PUT  /api/roles/{id}
DELETE /api/roles/{id}
GET  /api/permissions
GET  /api/users
POST /api/users
PUT  /api/users/{id}
DELETE /api/users/{id}
```

### Security Rules
- Password hashing with Laravel Hash.
- Use Laravel Sanctum or JWT.
- Block inactive users.
- All protected routes require authentication.
- All sensitive routes require permission middleware.
- Log login, logout, failed login, role changes, permission changes.
- Do not expose password or sensitive tokens.

## Flutter Requirements

### Screens
- Login screen
- Forgot password placeholder
- Current user profile menu
- Users management screen
- Roles management screen
- Permissions matrix screen
- Access denied screen

### Login UX
- Clean Fluent UI card centered.
- Clinic logo placeholder.
- Email/phone field.
- Password field.
- Remember me.
- Online/offline session status.
- Loading state.
- Error state.

### Riverpod Providers
```text
authControllerProvider
authSessionProvider
currentUserProvider
permissionsProvider
rolesProvider
usersProvider
```

### Permission UI
Create `PermissionGate` widget:
```text
PermissionGate(
  permission: 'patients.create',
  child: AddPatientButton(),
)
```

### Offline Session
- Store encrypted session locally.
- Allow opening app offline if valid session exists.
- Mark user as offline mode.
- Restrict actions requiring server validation if needed.

## Done Criteria
- User can login/logout.
- Current user and permissions are loaded.
- UI hides unauthorized actions.
- Backend blocks unauthorized actions.
- Roles and users can be managed by admins.
- Audit logs are created for sensitive changes.
