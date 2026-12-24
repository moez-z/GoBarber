# Employee invitation onboarding

## Product flow audit

- `lib/features/owner/owner_shell.dart` currently exposes a manual barber form through `add()`. The barber list renders `CatalogProvider.barbers`. The owner shell also listens for accepted barber invitations and requests a catalog sync.
- `lib/features/owner/employee_invitations_screen.dart` provides email entry, employee type selection, sending, invitation history and revocation controls. It loads invitations for the current salon.
- `lib/features/employee/employee_shell.dart` shows a read-only `AcceptedInvitationCard` after loading the employee's accepted invitation. The card displays salon and employee type.
- `EmployeeInvitation` contains salon ID, email, creation time, status, employee type and optional legacy barber and acceptance identifiers. The model displays pending, accepted and revoked states, with a seven-day validity window.
- `Barber` contains an ID, user ID, name, specialty, salon name and ID, email, active flag, rating and opening hours. `AppUser` contains ID, name, email, role and optional salon and barber IDs. The inspected `AppUser` model has no phone or photo fields.
- Appointments carry both `barberId` and `employeeId`. Existing records should retain those identifiers.

## Proposed product experience

1. Replace the manual add button and form with an invitation action using the existing invitation screen.
2. Show the employee list and pending invitations in separate sections. Show email, sent date, status and a cancel action for pending invitations.
3. Present pending invitations to the employee after sign-in, with accept and decline actions and readable loading, success and error states.
4. Refresh the employee list through the existing observable data flow when membership changes.
5. Keep legacy barber entries and their appointment references intact. Consider a “Sans compte” label for entries without a linked account. Do not silently migrate or delete records.

## Proposed UI files

- Change `lib/features/owner/owner_shell.dart`, `lib/features/owner/employee_invitations_screen.dart`, and `lib/features/employee/employee_shell.dart`.
- Restyle `lib/features/employee/accepted_invitation_card.dart` and create a pending invitation card if needed.
- Add French and Arabic labels in `lib/l10n/app_fr.arb` and `lib/l10n/app_ar.arb` as needed.

## UI test plan

- Verify the manual barber form is absent and the invitation action opens the invitation screen.
- Verify pending invitations and employees render in separate sections.
- Verify the employee invitation card exposes accept and decline actions and renders loading and error states.
- Verify a list update appears while the owner screen remains open.
- Verify legacy entries remain visible with their existing appointment references.

## Scope and review

This document covers the product UI only. Backend authorization and database security design require separate review. No implementation or data changes have been made. Stop here for review.
