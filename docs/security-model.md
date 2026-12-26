# GoBarber security model (Firestore)

The source of truth is `firestore.rules`. Screens that are hidden in the app are a convenience,
never security. Tests: `security-tests/` (Firebase Emulator Suite, project `demo-gobarber`).

## Who can do what

| Actor | Authority source | Can |
|---|---|---|
| Anonymous | none | read ACTIVE shop documents and active public barber/service catalogs only |
| Customer | signed in, `users/{uid}` | create/read own profile, edit own name and language, submit ONE owner application, read own application |
| Shop owner | `users/{uid}` says owner of `shopId` **and** `shops/{shopId}/private/profile.ownerId == uid` | read their own shop even if suspended; edit own shop's public name/city/photos/address/map pin; manage that active shop's public barber/service catalog; publish their photo to their own linked barber card; read its private employee roster; invite employees and revoke pending invitations |
| Employee | explicit active `shops/{shopId}/employees/{uid}` membership plus matching employee user profile | read their own membership and appointments assigned to themselves in their shop; update only the photo on their own linked active barber card; no colleague membership access |
| Platform administrator | existence of `platformAdmins/{uid}` | read users, applications, private profiles, every shop (active or suspended) and employee records across shops; review applications; suspend/reactivate shops |

`users.role` and `users.shopId` are **UI/navigation hints** read by the Flutter app to choose a
screen. The rules never grant platform-admin power from them, and owner power additionally needs
the private profile to agree. Employee power needs an active membership document and matching
employee role/shop profile.

## Platform administrators

`platformAdmins/{uid}` can be created, changed or deleted **only in the Firebase Console** (which
bypasses rules). No client, including an administrator, can write it. A signed-in user can read
only their own record; it is how the app learns whether they are an administrator. Deleting the
document revokes the privilege immediately (rules) and at the next sign-in/refresh (UI).

## Data layout

```
platformAdmins/{uid}                   console-only authority record
users/{uid}                            name, email, role (hint), shopId (hint), languageCode, photoUrl, createdAt
ownerApplications/{uid}                one per account; pending -> approved | rejected (terminal)
shops/{shopId}                         PUBLIC: name, city, photoUrls, address/map, status ('active' | 'suspended'), createdAt
shops/{shopId}/private/profile         PRIVATE: ownerId, applicationUid, phone, createdAt
shops/{shopId}/employees/{uid}         membership: userId, status, invitationId, createdAt (created only by invitation acceptance)
shops/{shopId}/invitations/{id}         email, role ('employee'), status, createdBy, createdAt (server time)
shops/{shopId}/barbers/{barberId}      PUBLIC active barber profile and optional photoUrl; no email address
shops/{shopId}/services/{serviceId}    PUBLIC active service name, duration and price
shops/{shopId}/privateStaff/{staffId}  PRIVATE owner-only email-to-barber mapping
appointments/{appointmentId}            private booking record; customer, owner, assigned employee, or admin reads
```

## Shop status values and visibility

`shops/{shopId}.status` is exactly `'active'` (listed in the marketplace) or `'suspended'`
(hidden from the public). Shops are created `active` by the approval batch.

* Anyone can read an active shop; a suspended shop is readable only by its verified owner and by
  platform administrators.
* **Rules are not filters.** Marketplace code must query
  `where('status', '==', 'active')`; an unfiltered `shops` query is refused for everyone except
  administrators. Owners can `get` their own (even suspended) shop but cannot list-query for it.
* Only a platform administrator can change `status`, and that permission covers the `status`
  field alone (not name, city, location, photos, owner identity or the private profile). Owners can
  edit name and city, set up to six validated Cloudinary photo URLs, or set the address and map
  coordinates together (valid address text and geographic coordinate ranges). Shops cannot be deleted.
* A linked active barber may update only the Cloudinary `photoUrl` on their own active public barber
  card. The employee's full user document remains unreadable to customers and other staff.

## Owner approval: one atomic four-write batch

An administrator approves an application with a single batch:

1. `ownerApplications/{uid}`: `pending -> approved`, `shopId`, `reviewedBy`, `reviewedAt`
2. `shops/{shopId}`: public document (name, city copied from the application)
3. `shops/{shopId}/private/profile`: `ownerId`, `applicationUid`, `phone`
4. `users/{uid}`: `role: owner`, `shopId`

Each write's rule inspects the **post-batch** state of the others with `getAfter()`:

* the application (hub) requires the shop, profile and user to exist with the same `shopId`, the
  same applicant and the application's own name/city/phone;
* the shop, profile and user each require the application to be `pending` before the batch and
  `approved` with the same `shopId` after it.

Identity checks inside those rules: the application's `uid` field must equal its document path,
the promoted user's e-mail must equal the application's e-mail, and the profile's `ownerId` and
`applicationUid` must equal that same uid. So any batch missing a write, or with a mismatched id
or detail, fails as a whole. Rejection is a
single application update. Approved and rejected are terminal: nobody can change, reopen,
re-submit or delete an application (reopening is deliberately not implemented).

Access calls: each of the four rules reads at most 4 other documents (16 calls for the batch,
Firestore's limit is 20 for batched writes). Keep that in mind before adding checks.

## Employee invitations (Phase 2.6)

1. **Invite.** The verified owner of an *active* shop creates `shops/{shopId}/invitations/{id}` with a
   lower-case e-mail (not their own), `status: 'pending'`, `role: 'employee'`, `createdBy` = their uid
   and a server-set `createdAt`. There is no client-supplied expiry: an invitation is valid for
   **7 days after `createdAt`**, checked by the rules at acceptance.
2. **Revoke.** The owner can move a pending invitation to `revoked` (final).
3. **Discover.** The invitee runs
   `collectionGroup('invitations').where('email', '==', <own e-mail>).where('status', '==', 'pending')`.
   Only a **verified** e-mail can read invitations addressed to it. This needs the collection-group
   index overrides in `firestore.indexes.json` (deploy them with the rules).
4. **Accept: one atomic three-write batch** by the invitee: invitation `pending -> accepted`
   (`acceptedBy`, `acceptedAt`), membership `shops/{shopId}/employees/{uid}` (`status: 'active'`,
   `invitationId`), and `users/{uid}` customer -> employee with the shop's id. Hub: the invitation
   update checks the membership and promoted user (and that the shop is active, the e-mail matches
   and the window has not passed). Spokes: the membership and the user each check the invitation
   before/after the batch. 9 access calls for the batch (limit 20).

Properties: invitations are single-use and final once accepted or revoked; nobody can make
themselves an employee by editing their own role; only plain customers can accept (owners,
employees and admins cannot), so a person belongs to **one shop** for now; memberships cannot be
updated or deleted by any client yet (suspending/removing employees arrives with Phase 4).

## Catalog and appointments

* Active public catalogs are nested under `shops/{shopId}`. Owner writes are shop-scoped and
  deactivation is a soft update; public barber records never contain email addresses. The owner's
  email-to-barber mapping is kept under `privateStaff`.
* Appointment reads are scoped by the authenticated customer's uid, verified shop owner, assigned
  active employee membership, or platform-admin authority. Clients can only update status using
  allowed transitions. Appointment creation and deletion are denied.
* **Booking is intentionally disabled.** Firestore rules cannot safely prevent arbitrary overlapping
  time intervals by checking existing documents, and the app has no trusted transaction-backed
  reservation service. Both Firebase repository and rules deny customer booking. A read-then-write
  availability check is not safe against concurrent requests. Do not enable booking until a
  server-authoritative atomic slot reservation is designed and concurrency-tested.
* Appointment indexes are listed in `firestore.indexes.json`. Emulator rules tests validate
  authorization behavior, not production index deployment.
* Features still not implemented include employee suspension/removal, trusted atomic booking,
  schedule management, payments, and push notifications. Features needing server secrets or
  trusted coordination require a server-side component (Cloud Functions would require Blaze).

## Running the security tests

```
npm --prefix security-tests install
firebase emulators:exec --config firebase.json --only firestore --project demo-gobarber "npm --prefix security-tests test"
```

`firebase.json` uses Firestore port 8185, Auth port 9099, and the Emulator UI. Requires Firebase
CLI and Java (first run downloads the Firestore emulator). Tests use only `demo-gobarber`; they do
not deploy rules/indexes or touch production data. The Flutter app itself is not redirected to the
emulator automatically.
