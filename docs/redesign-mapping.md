# GoBarber redesign mapping

| template screen | app screen file | status (restyle / new) | data source (provider or repository) | notes |
|---|---|---|---|---|
| `client_bienvenue` | `lib/features/auth/welcome_screen.dart` | new | None | No welcome screen or local first-launch settings mechanism was found. UI needs local persistence; gap will be documented in code. |
| `gobarber_connexion` | `lib/features/auth/login_screen.dart` | restyle | `AuthProvider` / auth repository | Existing login and role routing remain intact. |
| `gobarber_explorer` | `lib/features/customer/explore_screen.dart` | restyle | `ShopProvider` | Customer explore marketplace. |
| `gobarber_d_tail_du_salon` | `lib/features/customer/shop_detail_screen.dart` | restyle | `ShopProvider`, `CatalogProvider` | Salon details, services, barbers. Barber taps will open the new barber profile. |
| `gobarber_profil_du_barbier` | `lib/features/customer/barber_profile_screen.dart` | new | `CatalogProvider`, `ShopProvider` | Opened from salon detail; booking launch carries the selected barber into `BookScreen`. |
| `gobarber_r_servation` | `lib/features/customer/book_screen.dart` | restyle | `CatalogProvider`, `AppointmentProvider` | Existing booking flow; preserve business rules and preselected barber. |
| `gobarber_mes_rendez_vous` | `lib/features/customer/appointments_screen.dart` | restyle | `AppointmentProvider`, `CatalogProvider` | Customer appointment list and status data. |
| `gobarber_mon_profil` | `lib/features/profile/profile_screen.dart` | restyle | `AuthProvider`, `UserProfileRepository`, `LocaleProvider` | Shared profile data and customer presentation. |
| `mon_salon_aper_u` | `lib/features/owner/owner_shell.dart` | restyle | `AppointmentProvider`, `CatalogProvider`, `AuthProvider` | Existing overview is owner shell tab index 0. Revenue and KPIs use current appointment/catalog data. |
| `mon_salon_agenda` | `lib/features/owner/owner_shell.dart` | restyle | `AppointmentProvider` | Existing agenda is owner shell tab index 1. |
| `mon_salon_barbiers` | `lib/features/owner/owner_shell.dart` | restyle | `CatalogProvider`, `InvitationProvider` | Existing barbers list is owner shell tab index 2 and lists catalog barbers; accepted barber employees sync into the catalog. Invitations remain a separate action via the person-add button. |
| `mon_salon_services` | `lib/features/owner/owner_shell.dart` | restyle | `CatalogProvider` | Existing services list is owner shell tab index 3. |
| `mon_salon_mon_profil` | `lib/features/profile/owner_profile_screen.dart` | new | `AuthProvider`, `UserProfileRepository`, `LocaleProvider`; salon data from existing shop/catalog sources where available | Owner-specific layout reuses profile data and adds salon code/link copy affordances where existing data allows. |

## Employee and platform-admin screens

These screens have no matching dedicated Stitch template. Restyle them with the shared owner theme and components, preserving role guards and existing behavior.

| app screen file | status | data source (provider or repository) | notes |
|---|---|---|---|
| `lib/features/employee/employee_shell.dart` | restyle | `AppointmentProvider`, `InvitationProvider`, `AuthProvider` | Employee daily schedule and accepted employment invitation. Reuse owner cards, badges, date controls, and navigation styling where applicable. |
| `lib/features/employee/accepted_invitation_card.dart` | restyle | `InvitationProvider` | Invitation status presentation within employee flow. |
| `lib/features/owner/employee_invitations_screen.dart` | restyle | `InvitationProvider` | Keep invitations as a distinct action/list separate from the salon barbers list. |
| `lib/features/platform_admin/platform_admin_shell.dart` | restyle | `OwnerApplicationProvider`, `AuthProvider` | Platform application review surface; reuse owner components without changing admin authorization. |
| `lib/features/platform_admin/users_management_screen.dart` | restyle | `UserProfileRepository` / existing providers | Preserve existing admin data access and guards. |
