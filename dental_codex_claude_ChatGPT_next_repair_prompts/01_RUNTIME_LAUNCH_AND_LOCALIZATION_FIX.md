# Prompt 01 — Runtime Launch + Localization Generation Fix

## Mandatory Rules
- Read this entire prompt before editing.
- Do NOT skip any requirement.
- Be extremely careful and verify every item before finishing.
- Keep the change set small, focused, and limited to this prompt only.
- Reuse the existing architecture, naming, patterns, widgets, providers, services, repositories, permissions, routes, API contracts, and tests.
- Do NOT implement unrelated features.
- Do NOT do broad refactors unless this prompt explicitly asks for them.
- Do NOT create fake APIs, fake records, fake sync behavior, dummy data, fake UI workflows, or placeholder-only implementations.
- If a dependency/API/model/table is missing, either implement the real minimal contract required by this prompt or leave a precise TODO with the exact blocker and report it.
- Preserve existing working behavior.
- Preserve pending local offline changes and never overwrite pending/conflict/failed rows unless this prompt explicitly asks for conflict handling.
- After implementation, run the requested validation commands.
- Final response must include:
  1. Files changed.
  2. What was completed.
  3. What was intentionally not changed.
  4. Remaining TODOs/placeholders and exact reasons.
  5. Validation results.
  6. Remaining risks.

## Goal
Fix the Flutter runtime launch blocker related to localization generation and verify the app can start.

## Current Known Issue
One audit reported Flutter launch failure because:
- `lib/core/localization/l10n` was read-only for the active execution identity.
- generated localization file was missing: `lib/core/localization/generated/app_localizations.g.dart`

## Required Work
1. Inspect localization configuration:
   - `l10n.yaml`
   - `lib/core/localization/`
   - `lib/core/localization/l10n/`
   - generated localization exports/imports
   - `pubspec.yaml` localization settings if present.
2. Fix the root cause so localization generation works in the normal developer environment.
3. Ensure generated localization files are handled according to the project’s existing convention.
4. Do NOT change localization keys or translations unless required for generation.
5. Verify the app launches or at least builds far enough past localization generation.

## Validation
```bash
flutter gen-l10n
flutter analyze
flutter test
flutter run -d windows
```
If Windows target is unavailable:
```bash
flutter run -d chrome
```

## Final Report Extra Requirements
Include whether localization files were generated, whether Windows launch passed, and exact remaining launch error if any.
