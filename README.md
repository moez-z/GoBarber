# GoBarber (Flutter)

Roles: **customer**, **employee** (barber), **owner** (shop owner), **platformAdmin** (CEO).
Languages: French and Tunisian Arabic (derja, RTL). Currency: TND (stored as millimes).

## Run
```bash
flutter pub get
flutter gen-l10n            # generates lib/l10n/app_localizations*.dart
flutter run                 # or: flutter run -d chrome
```
Optional config (never commit real values; `env/*.json` is git-ignored):
```bash
copy env\dev.example.json env\dev.json
flutter run --dart-define-from-file=env/dev.json
```

## Firebase (project `barbershop-7b59b`, Spark plan)
`lib/firebase_options.dart` and `android/app/google-services.json` are generated and git-ignored.
After a fresh clone run once:
```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=barbershop-7b59b --platforms=android,web --android-package-name=tn.gobarber.app
```
Firebase is initialized at startup (`lib/core/firebase/firebase_bootstrap.dart`). In debug builds the log shows
`Firebase initialized: project=barbershop-7b59b` and a Firestore probe that must report
`permission-denied` (rules locked). The app still runs on mock data until Phase 2.2.

## Check
```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Structure
- `lib/core` config, errors, formatting (TND/date), theme, shared widgets, availability logic
- `lib/models` plain data classes (no passwords anywhere)
- `lib/data` repository interfaces + in-memory demo implementation (Firebase comes in Phase 2/3)
- `lib/providers` one ChangeNotifier per concern (auth, catalog, appointments, locale)
- `lib/features` screens per role
- `lib/l10n` ARB translation files (fr, ar)

## Authentication (Phase 2.2)
Real Firebase e-mail/password sign-in, registration (customers only), password reset, e-mail verification
reminder and persistent sessions. Passwords: 8+ characters with a letter and a digit. Every real account is a
**customer** unless their `users/{uid}` profile says otherwise (Phase 2.3, below).

## Profiles, roles and owner provisioning (Phase 2.3 / 2.4 / 2.5)

Full model: [`docs/security-model.md`](docs/security-model.md). Summary (Firestore, Spark plan):

- `platformAdmins/{uid}` the ONLY source of administrator power. Console-only; no client can write it.
- `users/{uid}` name, email, `role` and `shopId` (UI hints), created by the app as **customer** only.
- `ownerApplications/{uid}` one application per account (`pending` / `approved` / `rejected`, the last two terminal).
- `shops/{shopId}` PUBLIC (name, city, status) and `shops/{shopId}/private/profile` (ownerId, phone).
- `shops/{shopId}/employees/{uid}` explicit employee membership, created only by accepting an invitation.
- `shops/{shopId}/invitations/{id}` employee invitations (owner invites an e-mail; valid 7 days; single use).

Flow: "Vous gérez un salon ?" creates the account + a pending application (the user is still a
customer and sees a status screen). A platform admin approves in the admin screen; ONE atomic
batch writes the application, the public shop, the private profile and the user's owner role, and
`firestore.rules` accepts it only if all four agree. The applicant taps "Actualiser le statut"
(or signs in again) and lands in the owner app.

**One-time setup (platform administrator, Firebase Console only)**

1. Create Firestore in the console, then deploy the rules and indexes yourself after review:
   `firebase deploy --only firestore:rules,firestore:indexes`
2. Register your CEO account in the app (normal customer sign-up), and copy its **User UID**
   (Console > Authentication > Users).
3. Console > Firestore Database > **Start collection** `platformAdmins` > Document ID = that UID,
   add any one field (for example `createdAt` of type timestamp) > Save. Do this BEFORE
   deploying the Phase 2.5 rules, otherwise the CEO loses the admin screen.
4. Sign out and in again. The app now shows the platform admin screen. A `users.role` of
   `platformAdmin` (from the earlier setup instructions) is ignored and can stay or be reset to `customer`.

To revoke administrator power, delete that `platformAdmins/{uid}` document.

**Security tests** (Firebase Emulator Suite, disposable project `demo-gobarber`):

```
cd security-tests && npm install && cd ..
firebase emulators:exec --only firestore --project demo-gobarber "npm --prefix security-tests test"
```

**Employee invitations (Phase 2.6):** an owner taps the person-add icon, enters an e-mail and sends
the invitation. The invitee (signed in with that VERIFIED e-mail) opens the envelope icon, accepts,
and becomes an employee of that shop through one atomic batch. Deploy `firestore.indexes.json`
together with the rules: the invitee lookup is a collection-group query that needs it.
Removing or suspending an employee is not implemented yet (Phase 4).

## Demo mode (debug builds only)
One-tap demo accounts appear on the login screen only in Flutter **debug** builds (`AppConfig.demoEnabled` is
`kDebugMode && ENABLE_DEMO`, a compile-time constant, so release builds cannot enable it). Demo users have no
Firebase identity and no password: they only see in-memory demo data and can never access real Firestore data.
Disable them in debug with `--dart-define=ENABLE_DEMO=false`. Catalog and appointments are still in-memory until Phase 3.
