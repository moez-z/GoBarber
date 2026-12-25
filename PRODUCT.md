# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Customer discovery and appointment booking, and salon operations, are treated as co-primary product areas (inferred from the repository; this prioritization has not been explicitly confirmed). Customers look for salons, barbers, and services and manage appointments. Salon owners manage their salon, services, barbers, and agenda. Barbers use employee workflows for their work and appointments. Platform administrators review owner applications and handle platform-level administration.

## Product Purpose

GoBarber is a barbershop marketplace and operations app. It brings salon discovery and customer appointment workflows together with tools for owners and barbers to run day-to-day salon operations. Success means customers can find relevant salons and manage appointments while salon teams can maintain their catalog, staff, and schedule.

## Positioning

The repository supports a combined customer marketplace and salon-operations product, with role-based experiences for customers, employees, owners, and platform administrators. No stronger competitive differentiator is established in the available product copy or code; do not invent one.

## Operating Context

The app supports French and Tunisian Arabic, including right-to-left layouts. Prices are stored in TND millimes. It uses Provider for application state and can run with in-memory mock data or Firebase Authentication and Firestore repositories. Mock mode is enabled by default. Firebase mode reports unavailable errors instead of silently switching to mock repositories when Firebase is unavailable.

## Capabilities and Constraints

- Customer workflows include salon discovery, salon and barber profiles, appointment views, and booking UI.
- Owner workflows include salon setup and management, services, barbers, invitations, agenda, and owner profile. Employees join through verified-email invitations; owner applications are reviewed by platform administrators.
- Firebase customer appointment creation is implemented with a Firestore transaction that reserves slot-lock documents alongside the appointment. Firestore rules validate the booking and its slot locks. This is the repository's current implementation; it does not establish that Firebase resources are deployed or production-ready.
- Employee suspension/removal and additional scheduling and availability features are not implemented.
- Do not infer production readiness, deployed Firebase resources, or a competitive claim from the presence of UI or local mock flows.

## Brand Commitments

- Product name: GoBarber.
- The repository includes the GoBarber logo asset at `assets/images/gobarber_logo.png`.

## Evidence on Hand

- Product and operating constraints: `README.md`.
- Existing screens and workflows: `lib/features/` (auth, customer, employee, owner, platform_admin, and profile).
- Data models: `lib/models/`.
- French and Tunisian Arabic copy: `lib/l10n/app_fr.arb` and `lib/l10n/app_ar.arb`.
- Logo asset: `assets/images/gobarber_logo.png`.
- No customer testimonials, market benchmarks, or validated competitive positioning are provided in the repository; do not fabricate them.

## Product Principles

- Keep customer discovery and salon operations connected while respecting each user role.
- Preserve French and Tunisian Arabic support, including RTL behavior.
- Use existing domain data and repositories as the source of truth; do not present mock values as production data.
- Be explicit about unavailable workflows and backend constraints, especially customer booking in Firebase mode.
