# GoBarber V3 screen mapping

The V3 reference is the 16-screen pack from `stitch_barbershop_owner_dashboard_v3.zip`. Screenshots and `code.html` files were reviewed before implementation. The Flutter app uses role-based shells and `MaterialPageRoute` pushes rather than named routes for these screens; those routing and role checks remain the source of truth.

| Reference screen | Existing route / widget | Status | Data source | Notes and gaps |
|---|---|---|---|---|
| `gobarber_v3_connexion` | App auth gate → `LoginScreen` — `lib/features/auth/login_screen.dart` | Restyle | `AuthProvider` / auth repository, `LocaleProvider` | Preserve role choice, sign-in, registration and password-reset entry points and account-role rules. |
| `gobarber_v3_explorer` | `CustomerShell` → `ExploreScreen` — `lib/features/customer/customer_shell.dart`, `lib/features/customer/explore_screen.dart` | Restyle | `ShopProvider`, `CatalogProvider`, `AuthProvider` | Keep real shop data and existing search/filter behavior. Hide unavailable ratings, reviews, distance, notification and availability claims rather than using reference samples. |
| `gobarber_v3_d_tail_du_salon` | `ShopDetailScreen` — `lib/features/customer/shop_detail_screen.dart` | Restyle | `ShopProvider`, `CatalogProvider` | Keep existing shop, service and barber details. Do not fabricate ratings, opening state, reviews or time slots. |
| `gobarber_v3_barbier_r_servation` | `BarberProfileScreen` and `BarberBookingController` — `lib/features/customer/barber_profile_screen.dart`, `lib/features/customer/barber_booking_controller.dart` | Restyle | `CatalogProvider`, `AppointmentProvider`, `ShopProvider` | Profile and booking are one screen. Preserve current slot availability and confirmation rules. Firebase booking uses a transaction to create the appointment and slot locks; Firestore rules validate both. |
| `gobarber_v3_mes_rendez_vous` | `AppointmentsScreen` — `lib/features/customer/appointments_screen.dart` | Restyle | `AppointmentProvider`, `CatalogProvider` | Keep current upcoming/history and rebooking behavior; actions remain governed by appointment status and repository behavior. |
| `gobarber_v3_mon_profil` | Shared `ProfileScreen` — `lib/features/profile/profile_screen.dart` | Restyle | `AuthProvider`, `UserProfileRepository`, `LocaleProvider`, image upload service | Role-aware shared profile. Preserve profile editing, localization and existing photo upload integration. |
| `mon_salon_v3_aper_u` | `OwnerShell` tab 0 — `lib/features/owner/owner_shell.dart` | Restyle | `AppointmentProvider`, `CatalogProvider`, `AuthProvider` | Use live provider values. Hide revenue comparisons and any metric that cannot be computed from existing data. |
| `mon_salon_v3_agenda` | `OwnerShell` tab 1 — `lib/features/owner/owner_shell.dart` | Restyle | `AppointmentProvider`, `CatalogProvider` | Keep the existing selected-day, barber filter and appointment actions. |
| `mon_salon_v3_barbiers` | `OwnerShell` tab 2 — `lib/features/owner/owner_shell.dart` | Restyle | `CatalogProvider`, `InvitationProvider`, `AppointmentProvider` | Show catalog barbers, including accepted employees as they appear in the catalog. Keep invitations as the separate person-add action. Do not show pending invitations as barbers. |
| `mon_salon_v3_services` | `OwnerShell` tab 3 — `lib/features/owner/owner_shell.dart` | Restyle | `CatalogProvider` | Preserve existing service add/edit/delete actions and price formatting. |
| `mon_salon_v3_mon_profil` | Shared `ProfileScreen` owner variant — `lib/features/profile/profile_screen.dart` | Restyle | `AuthProvider`, `UserProfileRepository`, `LocaleProvider`, existing shop/catalog data where available | Keep owner identity and existing salon shortcut. No separate `OwnerProfileScreen` currently exists. |
| `mon_salon_v3_modifier_le_salon` | No full edit screen. `ShopLocationScreen` — `lib/features/owner/shop_location_screen.dart` — only covers map location. | New | `ShopProvider` / `ShopRepository` for supported location updates | A complete salon identity, contact, hours and gallery editor is missing. Inspect repository capabilities before implementing; do not invent fields or backend contracts. |
| `employ_v3_mon_planning` | `EmployeeShell` planning view — `lib/features/employee/employee_shell.dart` | Restyle | `AppointmentProvider`, `InvitationProvider`, `AuthProvider`, `CatalogProvider` | Keep appointment lifecycle actions and accepted invitation status. |
| `employ_v3_mon_planning_en_attente` | Pending appointment state in `EmployeeShell` — `lib/features/employee/employee_shell.dart` | Restyle | `AppointmentProvider`, `InvitationProvider` | Same screen as planning with pending state, not a separate route. Preserve confirm/refuse behavior and confirmation safeguards. |
| `employ_v3_mon_profil` | Shared `ProfileScreen` employee variant — `lib/features/profile/profile_screen.dart` | Restyle | `AuthProvider`, `UserProfileRepository`, `LocaleProvider`, image upload service | Keep employee profile and role-specific read-only account information. |
| `employ_v3_mes_r_alisations` | No employee portfolio screen or portfolio data model/repository found. | New | None found | Portfolio gallery, categories, upload and deletion are not present. Do not build dead controls or invent data/backend; retain this gap in the final report unless an existing supported data source is found during implementation. |

## Other existing screens

Authentication registration, owner registration/status, password reset, invitation flows, employee invitations, shop location editing, and platform-admin screens are outside the 16 references. Preserve their behavior and role guards, and align their presentation with the shared V3 theme/components where appropriate. Platform-admin screens remain `lib/features/platform_admin/platform_admin_shell.dart` and `lib/features/platform_admin/users_management_screen.dart`.

## Preserved implementation constraints

- Provider, existing repositories, models, routes and Firestore contracts remain unchanged.
- Firebase customer booking uses a transaction-backed slot-lock flow validated by Firestore rules. No Cloud Functions, paid services, rule changes or deployments are part of the redesign phase.
- Keep Cloudinary photo upload and toastification notifications.
- Do not ship reference names, prices, revenue, ratings, dates, addresses or photography as app data.
- Client navigation is Explorer, RDV, Profil. Owner navigation is Aperçu, Agenda, Équipe, Tarifs. Employee navigation is Planning and Profil unless a real portfolio feature already exists.
- French and Tunisian Arabic remain supported; preserve true RTL layout.
