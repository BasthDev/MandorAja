# MandorAja

Flutter mobile application (Client & Mandor) for **MandorAja**, built with a clean architecture following `PLAN.md` (v5.0) and automated unsigned debug iOS `.ipa` builds via GitHub Actions (`HOW_TO.md`).

## Project Structure

- `lib/core/` — Constants (Indonesia bounding box, business limits), integer milli-unit RAB calculator, `ServiceResult<T>`, theme, and phone formatter.
- `lib/models/` — Domain models (`ProjectModel`, `UserRole`, `ProjectStatus`).
- `lib/services/` — `SupabaseService` wrapping hardened RPCs and RLS-protected queries.
- `lib/features/` — `auth`, `client`, and `mandor` screens.
- `assets/splash.jpg` — MandorAja splash screen logo.
- `.github/workflows/build-ios-debug.yml` — Manual `workflow_dispatch` workflow to build an unsigned Debug `Runner.ipa` on `macos-latest`.
