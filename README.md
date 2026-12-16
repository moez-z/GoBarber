# GoBarber

GoBarber is a Flutter barbershop booking marketplace. Roles are customer, employee (barber), owner, and platform administrator. The interface supports French and Tunisian Arabic (RTL); prices are stored in TND millimes.

## Current implementation

- Provider remains the application state architecture. Firebase Authentication and Firestore are selected through `AppDependencies`.
- Mock mode is enabled by default. It uses in-memory catalog, shops, and appointments; demo accounts are debug-only.
- Firebase mode uses Firebase Authentication, Firestore identity and invitation workflows, active public shops, shop-scoped barber/service catalogs, and scoped appointment reads/status changes. It does not silently switch to mock repositories if Firebase is unavailable; the UI reports an unavailable error.
- Owner applications are reviewed by a platform administrator. Employees join through a verified-email invitation and an atomic invitation/membership/profile batch.
- Firebase client booking is deliberately disabled. Appointment creation is denied by both the repository and Firestore rules until a trusted atomic reservation service prevents overlapping bookings. Do not enable customer booking or advertise production booking as ready.
- Employee suspension/removal and additional scheduling/availability features remain unimplemented.

## Run in mock mode

```powershell
flutter pub get
flutter gen-l10n
flutter run
```

`USE_MOCK_DATA` defaults to `true`. Optional compile-time configuration can be passed with `--dart-define-from-file`:

```powershell
Copy-Item env/dev.example.json env/dev.json
flutter run --dart-define-from-file=env/dev.json
```

Keep real configuration values out of version control. Debug demo accounts are enabled only when `ENABLE_DEMO` is true; use `--dart-define=ENABLE_DEMO=false` to hide them.

## Run with Firebase

The project uses Firebase project `barbershop-7b59b` on the Spark plan. `lib/firebase_options.dart` and `android/app/google-services.json` are generated and ignored. After cloning, configure Firebase for the existing Android application ID `tn.gobarber.app` (do not create another Firebase project):

```powershell
dart pub global activate flutterfire_cli
flutterfire configure --project=barbershop-7b59b --platforms=android,web --android-package-name=tn.gobarber.app
flutter run --dart-define=USE_MOCK_DATA=false
```

Firebase initialization is required for Firebase mode. If its configuration or initialization fails, the app presents unavailable errors instead of using mock data. Create Firestore and review `firestore.rules` and `firestore.indexes.json` before any deployment. The invitation collection-group query and appointment list queries require the composites recorded in `firestore.indexes.json`; local emulator tests do not publish or validate production indexes. The rules and indexes have not been deployed by this work.

### Appointment tracking and reminders

The customer queue estimate counts checked-in appointments earlier on the same barber's schedule. Queue documents contain only barber ID and start time. The 30-minute push reminder is sent by a scheduled Cloud Function and requires the Firebase project to use the Blaze plan. Web push additionally needs the Firebase Web Push certificate's VAPID key in `FIREBASE_WEB_VAPID_KEY`; set it in your ignored `env/dev.json` before building for web.

After confirming the target project and enabling billing, deploy the backend with:

```powershell
firebase deploy --only firestore:rules,firestore:indexes,functions --project barbershop-7b59b
```

This code change does not deploy Firebase resources or enable billing.

### First administrator and owner approval

See [`docs/security-model.md`](docs/security-model.md) for the authority model. `platformAdmins/{uid}` is console-managed and is the only source of administrator authority. An owner applies in the app; a platform administrator approves the application through the app. The approval is a single atomic Firestore batch that creates the active shop/private owner profile and promotes the applicant. Owners can then manage public barbers/services and invite staff. The invitation is addressed to a verified email and acceptance atomically promotes the invitee and creates the employee membership.

## Firebase Emulator Suite

`firebase.json` configures Firestore on port `8185`, Auth on `9099`, and the Emulator UI. Security tests use the isolated demo project and Firestore emulator; they never target the production project:

```powershell
npm --prefix security-tests install
firebase emulators:exec --config firebase.json --only firestore --project demo-gobarber "npm --prefix security-tests test"
```

The Flutter app is not automatically redirected to the emulators. Do not sign the app into production while expecting emulator data or emulator rule coverage.

## Validation commands

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
npm --prefix security-tests install
firebase emulators:exec --config firebase.json --only firestore --project demo-gobarber "npm --prefix security-tests test"
flutter build apk --debug
```

Validate Firebase JSON files with PowerShell:

```powershell
Get-Content firebase.json -Raw | ConvertFrom-Json | Out-Null
Get-Content firestore.indexes.json -Raw | ConvertFrom-Json | Out-Null
```

## Project layout

- `lib/core`: configuration, errors, formatting, theme, and shared widgets
- `lib/models`: domain data classes
- `lib/data`: repository interfaces and memory/Firebase implementations
- `lib/providers`: Provider state holders
- `lib/features`: customer, employee, owner, admin, and authentication screens
- `lib/l10n`: French and Arabic localization resources
- `firestore.rules`, `firestore.indexes.json`: backend authorization and query indexes
- `security-tests`: Firestore Emulator rules tests

## Deployment restrictions

Review the rules/indexes and Firebase project before deploying. No Firebase rules, indexes, application build, or app release are deployed by this repository change. Booking remains disabled; the Firestore emulator tests intentionally verify that overlapping and non-overlapping client booking attempts are both rejected until atomic server-side reservation is implemented and verified.
