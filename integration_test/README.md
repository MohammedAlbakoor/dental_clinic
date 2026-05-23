# Critical Flutter Integration Smoke Tests

These tests are intentionally limited to app boot and public login rendering so
they can run in CI without seeded clinic data or a live backend.

Run:

```bash
flutter test integration_test
```

Authenticated end-to-end flows for creating patients, visits, treatment plans,
invoices, payments, and timeline checks need a seeded backend URL and stable test
credentials. Those flows should be added here once the CI environment can provide
an isolated backend database per run.
