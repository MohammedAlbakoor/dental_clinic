# Employees, Doctors, Payroll, and Commissions Module Specification

## Goal
Manage doctors, employees, working hours, salaries, attendance, commissions, and doctor performance.

## Tables
```text
doctors
employees
employee_attendance
employee_leaves
payrolls
payroll_items
doctor_commission_rules
doctor_commissions
doctor_working_hours
```

## Doctor Fields
```text
id
uuid
user_id nullable
name
specialty
phone
email
color
commission_type: percentage | fixed | per_service
commission_value
status
created_at
updated_at
```

## Employee Fields
```text
id
uuid
user_id nullable
name
phone
email
job_title
salary
hire_date
branch_id
status
created_at
updated_at
```

## Features
- Doctor profile.
- Doctor schedule.
- Doctor calendar color.
- Doctor commission rules.
- Doctor revenue report.
- Employee attendance.
- Leaves.
- Payroll.
- Advances and deductions.
- Salary receipts.

## Screens
- DoctorsList
- DoctorProfile
- DoctorSchedule
- DoctorCommissions
- EmployeesList
- EmployeeProfile
- AttendancePage
- PayrollPage

## Permissions
```text
doctors.view
doctors.create
doctors.update
employees.view
employees.create
employees.update
payroll.view
payroll.manage
commissions.view
commissions.manage
```
