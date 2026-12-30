// GoBarber Firestore security-rule tests (Phase 2.5).
// Run from the repo root:
//   cd security-tests && npm install
//   cd .. && firebase emulators:exec --only firestore --project demo-gobarber "npm --prefix security-tests test"
// (project id `demo-gobarber` is a disposable demo project: nothing touches production.)
import { before, after, beforeEach, describe, it } from "node:test";
import { readFileSync } from "node:fs";
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";
import {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  collectionGroup,
  query,
  runTransaction,
  where,
  orderBy,
  writeBatch,
  serverTimestamp,
} from "firebase/firestore";

const PROJECT_ID = "demo-gobarber";
const RULES = readFileSync(
  new URL("../firestore.rules", import.meta.url),
  "utf8",
);

// ----------------------------------------------------------------------------- fixtures
const U = {
  customer: "cust1", // plain customer
  newbie: "newbie", // signed in, has NO profile yet
  applicant: "appl1", // customer with a PENDING application
  ownerA: "ownerA", // verified owner of shopA
  ownerB: "ownerB", // verified owner of shopB
  ownerS: "ownerS", // verified owner of shopSusp (a SUSPENDED shop)
  forger: "forger", // users doc claims owner of shopA, but is NOT its owner
  empA: "empA", // active employee of shopA
  empSusp: "empSusp", // suspended employee of shopA
  empB: "empB", // active employee of shopB
  admin: "admin1", // has platformAdmins/admin1 (and deliberately NO users doc)
  fakeAdmin: "fakeAdmin", // users.role == 'platformAdmin' but NO platformAdmins record
  stranger: "stranger",
  // Phase 2.6 (employee invitations). Customers whose e-mail an invitation is addressed to:
  invitee: "invitee", // pending, valid invitation 'inviteOk' to shopA
  oldInvitee: "oldinvitee", // invitation older than 7 days
  revInvitee: "revinvitee", // invitation already revoked
  doneInvitee: "doneinvitee", // invitation already accepted
  legacyInvitee: "legacyinvitee", // legacy invitation without employeeType
  suspInvitee: "suspinvitee", // invitation to a SUSPENDED shop
};

const APP = {
  uid: U.applicant,
  ownerName: "Salah Ben Ali",
  email: `${U.applicant}@test.com`,
  shopName: "Barber King",
  city: "Tunis",
  phone: "+21620123456",
  status: "pending",
};

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: RULES },
  });
});
after(async () => {
  await env.cleanup();
});

/** Firestore as a signed-in user (the e-mail claim matches `<uid>@test.com`). */
const as = (uid) =>
  env.authenticatedContext(uid, { email: `${uid}@test.com` }).firestore();
const anon = () => env.unauthenticatedContext().firestore();
/** Signed in with a VERIFIED e-mail (needed to accept invitations). */
const asV = (uid) =>
  env
    .authenticatedContext(uid, {
      email: `${uid}@test.com`,
      email_verified: true,
    })
    .firestore();

/** Runs a callback with security rules DISABLED (how seed data / console edits are made). */
const privileged = async (fn) => {
  // NB: withSecurityRulesDisabled() does not return the callback's value, so capture it here.
  let result;
  await env.withSecurityRulesDisabled(async (ctx) => {
    result = await fn(ctx.firestore());
  });
  return result;
};

const invitation = (db, shopId, id, uid, extra = {}) =>
  setDoc(doc(db, "shops", shopId, "invitations", id), {
    shopId,
    email: `${uid}@test.com`,
    employeeType: "barber",
    role: "employee",
    status: "pending",
    createdBy: U.ownerA,
    createdAt: new Date(),
    ...extra,
  });

async function seed() {
  await privileged(async (db) => {
    const user = (uid, role = "customer", shopId = null, extra = {}) =>
      setDoc(doc(db, "users", uid), {
        name: uid,
        email: `${uid}@test.com`,
        role,
        shopId,
        ...extra,
      });
    await Promise.all([
      user(U.customer),
      user(U.applicant),
      user(U.stranger),
      user(U.ownerA, "owner", "shopA"),
      user(U.ownerB, "owner", "shopB"),
      user(U.ownerS, "owner", "shopSusp"),
      user(U.forger, "owner", "shopA"),
      user(U.empA, "employee", "shopA", { barberId: "barberA" }),
      user(U.empSusp, "employee", "shopA"),
      user(U.empB, "employee", "shopB"),
      user(U.fakeAdmin, "platformAdmin"),
      user(U.invitee),
      user(U.oldInvitee),
      user(U.revInvitee),
      user(U.doneInvitee),
      user(U.suspInvitee),
      user(U.legacyInvitee),
      setDoc(doc(db, "platformAdmins", U.admin), { createdAt: new Date() }),

      setDoc(doc(db, "shops", "shopA"), {
        name: "Shop A",
        city: "Sfax",
        status: "active",
      }),
      setDoc(doc(db, "shops", "shopB"), {
        name: "Shop B",
        city: "Sousse",
        status: "active",
      }),
      setDoc(doc(db, "shops", "shopPending"), {
        name: "Shop Pending",
        city: "Tunis",
        status: "pending",
      }),
      setDoc(doc(db, "shops", "shopSusp"), {
        name: "Shop Susp",
        city: "Bizerte",
        status: "suspended",
      }),
      setDoc(doc(db, "shops", "shopSusp", "private", "profile"), {
        ownerId: U.ownerS,
        applicationUid: U.ownerS,
        phone: "+21633333333",
      }),
      setDoc(doc(db, "shops", "shopA", "private", "profile"), {
        ownerId: U.ownerA,
        applicationUid: U.ownerA,
        phone: "+21611111111",
      }),
      setDoc(doc(db, "shops", "shopA", "privateStaff", "staffA"), {
        barberId: "barberA",
        email: "private-staff@example.com",
      }),
      setDoc(doc(db, "shops", "shopB", "private", "profile"), {
        ownerId: U.ownerB,
        applicationUid: U.ownerB,
        phone: "+21622222222",
      }),
      setDoc(doc(db, "shops", "shopA", "employees", U.empA), {
        userId: U.empA,
        status: "active",
        barberId: "barberA",
      }),
      setDoc(doc(db, "shops", "shopA", "employees", U.empSusp), {
        userId: U.empSusp,
        status: "suspended",
      }),
      setDoc(doc(db, "shops", "shopB", "employees", U.empB), {
        userId: U.empB,
        status: "active",
      }),

      setDoc(doc(db, "shops", "shopA", "barbers", "barberA"), {
        name: "Barber A",
        specialty: "Fade",
        active: true,
        rating: 4.8,
        reviews: 20,
        dayOff: 0,
        createdAt: new Date(),
      }),
      setDoc(doc(db, "shops", "shopB", "barbers", "barberB"), {
        name: "Barber B",
        specialty: "Classic",
        active: true,
        rating: 4.9,
        reviews: 30,
        dayOff: 0,
        createdAt: new Date(),
      }),
      setDoc(doc(db, "shops", "shopA", "barbers", "barberInactive"), {
        name: "Inactive Barber",
        specialty: "Fade",
        active: false,
        rating: 5,
        reviews: 0,
        open: 9,
        close: 19,
        createdAt: new Date(),
      }),
      setDoc(doc(db, "shops", "shopA", "services", "serviceA"), {
        name: "Cut",
        minutes: 30,
        priceMillimes: 25000,
        desc: "",
        active: true,
        createdAt: new Date(),
      }),
      setDoc(doc(db, "shops", "shopA", "services", "serviceInactive"), {
        name: "Inactive service",
        minutes: 30,
        priceMillimes: 25000,
        desc: "",
        active: false,
        createdAt: new Date(),
      }),
      setDoc(doc(db, "shops", "shopB", "services", "serviceB"), {
        name: "Cut B",
        minutes: 40,
        priceMillimes: 30000,
        desc: "",
        active: true,
        createdAt: new Date(),
      }),
      setDoc(doc(db, "shops", "shopSusp", "services", "serviceSusp"), {
        name: "Suspended service",
        minutes: 30,
        priceMillimes: 20000,
        desc: "",
        active: true,
        createdAt: new Date(),
      }),

      setDoc(doc(db, "appointments", "apptCust"), {
        customerId: U.customer,
        customerName: "Customer",
        shopId: "shopA",
        employeeId: U.empA,
        barberId: "barberA",
        barberName: "Barber A",
        serviceId: "serviceA",
        serviceName: "Cut",
        start: new Date(Date.now() + 86400000),
        minutes: 30,
        priceMillimes: 25000,
        status: "confirmed",
      }),
      setDoc(doc(db, "appointments", "apptOther"), {
        customerId: U.stranger,
        customerName: "Stranger",
        shopId: "shopA",
        employeeId: U.empA,
        barberId: "barberA",
        barberName: "Barber A",
        serviceId: "serviceA",
        serviceName: "Cut",
        start: new Date(Date.now() + 90000000),
        minutes: 30,
        priceMillimes: 25000,
        status: "confirmed",
      }),
      setDoc(doc(db, "appointments", "apptEmp"), {
        customerId: U.stranger,
        customerName: "Stranger",
        shopId: "shopA",
        employeeId: U.empA,
        barberId: "barberA",
        barberName: "Barber A",
        serviceId: "serviceA",
        serviceName: "Cut",
        start: new Date(Date.now() + 91000000),
        minutes: 30,
        priceMillimes: 25000,
        status: "confirmed",
      }),
      setDoc(doc(db, "appointments", "apptColleague"), {
        customerId: U.stranger,
        customerName: "Stranger",
        shopId: "shopA",
        employeeId: U.empSusp,
        barberId: "barberA",
        barberName: "Barber A",
        serviceId: "serviceA",
        serviceName: "Cut",
        start: new Date(Date.now() + 92000000),
        minutes: 30,
        priceMillimes: 25000,
        status: "confirmed",
      }),
      setDoc(doc(db, "appointments", "apptB"), {
        customerId: U.stranger,
        customerName: "Stranger",
        shopId: "shopB",
        employeeId: U.empB,
        barberId: "barberB",
        barberName: "Barber B",
        serviceId: "serviceB",
        serviceName: "Cut B",
        start: new Date(Date.now() + 100000000),
        minutes: 40,
        priceMillimes: 30000,
        status: "confirmed",
      }),

      setDoc(doc(db, "ownerApplications", U.applicant), {
        ...APP,
        createdAt: new Date(),
      }),

      invitation(db, "shopA", "inviteOk", U.invitee),
      invitation(db, "shopA", "inviteOld", U.oldInvitee, {
        createdAt: new Date(Date.now() - 8 * 24 * 3600 * 1000),
      }),
      invitation(db, "shopA", "inviteRevoked", U.revInvitee, {
        status: "revoked",
      }),
      invitation(db, "shopA", "inviteDone", U.doneInvitee, {
        status: "accepted",
        acceptedBy: "someoneElse",
      }),
      invitation(db, "shopSusp", "inviteSusp", U.suspInvitee, {
        createdBy: U.ownerS,
      }),
      invitation(db, "shopA", "inviteForOwner", U.ownerB), // addressed to someone who is already an owner
      invitation(db, "shopA", "inviteForEmp", U.empB), // ... or already an employee
      setDoc(doc(db, "shops", "shopA", "invitations", "inviteLegacy"), {
        shopId: "shopA",
        email: `${U.legacyInvitee}@test.com`,
        role: "employee",
        status: "pending",
        createdBy: U.ownerA,
        createdAt: new Date(),
      }),
    ]);
  });
}

beforeEach(async () => {
  await env.clearFirestore();
  await seed();
});

/** Forces the applicant's application into another state (a console/admin-side edit). */
const setApplication = (data) =>
  privileged((db) =>
    updateDoc(doc(db, "ownerApplications", U.applicant), data),
  );

/**
 * The four-write approval batch. Options let each test break exactly one thing.
 * Valid defaults: shop `shopNew` for applicant `appl1`, reviewed by `admin1`.
 */
function approvalBatch(db, o = {}) {
  const uid = o.uid ?? U.applicant;
  const shopId = o.shopId ?? "shopNew";
  const b = writeBatch(db);
  if (!o.skipShop) {
    b.set(doc(db, "shops", shopId), {
      name: o.shopName ?? APP.shopName,
      city: o.city ?? APP.city,
      status: "active",
      openMinutes: 9 * 60,
      closeMinutes: 19 * 60,
      dayOff: 0,
      dayOffPolicy: "shop",
      createdAt: serverTimestamp(),
      ...(o.shopExtra ?? {}),
    });
  }
  if (!o.skipPrivate) {
    b.set(doc(db, "shops", o.privateShopId ?? shopId, "private", "profile"), {
      ownerId: o.ownerId ?? uid,
      applicationUid: o.applicationUid ?? uid,
      phone: o.phone ?? APP.phone,
      createdAt: serverTimestamp(),
    });
  }
  if (!o.skipUser) {
    b.update(doc(db, "users", uid), {
      role: o.userRole ?? "owner",
      shopId: o.userShopId ?? shopId,
    });
  }
  if (!o.skipApp) {
    b.update(doc(db, "ownerApplications", uid), {
      status: o.status ?? "approved",
      shopId: o.appShopId ?? shopId,
      reviewedBy: o.reviewedBy ?? U.admin,
      reviewedAt: serverTimestamp(),
    });
  }
  return b;
}

const rejection = (extra = {}) => ({
  status: "rejected",
  reviewedBy: U.admin,
  reviewedAt: serverTimestamp(),
  ...extra,
});

const newProfile = (uid, extra = {}) => ({
  name: "New User",
  email: `${uid}@test.com`,
  role: "customer",
  shopId: null,
  languageCode: "fr",
  createdAt: serverTimestamp(),
  ...extra,
});

const newApplication = (uid, extra = {}) => ({
  uid,
  ownerName: "Sami Trabelsi",
  email: `${uid}@test.com`,
  shopName: "Sami Cuts",
  city: "Tunis",
  phone: "+21620999888",
  status: "pending",
  createdAt: serverTimestamp(),
  ...extra,
});

// ============================================================================ 1. anonymous
describe("1. anonymous users", () => {
  it("cannot read any protected document", async () => {
    const db = anon();
    await assertFails(getDoc(doc(db, "users", U.customer)));
    await assertFails(getDoc(doc(db, "ownerApplications", U.applicant)));
    await assertFails(getDoc(doc(db, "platformAdmins", U.admin)));
    await assertFails(getDoc(doc(db, "shops", "shopA", "private", "profile")));
    await assertFails(getDoc(doc(db, "shops", "shopA", "employees", U.empA)));
  });

  it("cannot write any protected document", async () => {
    const db = anon();
    await assertFails(setDoc(doc(db, "users", "x"), newProfile("x")));
    await assertFails(
      setDoc(doc(db, "ownerApplications", "x"), newApplication("x")),
    );
    await assertFails(updateDoc(doc(db, "shops", "shopA"), { name: "Hacked" }));
    await assertFails(
      setDoc(doc(db, "platformAdmins", "x"), { createdAt: serverTimestamp() }),
    );
  });

  it("can read the PUBLIC shop document (marketplace) but it holds no owner data", async () => {
    await assertSucceeds(getDoc(doc(anon(), "shops", "shopA")));
    const snap = await privileged((db) => getDoc(doc(db, "shops", "shopA")));
    assert(
      snap.exists() && !("ownerId" in snap.data()) && !("phone" in snap.data()),
    );
  });
});

function assert(cond) {
  if (!cond) throw new Error("assertion failed");
}

// ======================================================================= 2-4. user profiles
describe("2. customers create their own profile", () => {
  it("can create own customer profile", async () => {
    await assertSucceeds(
      setDoc(doc(as(U.newbie), "users", U.newbie), newProfile(U.newbie)),
    );
  });
  it("can create it without a language", async () => {
    const data = newProfile(U.newbie);
    delete data.languageCode;
    await assertSucceeds(setDoc(doc(as(U.newbie), "users", U.newbie), data));
  });
  it("cannot create a profile for another uid", async () => {
    await assertFails(
      setDoc(
        doc(as(U.newbie), "users", "someoneElse"),
        newProfile("someoneElse"),
      ),
    );
  });
  it("cannot use an e-mail that differs from the Auth account", async () => {
    await assertFails(
      setDoc(
        doc(as(U.newbie), "users", U.newbie),
        newProfile(U.newbie, { email: "boss@test.com" }),
      ),
    );
  });
  it("cannot add unknown fields", async () => {
    await assertFails(
      setDoc(
        doc(as(U.newbie), "users", U.newbie),
        newProfile(U.newbie, { isAdmin: true }),
      ),
    );
  });
  it("cannot overwrite an existing profile with a create", async () => {
    await assertFails(
      setDoc(doc(as(U.ownerA), "users", U.ownerA), newProfile(U.ownerA)),
    );
  });
});

describe("3. customers cannot assign themselves a privileged role", () => {
  for (const role of ["owner", "platformAdmin", "employee"]) {
    it(`cannot create a profile with role ${role}`, async () => {
      await assertFails(
        setDoc(
          doc(as(U.newbie), "users", U.newbie),
          newProfile(U.newbie, { role }),
        ),
      );
    });
  }
  it("cannot create a profile that already has a shopId", async () => {
    await assertFails(
      setDoc(
        doc(as(U.newbie), "users", U.newbie),
        newProfile(U.newbie, { shopId: "shopA" }),
      ),
    );
  });
});

describe("4. customers cannot modify role or shopId", () => {
  it("cannot change role", async () => {
    for (const role of ["owner", "platformAdmin", "employee"]) {
      await assertFails(
        updateDoc(doc(as(U.customer), "users", U.customer), { role }),
      );
    }
  });
  it("cannot change shopId", async () => {
    await assertFails(
      updateDoc(doc(as(U.customer), "users", U.customer), { shopId: "shopA" }),
    );
  });
  it("cannot change e-mail", async () => {
    await assertFails(
      updateDoc(doc(as(U.customer), "users", U.customer), {
        email: "x@test.com",
      }),
    );
  });
  it("an owner cannot change their own role or shopId either", async () => {
    await assertFails(
      updateDoc(doc(as(U.ownerA), "users", U.ownerA), { shopId: "shopB" }),
    );
    await assertFails(
      updateDoc(doc(as(U.ownerA), "users", U.ownerA), {
        role: "platformAdmin",
      }),
    );
  });
  it("can change their own name and language", async () => {
    await assertSucceeds(
      updateDoc(doc(as(U.customer), "users", U.customer), { name: "Renamed" }),
    );
    await assertSucceeds(
      updateDoc(doc(as(U.customer), "users", U.customer), {
        languageCode: "ar",
      }),
    );
  });
  it("cannot set an unsupported language", async () => {
    await assertFails(
      updateDoc(doc(as(U.customer), "users", U.customer), {
        languageCode: "xx",
      }),
    );
  });
  it("cannot read or edit someone else's profile", async () => {
    await assertFails(getDoc(doc(as(U.customer), "users", U.ownerA)));
    await assertFails(
      updateDoc(doc(as(U.customer), "users", U.ownerA), { name: "Hacked" }),
    );
  });
  it("cannot delete a profile", async () => {
    await assertFails(deleteDoc(doc(as(U.customer), "users", U.customer)));
  });
  it("can read their own profile", async () => {
    await assertSucceeds(getDoc(doc(as(U.customer), "users", U.customer)));
  });
});

describe("platform admin user directory", () => {
  it("can list profiles and update only names and language preferences", async () => {
    const adminDb = as(U.admin);
    const users = await assertSucceeds(getDocs(collection(adminDb, "users")));
    assert(users.size > 0);
    const customer = doc(adminDb, "users", U.customer);
    await assertSucceeds(updateDoc(customer, { name: "Updated by admin" }));
    await assertSucceeds(updateDoc(customer, { languageCode: "ar" }));
    await assertFails(updateDoc(customer, { role: "owner" }));
    await assertFails(updateDoc(customer, { email: "changed@example.com" }));
    await assertFails(updateDoc(customer, { shopId: "shopB" }));
  });
});

// ================================================================== 5-7. applications
describe("5. applications for another uid", () => {
  it("cannot create an application at another uid's path", async () => {
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.stranger),
        newApplication(U.stranger),
      ),
    );
  });
  it("cannot create an application whose uid field names someone else", async () => {
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer, { uid: U.stranger }),
      ),
    );
  });
  it("cannot create an application with someone else's e-mail", async () => {
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer, { email: "other@test.com" }),
      ),
    );
  });
  it("cannot read another person's application", async () => {
    await assertFails(
      getDoc(doc(as(U.customer), "ownerApplications", U.applicant)),
    );
  });
  it("an owner or admin-less user cannot apply without a customer profile", async () => {
    await assertFails(
      setDoc(
        doc(as(U.newbie), "ownerApplications", U.newbie),
        newApplication(U.newbie),
      ),
    );
    await assertFails(
      setDoc(
        doc(as(U.ownerA), "ownerApplications", U.ownerA),
        newApplication(U.ownerA),
      ),
    );
  });
});

describe("6. applications must start pending", () => {
  it("a valid pending application can be created", async () => {
    await assertSucceeds(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer),
      ),
    );
  });
  for (const status of ["approved", "rejected"]) {
    it(`cannot be created already ${status}`, async () => {
      await assertFails(
        setDoc(
          doc(as(U.customer), "ownerApplications", U.customer),
          newApplication(U.customer, { status }),
        ),
      );
    });
  }
  it("cannot be created with a shopId or review fields", async () => {
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer, { shopId: "shopA" }),
      ),
    );
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer, { reviewedBy: U.admin }),
      ),
    );
  });
  it("rejects too-short shop names and bad phones", async () => {
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer, { shopName: "X" }),
      ),
    );
    await assertFails(
      setDoc(
        doc(as(U.customer), "ownerApplications", U.customer),
        newApplication(U.customer, { phone: "123" }),
      ),
    );
  });
  it("an applicant cannot submit a second application over the first", async () => {
    await assertFails(
      setDoc(
        doc(as(U.applicant), "ownerApplications", U.applicant),
        newApplication(U.applicant),
      ),
    );
  });
  it("the applicant can read their own application", async () => {
    await assertSucceeds(
      getDoc(doc(as(U.applicant), "ownerApplications", U.applicant)),
    );
  });
});

describe("7. applicants cannot review their own application", () => {
  it("cannot approve it", async () => {
    await assertFails(
      updateDoc(doc(as(U.applicant), "ownerApplications", U.applicant), {
        status: "approved",
        shopId: "shopNew",
        reviewedBy: U.applicant,
        reviewedAt: serverTimestamp(),
      }),
    );
  });
  it("cannot reject it", async () => {
    await assertFails(
      updateDoc(
        doc(as(U.applicant), "ownerApplications", U.applicant),
        rejection({ reviewedBy: U.applicant }),
      ),
    );
  });
  it("cannot edit its details", async () => {
    await assertFails(
      updateDoc(doc(as(U.applicant), "ownerApplications", U.applicant), {
        shopName: "Changed",
      }),
    );
  });
  it("cannot approve it via the whole four-write batch", async () => {
    await assertFails(
      approvalBatch(as(U.applicant), { reviewedBy: U.applicant }).commit(),
    );
  });
  it("cannot delete it", async () => {
    await assertFails(
      deleteDoc(doc(as(U.applicant), "ownerApplications", U.applicant)),
    );
  });
});

// ============================================================ 8, 10. shops: who can create
describe("8. non-admin users cannot create shops", () => {
  const shop = () => ({
    name: "Rogue Shop",
    city: "Tunis",
    status: "active",
    createdAt: serverTimestamp(),
  });
  for (const who of ["customer", "applicant", "ownerA", "fakeAdmin", "empA"]) {
    it(`${who} cannot create a shop`, async () => {
      await assertFails(setDoc(doc(as(U[who]), "shops", "rogue"), shop()));
    });
  }
  it("an applicant cannot even run the full approval batch", async () => {
    await assertFails(approvalBatch(as(U.applicant)).commit());
  });
  it("a user with users.role == platformAdmin but no platformAdmins record cannot approve", async () => {
    await assertFails(
      approvalBatch(as(U.fakeAdmin), { reviewedBy: U.fakeAdmin }).commit(),
    );
  });
});

// ======================================================================== 9. ownership
describe("9. owners cannot change shop ownership", () => {
  it("cannot add or change an ownerId on the public shop", async () => {
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), { ownerId: U.ownerB }),
    );
  });
  it("cannot rewrite the private profile", async () => {
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA", "private", "profile"), {
        ownerId: U.ownerB,
      }),
    );
    await assertFails(
      setDoc(doc(as(U.ownerA), "shops", "shopA", "private", "profile"), {
        ownerId: U.ownerB,
        applicationUid: U.ownerB,
        phone: "+21611111111",
        createdAt: serverTimestamp(),
      }),
    );
  });
  it("cannot delete the shop or its private profile", async () => {
    await assertFails(deleteDoc(doc(as(U.ownerA), "shops", "shopA")));
    await assertFails(
      deleteDoc(doc(as(U.ownerA), "shops", "shopA", "private", "profile")),
    );
  });
  it("cannot touch status or other public fields", async () => {
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), { status: "suspended" }),
    );
  });
  it("can edit its own shop's public name and city", async () => {
    await assertSucceeds(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        name: "Shop A Renamed",
        city: "Tunis",
      }),
    );
  });
  it("cannot edit another shop's public details", async () => {
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopB"), { name: "Hijacked" }),
    );
  });
  it("a user whose users doc merely CLAIMS the shop cannot edit it (private profile disagrees)", async () => {
    await assertFails(
      updateDoc(doc(as(U.forger), "shops", "shopA"), { name: "Forged" }),
    );
  });
  it("a customer cannot edit any shop", async () => {
    await assertFails(
      updateDoc(doc(as(U.customer), "shops", "shopA"), { name: "Nope" }),
    );
  });
});

describe("10. owners cannot access another shop's private data", () => {
  it("owner A can read shop A's private profile", async () => {
    await assertSucceeds(
      getDoc(doc(as(U.ownerA), "shops", "shopA", "private", "profile")),
    );
  });
  it("owner A cannot read shop B's private profile", async () => {
    await assertFails(
      getDoc(doc(as(U.ownerA), "shops", "shopB", "private", "profile")),
    );
  });
  it("owner A cannot read shop B's employee records", async () => {
    await assertFails(
      getDoc(doc(as(U.ownerA), "shops", "shopB", "employees", U.empB)),
    );
  });
  it("owner A can read shop A's employee records", async () => {
    await assertSucceeds(
      getDoc(doc(as(U.ownerA), "shops", "shopA", "employees", U.empA)),
    );
  });
  it("a shopId on the users doc alone does not open the private profile", async () => {
    await assertFails(
      getDoc(doc(as(U.forger), "shops", "shopA", "private", "profile")),
    );
    await assertFails(
      getDoc(doc(as(U.forger), "shops", "shopA", "employees", U.empA)),
    );
  });
  it("customers and strangers cannot read any private profile", async () => {
    await assertFails(
      getDoc(doc(as(U.customer), "shops", "shopA", "private", "profile")),
    );
    await assertFails(
      getDoc(doc(as(U.stranger), "shops", "shopB", "private", "profile")),
    );
  });
  it("owners cannot list other users' profiles or applications", async () => {
    await assertFails(getDoc(doc(as(U.ownerA), "users", U.customer)));
    await assertFails(getDocs(collection(as(U.ownerA), "ownerApplications")));
  });
});

// ================================================================= employees
describe("employee membership privacy", () => {
  const member = (uid, shop, emp) =>
    doc(as(uid), "shops", shop, "employees", emp);

  it("an active employee can read ONLY their own membership document", async () => {
    await assertSucceeds(getDoc(member(U.empA, "shopA", U.empA)));
  });
  it("a SUSPENDED employee can read their own record (to see their status)", async () => {
    await assertSucceeds(getDoc(member(U.empSusp, "shopA", U.empSusp)));
  });
  it("an employee cannot read a colleague of the same shop (active or suspended)", async () => {
    await assertFails(getDoc(member(U.empA, "shopA", U.empSusp)));
    await assertFails(getDoc(member(U.empSusp, "shopA", U.empA)));
  });
  it("an employee cannot list the roster of their own shop", async () => {
    await assertFails(
      getDocs(collection(as(U.empA), "shops", "shopA", "employees")),
    );
  });
  it("an employee cannot read another shop's membership documents", async () => {
    await assertFails(getDoc(member(U.empA, "shopB", U.empB)));
    await assertFails(getDoc(member(U.empB, "shopA", U.empA)));
  });
  it("an employee cannot read the shop's private profile", async () => {
    await assertFails(
      getDoc(doc(as(U.empA), "shops", "shopA", "private", "profile")),
    );
  });
  it("the verified owner reads the entire roster of their own shop", async () => {
    await assertSucceeds(getDoc(member(U.ownerA, "shopA", U.empA)));
    await assertSucceeds(getDoc(member(U.ownerA, "shopA", U.empSusp)));
    const roster = await assertSucceeds(
      getDocs(collection(as(U.ownerA), "shops", "shopA", "employees")),
    );
    assert(roster.size === 2);
  });
  it("an owner cannot read another shop's roster", async () => {
    await assertFails(getDoc(member(U.ownerA, "shopB", U.empB)));
    await assertFails(
      getDocs(collection(as(U.ownerA), "shops", "shopB", "employees")),
    );
  });
  it("a platform administrator reads employee records across shops", async () => {
    await assertSucceeds(getDoc(member(U.admin, "shopA", U.empA)));
    await assertSucceeds(getDoc(member(U.admin, "shopA", U.empSusp)));
    await assertSucceeds(getDoc(member(U.admin, "shopB", U.empB)));
    await assertSucceeds(
      getDocs(collection(as(U.admin), "shops", "shopB", "employees")),
    );
  });
  it("customers, strangers, anonymous users and the fake admin cannot read employee records", async () => {
    for (const who of ["customer", "stranger", "fakeAdmin", "applicant"]) {
      await assertFails(getDoc(member(U[who], "shopA", U.empA)));
    }
    await assertFails(
      getDoc(doc(anon(), "shops", "shopA", "employees", U.empA)),
    );
  });
  it("a user who merely CLAIMS to be an owner or employee of the shop cannot read memberships", async () => {
    await assertFails(getDoc(member(U.forger, "shopA", U.empA)));
    await privileged((db) =>
      setDoc(doc(db, "users", U.stranger), {
        name: "s",
        email: `${U.stranger}@test.com`,
        role: "employee",
        shopId: "shopA",
      }),
    );
    await assertFails(getDoc(member(U.stranger, "shopA", U.empA)));
  });
  it("no client can create, change or delete memberships (no invitations yet)", async () => {
    await assertFails(
      setDoc(member(U.ownerA, "shopA", "newEmp"), {
        userId: "newEmp",
        status: "active",
      }),
    );
    await assertFails(
      updateDoc(member(U.empA, "shopA", U.empA), {
        status: "active",
        role: "owner",
      }),
    );
    await assertFails(
      updateDoc(member(U.empSusp, "shopA", U.empSusp), { status: "active" }),
    );
    await assertFails(
      updateDoc(member(U.ownerA, "shopA", U.empA), { status: "suspended" }),
    );
    await assertFails(deleteDoc(member(U.ownerA, "shopA", U.empA)));
    await assertFails(
      setDoc(member(U.admin, "shopA", "adminAdds"), { status: "active" }),
    );
    await assertFails(
      setDoc(member(U.customer, "shopA", U.customer), {
        userId: U.customer,
        status: "active",
      }),
    );
  });
  it("an employee cannot edit the shop", async () => {
    await assertFails(
      updateDoc(doc(as(U.empA), "shops", "shopA"), { name: "Employee edit" }),
    );
  });
});

// ================================================================= shop visibility
describe("public shop visibility (active vs suspended)", () => {
  const marketplace = (db) =>
    getDocs(query(collection(db, "shops"), where("status", "==", "active")));

  it("anyone, even anonymous, can read an ACTIVE shop", async () => {
    await assertSucceeds(getDoc(doc(anon(), "shops", "shopA")));
    await assertSucceeds(getDoc(doc(as(U.customer), "shops", "shopA")));
  });
  it("anonymous users cannot read pending or SUSPENDED shops", async () => {
    await assertFails(getDoc(doc(anon(), "shops", "shopPending")));
    await assertFails(getDoc(doc(anon(), "shops", "shopSusp")));
  });
  it("authenticated unrelated users cannot read a SUSPENDED shop", async () => {
    for (const who of [
      "customer",
      "stranger",
      "ownerA",
      "ownerB",
      "empA",
      "forger",
      "fakeAdmin",
    ]) {
      await assertFails(getDoc(doc(as(U[who]), "shops", "shopSusp")));
    }
  });
  it("the verified owner can read their own suspended shop", async () => {
    await assertSucceeds(getDoc(doc(as(U.ownerS), "shops", "shopSusp")));
  });
  it("a platform administrator can read any shop, active or suspended", async () => {
    await assertSucceeds(getDoc(doc(as(U.admin), "shops", "shopA")));
    await assertSucceeds(getDoc(doc(as(U.admin), "shops", "shopSusp")));
  });
  it("the marketplace query (status == active) works for anonymous and signed-in users", async () => {
    const anonSnap = await assertSucceeds(marketplace(anon()));
    assert(
      anonSnap.size === 2 &&
        anonSnap.docs.every((d) => d.data().status === "active"),
    );
    const userSnap = await assertSucceeds(marketplace(as(U.customer)));
    assert(userSnap.size === 2);
  });
  it("rules are not filters: an unfiltered or suspended-only shop query is refused", async () => {
    await assertFails(getDocs(collection(anon(), "shops")));
    await assertFails(getDocs(collection(as(U.customer), "shops")));
    await assertFails(
      getDocs(
        query(collection(anon(), "shops"), where("status", "==", "suspended")),
      ),
    );
    await assertFails(
      getDocs(
        query(
          collection(as(U.ownerS), "shops"),
          where("status", "==", "suspended"),
        ),
      ),
    );
  });
  it("a platform administrator can list every shop and filter by suspended", async () => {
    const all = await assertSucceeds(getDocs(collection(as(U.admin), "shops")));
    assert(all.size === 4);
    const susp = await assertSucceeds(
      getDocs(
        query(
          collection(as(U.admin), "shops"),
          where("status", "==", "suspended"),
        ),
      ),
    );
    assert(susp.size === 1);
  });
  it("a suspended shop's private profile is still owner/admin only", async () => {
    await assertSucceeds(
      getDoc(doc(as(U.ownerS), "shops", "shopSusp", "private", "profile")),
    );
    await assertFails(
      getDoc(doc(anon(), "shops", "shopSusp", "private", "profile")),
    );
    await assertFails(
      getDoc(doc(as(U.ownerA), "shops", "shopSusp", "private", "profile")),
    );
  });
});

describe("shop-scoped public catalog", () => {
  it("anonymous and signed-in visitors can read active shop catalogs only", async () => {
    const services = (db, shopId) =>
      getDocs(
        query(
          collection(db, "shops", shopId, "services"),
          where("active", "==", true),
        ),
      );
    const barbers = (db, shopId) =>
      getDocs(
        query(
          collection(db, "shops", shopId, "barbers"),
          where("active", "==", true),
        ),
      );
    assert((await assertSucceeds(services(anon(), "shopA"))).size === 1);
    assert((await assertSucceeds(barbers(anon(), "shopA"))).size === 1);
    assert((await assertSucceeds(barbers(as(U.customer), "shopA"))).size === 1);
    await assertFails(services(anon(), "shopSusp"));
    await assertFails(barbers(as(U.customer), "shopSusp"));
  });
  it("customers cannot read private shop profiles, staff records, or employee roster", async () => {
    await assertFails(
      getDoc(doc(as(U.customer), "shops", "shopA", "private", "profile")),
    );
    await assertFails(
      getDoc(doc(as(U.customer), "shops", "shopA", "privateStaff", "staffA")),
    );
    await assertFails(
      getDoc(doc(anon(), "shops", "shopA", "privateStaff", "staffA")),
    );
    await assertFails(
      getDoc(doc(as(U.customer), "shops", "shopA", "employees", U.empA)),
    );
  });
  it("only an active shop owner can add or deactivate catalog records in that shop", async () => {
    await assertSucceeds(
      setDoc(doc(as(U.ownerA), "shops", "shopA", "services", "newService"), {
        name: "Trim",
        minutes: 25,
        priceMillimes: 12000,
        desc: "",
        active: true,
        createdAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      setDoc(doc(as(U.ownerA), "shops", "shopA", "barbers", "newBarber"), {
        name: "New Barber",
        specialty: "Fade",
        active: true,
        rating: 5,
        reviews: 0,
        dayOff: 0,
        createdAt: serverTimestamp(),
        employeeId: U.ownerA,
      }),
    );
    await assertFails(
      setDoc(doc(as(U.ownerA), "shops", "shopA", "barbers", "unlinked"), {
        name: "Unlinked",
        specialty: "Fade",
        active: true,
        rating: 5,
        reviews: 0,
        dayOff: 0,
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      setDoc(doc(as(U.ownerA), "shops", "shopA", "services", "tooLong"), {
        name: "Long",
        minutes: 90,
        priceMillimes: 1,
        desc: "",
        active: true,
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      setDoc(doc(as(U.ownerA), "shops", "shopB", "services", "forged"), {
        name: "Nope",
        minutes: 30,
        priceMillimes: 1,
        desc: "",
        active: true,
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      setDoc(doc(as(U.customer), "shops", "shopA", "services", "forged"), {
        name: "Nope",
        minutes: 30,
        priceMillimes: 1,
        desc: "",
        active: true,
        createdAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      updateDoc(doc(as(U.ownerA), "shops", "shopA", "services", "serviceA"), {
        priceMillimes: 1,
      }),
    );
    const shopRef = doc(as(U.ownerA), "shops", "shopA");
    await assertSucceeds(
      updateDoc(shopRef, {
        openMinutes: 8 * 60 + 30,
        closeMinutes: 17 * 60 + 45,
        dayOff: 1,
        dayOffPolicy: "shop",
      }),
    );
    await assertFails(updateDoc(shopRef, { closeMinutes: 8 * 60 }));
    const barberRef = doc(as(U.ownerA), "shops", "shopA", "barbers", "barberA");
    await assertFails(updateDoc(barberRef, { dayOff: 2 }));
    await assertSucceeds(
      updateDoc(shopRef, { dayOff: 0, dayOffPolicy: "barber" }),
    );
    await assertSucceeds(updateDoc(barberRef, { dayOff: 2 }));
    await assertFails(
      updateDoc(
        doc(as(U.customer), "shops", "shopA"),
        { dayOff: 2, dayOffPolicy: "shop" },
      ),
    );
    await assertSucceeds(
      updateDoc(doc(as(U.ownerA), "shops", "shopA", "services", "serviceA"), {
        active: false,
      }),
    );
  });
});

describe("push notification tokens", () => {
  it("lets customers manage only their own valid FCM tokens", async () => {
    const customerDb = as(U.customer);
    const ownToken = doc(
      customerDb,
      "users",
      U.customer,
      "notificationTokens",
      "token-1",
    );
    await assertSucceeds(
      setDoc(ownToken, {
        token: "token-1",
        platform: "android",
        updatedAt: serverTimestamp(),
      }),
    );

    await assertFails(
      setDoc(
        doc(customerDb, "users", U.stranger, "notificationTokens", "token-2"),
        { token: "token-2", platform: "android", updatedAt: serverTimestamp() },
      ),
    );
    await assertFails(
      setDoc(
        doc(customerDb, "users", U.customer, "notificationTokens", "token-3"),
        {
          token: "different-token",
          platform: "android",
          updatedAt: serverTimestamp(),
        },
      ),
    );
  });
});

describe("appointments: privacy and status changes", () => {
  const ref = (db, id = "apptCust") => doc(db, "appointments", id);

  it("customers read only their own appointments; owners and employees are tenant-scoped", async () => {
    await assertSucceeds(getDoc(ref(as(U.customer))));
    await assertFails(getDoc(ref(as(U.customer), "apptOther")));
    const own = await assertSucceeds(
      getDocs(
        query(
          collection(as(U.customer), "appointments"),
          where("customerId", "==", U.customer),
          orderBy("start"),
        ),
      ),
    );
    assert(own.size === 1);
    await assertFails(
      getDocs(
        query(
          collection(as(U.customer), "appointments"),
          where("customerId", "==", U.stranger),
          orderBy("start"),
        ),
      ),
    );
    await assertSucceeds(getDoc(ref(as(U.ownerA))));
    await assertFails(getDoc(ref(as(U.ownerA), "apptB")));
    const ownerList = await assertSucceeds(
      getDocs(
        query(
          collection(as(U.ownerA), "appointments"),
          where("shopId", "==", "shopA"),
          orderBy("start"),
        ),
      ),
    );
    assert(ownerList.size === 4);
    await assertSucceeds(getDoc(ref(as(U.empA))));
    await assertFails(getDoc(ref(as(U.empA), "apptB")));
    await assertFails(getDoc(ref(as(U.empA), "apptColleague")));
    const employeeList = await assertSucceeds(
      getDocs(
        query(
          collection(as(U.empA), "appointments"),
          where("shopId", "==", "shopA"),
          where("employeeId", "==", U.empA),
          orderBy("start"),
        ),
      ),
    );
    assert(employeeList.size === 3);
  });

  it("allows only the customer to cancel their own confirmed booking or the shop team to advance status", async () => {
    await assertSucceeds(
      updateDoc(ref(as(U.customer)), { status: "cancelled" }),
    );
    await assertFails(updateDoc(ref(as(U.stranger)), { status: "cancelled" }));
    await assertSucceeds(
      updateDoc(ref(as(U.ownerA), "apptOther"), { status: "checkedIn" }),
    );
    await assertSucceeds(
      updateDoc(ref(as(U.empA), "apptEmp"), { status: "checkedIn" }),
    );
    await assertFails(
      updateDoc(ref(as(U.stranger), "apptOther"), { status: "cancelled" }),
    );
  });

  it("lets employees and owners approve only bookings assigned to them", async () => {
    const pending = (employeeId) => ({
      customerId: U.stranger,
      customerName: "Stranger",
      shopId: "shopA",
      employeeId,
      barberId: "barberA",
      barberName: "Barber A",
      serviceId: "serviceA",
      serviceName: "Cut",
      start: new Date(Date.now() + 86400000),
      minutes: 30,
      priceMillimes: 25000,
      status: "pending",
    });
    await privileged(async (db) => {
      await Promise.all([
        setDoc(ref(db, "pendingEmployeeAccept"), pending(U.empA)),
        setDoc(ref(db, "pendingEmployeeReject"), pending(U.empA)),
        setDoc(ref(db, "pendingOwnerAccept"), pending(U.ownerA)),
        setDoc(ref(db, "pendingOwnerReject"), pending(U.ownerA)),
      ]);
    });

    await assertSucceeds(
      updateDoc(ref(as(U.empA), "pendingEmployeeAccept"), {
        status: "confirmed",
      }),
    );
    await assertSucceeds(
      updateDoc(ref(as(U.empA), "pendingEmployeeReject"), {
        status: "rejected",
      }),
    );
    await assertFails(
      updateDoc(ref(as(U.ownerA), "pendingEmployeeAccept"), {
        status: "confirmed",
      }),
    );
    await assertFails(
      updateDoc(ref(as(U.ownerA), "pendingEmployeeReject"), {
        status: "rejected",
      }),
    );
    await assertFails(
      updateDoc(ref(as(U.empA), "pendingOwnerAccept"), { status: "confirmed" }),
    );
    await assertFails(
      updateDoc(ref(as(U.empA), "pendingOwnerReject"), { status: "rejected" }),
    );
    await assertSucceeds(
      updateDoc(ref(as(U.ownerA), "pendingOwnerAccept"), {
        status: "confirmed",
      }),
    );
    await assertSucceeds(
      updateDoc(ref(as(U.ownerA), "pendingOwnerReject"), {
        status: "rejected",
      }),
    );
  });

  it("rejects tampering with immutable fields, invalid transitions, and deletes", async () => {
    await assertFails(updateDoc(ref(as(U.customer)), { status: "completed" }));
    await assertFails(updateDoc(ref(as(U.ownerA)), { status: "confirmed" }));
    await assertFails(updateDoc(ref(as(U.empB)), { status: "checkedIn" }));
    await assertFails(
      updateDoc(ref(as(U.ownerA)), { priceMillimes: 1, status: "checkedIn" }),
    );
    await assertFails(
      updateDoc(ref(as(U.customer)), { customerId: U.stranger }),
    );
    await assertFails(deleteDoc(ref(as(U.ownerA))));
  });

  // Tomorrow+1 at the given Tunisian wall-clock time (UTC+1).
  const at = (hour, minute = 0) => {
    const d = new Date(Date.now() + 2 * 86400000);
    d.setUTCHours(hour - 1, minute, 0, 0);
    return d;
  };

  /** Same writes as the app: the appointment and its slot lock in one batch. */
  const book = (start, employeeId = U.empA, id = `new-${start.getTime()}`) => {
    const db = as(U.customer);
    const b = writeBatch(db);
    b.set(ref(db, id), {
      customerId: U.customer,
      customerName: U.customer,
      shopId: "shopA",
      employeeId,
      barberId: "barberA",
      barberName: "Barber A",
      serviceId: "serviceA",
      serviceName: "Cut",
      serviceIds: ["serviceA"],
      serviceNames: ["Cut"],
      start,
      minutes: 30,
      priceMillimes: 25000,
      status: "pending",
      usesSlotLocks: true,
      createdAt: serverTimestamp(),
    });
    b.set(
      doc(
        db,
        "shops",
        "shopA",
        "barberSlots",
        "barberA",
        "slots",
        `${start.getTime() / 1000}`,
      ),
      {
        shopId: "shopA",
        barberId: "barberA",
        appointmentId: id,
        slotStart: start,
        createdAt: serverTimestamp(),
      },
    );
    return b.commit();
  };

  const bookTwoServices = (start, priceMillimes = 45000) => {
    const db = as(U.customer);
    const id = `two-services-${start.getTime()}-${priceMillimes}`;
    const b = writeBatch(db);
    b.set(ref(db, id), {
      customerId: U.customer,
      customerName: U.customer,
      shopId: "shopA",
      employeeId: U.empA,
      barberId: "barberA",
      barberName: "Barber A",
      serviceId: "serviceA",
      serviceName: "Cut",
      serviceIds: ["serviceA", "serviceC"],
      serviceNames: ["Cut", "Beard"],
      start,
      minutes: 60,
      priceMillimes,
      status: "pending",
      usesSlotLocks: true,
      createdAt: serverTimestamp(),
    });
    for (const offset of [0, 1800]) {
      const slotStart = new Date(start.getTime() + offset * 1000);
      b.set(
        doc(
          db,
          "shops",
          "shopA",
          "barberSlots",
          "barberA",
          "slots",
          `${slotStart.getTime() / 1000}`,
        ),
        {
          shopId: "shopA",
          barberId: "barberA",
          appointmentId: id,
          slotStart,
          createdAt: serverTimestamp(),
        },
      );
    }
    return b.commit();
  };

  const linkBarber = (employeeId) =>
    privileged(async (db) => {
      await updateDoc(doc(db, "shops", "shopA", "barbers", "barberA"), {
        employeeId,
      });
      await updateDoc(doc(db, "shops", "shopA", "employees", U.empA), {
        employeeType: "barber",
      });
    });

  it("lets a customer book inside opening hours in Tunisian time", async () => {
    await linkBarber(U.empA);
    await assertSucceeds(book(at(9)));
    await assertSucceeds(book(at(18, 30)));
    await assertFails(book(at(8, 30)));
    await assertFails(book(at(19)));
  });

  it("enforces minute-precision hours and weekly day off", async () => {
    await linkBarber(U.empA);
    await privileged(async (db) => {
      await updateDoc(doc(db, "shops", "shopA"), {
        openMinutes: 9 * 60 + 15,
        closeMinutes: 11 * 60 + 15,
        dayOff: 0,
        dayOffPolicy: "shop",
      });
    });
    await assertFails(book(at(9)));
    await assertSucceeds(book(at(9, 30)));
    await assertFails(book(at(11)));

    const dayOffStart = at(10);
    const dayOff = ((dayOffStart.getUTCDay() + 6) % 7) + 1;
    await privileged(async (db) => {
      await updateDoc(doc(db, "shops", "shopA"), {
        dayOff,
        dayOffPolicy: "shop",
      });
    });
    await assertFails(book(dayOffStart));

    await privileged(async (db) => {
      await updateDoc(doc(db, "shops", "shopA"), {
        dayOff: 0,
        dayOffPolicy: "barber",
      });
      await updateDoc(
        doc(db, "shops", "shopA", "barbers", "barberA"),
        { dayOff },
      );
    });
    await assertFails(book(dayOffStart, U.empA, "barber-day-off"));
  });

  it("rejects a slot that is already taken", async () => {
    await linkBarber(U.empA);
    await assertSucceeds(book(at(10)));
    await assertFails(book(at(10), U.empA, "second-attempt"));
  });

  it("exposes checked-in queue entries without exposing appointments", async () => {
    await linkBarber(U.empA);
    const start = at(10);
    const id = `queue-${start.getTime()}`;
    await assertSucceeds(book(start, U.empA, id));
    await assertSucceeds(
      updateDoc(ref(as(U.empA), id), { status: "confirmed" }),
    );

    const employeeDb = as(U.empA);
    const queueRef = doc(employeeDb, "shops", "shopA", "barberQueue", id);
    const checkIn = writeBatch(employeeDb);
    checkIn.update(ref(employeeDb, id), { status: "checkedIn" });
    await assertSucceeds(checkIn.commit());
    await assertFails(setDoc(queueRef, { barberId: "barberA", start }));
    await privileged((db) =>
      setDoc(doc(db, "shops", "shopA", "barberQueue", id), {
        barberId: "barberA",
        start,
      }),
    );

    const customerDb = as(U.customer);
    const queue = await assertSucceeds(
      getDocs(
        query(
          collection(customerDb, "shops", "shopA", "barberQueue"),
          where("barberId", "==", "barberA"),
          where("start", "<", at(11)),
        ),
      ),
    );
    assert(queue.size === 1);
    const queueFields = Object.keys(queue.docs[0].data()).sort();
    assert(
      queueFields.length === 2 &&
        queueFields[0] === "barberId" &&
        queueFields[1] === "start",
    );
    await assertFails(getDoc(doc(as(U.stranger), "appointments", id)));

    await assertFails(deleteDoc(queueRef));
    await assertSucceeds(
      updateDoc(ref(employeeDb, id), { status: "completed" }),
    );
    await privileged((db) =>
      deleteDoc(doc(db, "shops", "shopA", "barberQueue", id)),
    );
  });

  it("allows two active services when duration and price match, and rejects forged totals", async () => {
    await privileged((db) =>
      setDoc(doc(db, "shops", "shopA", "services", "serviceC"), {
        name: "Beard",
        minutes: 30,
        priceMillimes: 20000,
        desc: "",
        active: true,
        createdAt: new Date(),
      }),
    );
    await linkBarber(U.empA);
    await assertSucceeds(bookTwoServices(at(10)));
    await assertFails(bookTwoServices(at(12), 1));
  });

  // Two 60-minute services: one appointment holding `locks` 30-minute slots out of four.
  const longLock = (db, start, i) =>
    doc(db, "shops", "shopA", "barberSlots", "barberA", "slots",
      `${start.getTime() / 1000 + i * 1800}`);
  const bookLong = (start, locks = 4, id = `long-${start.getTime()}`) => {
    const db = as(U.customer);
    const b = writeBatch(db);
    b.set(ref(db, id), {
      customerId: U.customer, customerName: U.customer, shopId: "shopA",
      employeeId: U.empA, barberId: "barberA", barberName: "Barber A",
      serviceId: "long1", serviceName: "Color",
      serviceIds: ["long1", "long2"], serviceNames: ["Color", "Care"],
      start, minutes: 120, priceMillimes: 20000, status: "pending",
      usesSlotLocks: true, createdAt: serverTimestamp(),
    });
    for (let i = 0; i < locks; i++) {
      b.set(longLock(db, start, i), {
        shopId: "shopA", barberId: "barberA", appointmentId: id,
        slotStart: new Date(start.getTime() + i * 1800000),
        createdAt: serverTimestamp(),
      });
    }
    return b.commit();
  };
  const seedLongServices = () =>
    privileged(async (db) => {
      for (const [id, name] of [["long1", "Color"], ["long2", "Care"]]) {
        await setDoc(doc(db, "shops", "shopA", "services", id), {
          name, minutes: 60, priceMillimes: 10000, desc: "",
          active: true, createdAt: new Date(),
        });
      }
    });

  it("books more than 60 minutes only when every slot is locked", async () => {
    await seedLongServices();
    await linkBarber(U.empA);
    await assertFails(bookLong(at(10), 1));
    await assertFails(bookLong(at(10), 3));
    await assertSucceeds(bookLong(at(10)));
    await assertFails(book(at(11, 30), U.empA, "overlap"));
    await assertFails(bookLong(at(17, 30))); // would end after closing time
  });

  it("releases all slots of a long booking, never only some", async () => {
    await seedLongServices();
    await linkBarber(U.empA);
    const start = at(14);
    await assertSucceeds(bookLong(start));
    const cancel = (locks) => {
      const db = as(U.customer);
      const b = writeBatch(db).update(ref(db, `long-${start.getTime()}`), {
        status: "cancelled",
      });
      for (let i = 0; i < locks; i++) b.delete(longLock(db, start, i));
      return b.commit();
    };
    await assertFails(cancel(1));
    await assertFails(cancel(3));
    await assertSucceeds(cancel(4));
  });

  it("lets assigned employees accept or reject a pending booking and release its slot", async () => {
    await linkBarber(U.empA);
    const start = at(14);
    const id = `new-${start.getTime()}`;
    const lock = (db) =>
      doc(
        db,
        "shops",
        "shopA",
        "barberSlots",
        "barberA",
        "slots",
        `${start.getTime() / 1000}`,
      );
    await assertSucceeds(book(start));
    await assertFails(
      updateDoc(ref(as(U.customer), id), { status: "confirmed" }),
    );
    await assertFails(
      updateDoc(ref(as(U.ownerA), id), { status: "confirmed" }),
    );
    await assertFails(
      updateDoc(ref(as(U.ownerB), id), { status: "confirmed" }),
    );
    await assertSucceeds(
      updateDoc(ref(as(U.empA), id), { status: "confirmed" }),
    );

    const rejectStart = at(15);
    const rejectId = `new-${rejectStart.getTime()}`;
    const rejectLock = (db) =>
      doc(
        db,
        "shops",
        "shopA",
        "barberSlots",
        "barberA",
        "slots",
        `${rejectStart.getTime() / 1000}`,
      );
    await assertSucceeds(book(rejectStart));
    const ownerDb = as(U.ownerA);
    await assertFails(
      writeBatch(ownerDb)
        .update(ref(ownerDb, rejectId), { status: "rejected" })
        .delete(rejectLock(ownerDb))
        .commit(),
    );
    const employeeDb = as(U.empA);
    await assertSucceeds(
      writeBatch(employeeDb)
        .update(ref(employeeDb, rejectId), { status: "rejected" })
        .delete(rejectLock(employeeDb))
        .commit(),
    );
    await assertSucceeds(book(rejectStart, U.empA, "rebooked"));
    await assertSucceeds(
      updateDoc(ref(as(U.empA), "rebooked"), { status: "confirmed" }),
    );
  });

  it("lets a customer book an owner who is also a barber", async () => {
    await linkBarber(U.ownerA);
    await assertSucceeds(book(at(11), U.ownerA));
  });
});

describe("shop ratings", () => {
  const appointmentRef = (db, id) => doc(db, "appointments", id);
  const ratingRef = (db, shopId, appointmentId) =>
    doc(db, "shops", shopId, "ratings", appointmentId);

  const submitRating = (db, shopId, appointmentId, rating) =>
    runTransaction(db, async (transaction) => {
      const appointment = appointmentRef(db, appointmentId);
      const shop = doc(db, "shops", shopId);
      const ratingRecord = ratingRef(db, shopId, appointmentId);
      await transaction.get(appointment);
      const shopSnapshot = await transaction.get(shop);
      await transaction.get(ratingRecord);
      const shopData = shopSnapshot.data() ?? {};
      const reviews = shopData.reviews ?? 0;
      const ratingTotal = shopData.ratingTotal ??
        (shopData.rating ?? 0) * reviews;
      transaction.update(appointment, { shopRating: rating });
      transaction.set(ratingRecord, {
        rating,
        createdAt: serverTimestamp(),
      });
      transaction.update(shop, {
        ratingTotal: ratingTotal + rating,
        reviews: reviews + 1,
        lastRatingAppointmentId: appointmentId,
      });
    });

  const completedAppointment = (customerId = U.customer) => ({
    customerId,
    customerName: customerId,
    shopId: "shopA",
    employeeId: U.empA,
    barberId: "barberA",
    barberName: "Barber A",
    serviceId: "serviceA",
    serviceName: "Cut",
    start: new Date(Date.now() - 86400000),
    minutes: 30,
    priceMillimes: 25000,
    status: "completed",
  });

  it("allows one shop rating atomically for the customer's completed appointment", async () => {
    await privileged((db) =>
      setDoc(
        appointmentRef(db, "apptRated"),
        completedAppointment(),
      ),
    );
    const customerDb = as(U.customer);
    await assertSucceeds(
      submitRating(customerDb, "shopA", "apptRated", 5),
    );
    const shop = await privileged((db) => getDoc(doc(db, "shops", "shopA")));
    assert.equal(shop.data().ratingTotal, 5);
    assert.equal(shop.data().reviews, 1);
    await assertFails(
      submitRating(customerDb, "shopA", "apptRated", 4),
    );
    await assertSucceeds(getDoc(ratingRef(customerDb, "shopA", "apptRated")));
    await assertFails(getDoc(ratingRef(as(U.stranger), "shopA", "apptRated")));
  });

  it("rejects ratings for another customer, unfinished appointments, or invalid stars", async () => {
    await privileged(async (db) => {
      await Promise.all([
        setDoc(
          appointmentRef(db, "apptRated"),
          completedAppointment(),
        ),
        setDoc(
          appointmentRef(db, "apptRatedOther"),
          completedAppointment(U.stranger),
        ),
      ]);
    });
    const customerDb = as(U.customer);
    await assertFails(
      submitRating(customerDb, "shopA", "apptCust", 5),
    );
    await assertFails(
      submitRating(customerDb, "shopA", "apptRatedOther", 5),
    );
    await assertFails(
      submitRating(customerDb, "shopA", "apptRated", 6),
    );
    await assertFails(
      updateDoc(appointmentRef(customerDb, "apptRated"), { shopRating: 4 }),
    );
    await assertFails(
      updateDoc(doc(customerDb, "shops", "shopA"), {
        rating: 5,
        reviews: 999,
      }),
    );
  });
});

// ================================================================= shop status management
describe("shop status management (platform administrator only)", () => {
  const status = (uid, shopId, value) =>
    updateDoc(doc(as(uid), "shops", shopId), { status: value });

  it("an administrator can suspend an active shop", async () => {
    await assertSucceeds(status(U.admin, "shopA", "suspended"));
    await assertFails(getDoc(doc(anon(), "shops", "shopA"))); // now hidden from the public
    await assertSucceeds(getDoc(doc(as(U.ownerA), "shops", "shopA"))); // but the owner still sees it
  });
  it("an administrator can reactivate a suspended shop", async () => {
    await assertSucceeds(status(U.admin, "shopSusp", "active"));
    await assertSucceeds(getDoc(doc(anon(), "shops", "shopSusp"))); // visible again
  });
  it("only the values active and suspended are allowed", async () => {
    for (const bad of ["banana", "deleted", "draft", "ACTIVE", "", null, 1]) {
      await assertFails(status(U.admin, "shopA", bad));
    }
  });
  it("the administrator permission cannot change name, city or owner identity", async () => {
    await assertFails(
      updateDoc(doc(as(U.admin), "shops", "shopA"), {
        name: "Renamed by admin",
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.admin), "shops", "shopA"), { city: "Gabes" }),
    );
    await assertFails(
      updateDoc(doc(as(U.admin), "shops", "shopA"), {
        status: "suspended",
        name: "Sneaky",
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.admin), "shops", "shopA"), {
        status: "suspended",
        ownerId: U.ownerB,
      }),
    );
  });
  it("the administrator cannot touch private profile data or delete shops", async () => {
    await assertFails(
      updateDoc(doc(as(U.admin), "shops", "shopA", "private", "profile"), {
        ownerId: U.ownerB,
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.admin), "shops", "shopA", "private", "profile"), {
        phone: "+21600000000",
      }),
    );
    await assertFails(
      deleteDoc(doc(as(U.admin), "shops", "shopA", "private", "profile")),
    );
    await assertFails(deleteDoc(doc(as(U.admin), "shops", "shopA")));
  });
  it("an owner cannot suspend their own shop", async () => {
    await assertFails(status(U.ownerA, "shopA", "suspended"));
  });
  it("an owner cannot reactivate their suspended shop", async () => {
    await assertFails(status(U.ownerS, "shopSusp", "active"));
  });
  it("an owner cannot sneak a status change in with a name change", async () => {
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        name: "New Name",
        status: "suspended",
      }),
    );
  });
  it("an owner can still edit only their own shop's name and city", async () => {
    await assertSucceeds(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        name: "Renamed Shop",
        city: "Tunis",
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopB"), { name: "Hijack" }),
    );
  });
  it("an owner can set only a valid address and map pin for their shop", async () => {
    await assertSucceeds(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        address: "12 Rue de Tunis",
        latitude: 36.8,
        longitude: 10.1,
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopB"), {
        address: "12 Rue de Tunis",
        latitude: 36.8,
        longitude: 10.1,
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        address: "x",
        latitude: 36.8,
        longitude: 10.1,
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        address: "12 Rue de Tunis",
        latitude: 91,
        longitude: 10.1,
      }),
    );
    await assertFails(
      updateDoc(doc(as(U.ownerA), "shops", "shopA"), {
        address: "12 Rue de Tunis",
        latitude: 36.8,
        longitude: 10.1,
        status: "suspended",
      }),
    );
  });
  it("a customer cannot change shop status", async () => {
    await assertFails(status(U.customer, "shopA", "suspended"));
    await assertFails(status(U.customer, "shopSusp", "active"));
  });
  it("anonymous users, employees and other owners cannot change shop status", async () => {
    await assertFails(
      updateDoc(doc(anon(), "shops", "shopA"), { status: "suspended" }),
    );
    await assertFails(status(U.empA, "shopA", "suspended"));
    await assertFails(status(U.ownerB, "shopA", "suspended"));
    await assertFails(status(U.forger, "shopA", "suspended"));
  });
  it("a fake administrator (users.role only, no platformAdmins record) cannot change status", async () => {
    await assertFails(status(U.fakeAdmin, "shopA", "suspended"));
    await assertFails(status(U.fakeAdmin, "shopSusp", "active"));
  });
});

// ================================================================= approval identity checks
describe("approval identity checks (uid and e-mail)", () => {
  it("fails when the application's uid field differs from its document path", async () => {
    await setApplication({ uid: U.stranger });
    await assertFails(approvalBatch(as(U.admin)).commit());
  });
  it("fails when the application's e-mail differs from the user's e-mail", async () => {
    await setApplication({ email: "someone-else@test.com" });
    await assertFails(approvalBatch(as(U.admin)).commit());
  });
  it("fails when the promoted user's stored e-mail differs from the application", async () => {
    await privileged((db) =>
      updateDoc(doc(db, "users", U.applicant), { email: "changed@test.com" }),
    );
    await assertFails(approvalBatch(as(U.admin)).commit());
  });
  it("fails when the private profile names another owner or application", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { ownerId: U.stranger }).commit(),
    );
    await assertFails(
      approvalBatch(as(U.admin), { applicationUid: U.stranger }).commit(),
    );
  });
  it("fails when a different user is promoted instead of the applicant", async () => {
    const db = as(U.admin);
    const b = approvalBatch(db, { skipUser: true });
    b.update(doc(db, "users", U.stranger), {
      role: "owner",
      shopId: "shopNew",
    });
    await assertFails(b.commit());
  });
  it("still succeeds when everything is consistent (guards against over-tight rules)", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
  });
});

// ================================================================= 11. valid approval
describe("11. admin approval succeeds only with a valid complete batch", () => {
  it("a complete, consistent four-write batch commits", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
  });
  it("afterwards the applicant is an owner who can read the private profile", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
    await assertSucceeds(
      getDoc(doc(as(U.applicant), "shops", "shopNew", "private", "profile")),
    );
    await assertSucceeds(
      updateDoc(doc(as(U.applicant), "shops", "shopNew"), {
        name: "Barber King 2",
      }),
    );
  });
  it("the resulting documents hold the agreed data", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
    await privileged(async (db) => {
      const user = (await getDoc(doc(db, "users", U.applicant))).data();
      const application = (
        await getDoc(doc(db, "ownerApplications", U.applicant))
      ).data();
      const shop = (await getDoc(doc(db, "shops", "shopNew"))).data();
      const priv = (
        await getDoc(doc(db, "shops", "shopNew", "private", "profile"))
      ).data();
      assert(user.role === "owner" && user.shopId === "shopNew");
      assert(
        application.status === "approved" &&
          application.shopId === "shopNew" &&
          application.reviewedBy === U.admin,
      );
      assert(
        shop.name === APP.shopName &&
          shop.city === APP.city &&
          shop.status === "active",
      );
      assert(
        priv.ownerId === U.applicant &&
          priv.applicationUid === U.applicant &&
          priv.phone === APP.phone,
      );
    });
  });
  it("the public shop document never carries owner data", async () => {
    await assertFails(
      approvalBatch(as(U.admin), {
        shopExtra: { ownerId: U.applicant },
      }).commit(),
    );
    await assertFails(
      approvalBatch(as(U.admin), { shopExtra: { phone: APP.phone } }).commit(),
    );
  });
  it("an admin who has no users document can still approve (authority is platformAdmins)", async () => {
    await privileged((db) => deleteDoc(doc(db, "users", U.admin)));
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
  });
});

// ============================================================= 12. incomplete batches
describe("12. approval without all required writes fails", () => {
  it("without the shop", async () => {
    await assertFails(approvalBatch(as(U.admin), { skipShop: true }).commit());
  });
  it("without the private profile", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { skipPrivate: true }).commit(),
    );
  });
  it("without the owner promotion", async () => {
    await assertFails(approvalBatch(as(U.admin), { skipUser: true }).commit());
  });
  it("without the application update (shop + profile + user only)", async () => {
    await assertFails(approvalBatch(as(U.admin), { skipApp: true }).commit());
  });
  it("application update alone", async () => {
    await assertFails(
      approvalBatch(as(U.admin), {
        skipShop: true,
        skipPrivate: true,
        skipUser: true,
      }).commit(),
    );
  });
  it("promoting the user alone", async () => {
    await assertFails(
      approvalBatch(as(U.admin), {
        skipShop: true,
        skipPrivate: true,
        skipApp: true,
      }).commit(),
    );
  });
  it("nothing was written by any failed attempt", async () => {
    await assertFails(approvalBatch(as(U.admin), { skipShop: true }).commit());
    await privileged(async (db) => {
      assert(
        (await getDoc(doc(db, "users", U.applicant))).data().role ===
          "customer",
      );
      assert(
        (await getDoc(doc(db, "ownerApplications", U.applicant))).data()
          .status === "pending",
      );
    });
  });
  it("a plain (non-batch) approval of the application is refused", async () => {
    await assertFails(
      updateDoc(doc(as(U.admin), "ownerApplications", U.applicant), {
        status: "approved",
        shopId: "shopNew",
        reviewedBy: U.admin,
        reviewedAt: serverTimestamp(),
      }),
    );
  });
  it("a plain promotion of the user to owner is refused", async () => {
    await assertFails(
      updateDoc(doc(as(U.admin), "users", U.applicant), {
        role: "owner",
        shopId: "shopA",
      }),
    );
  });
});

// ================================================================ 13. mismatched data
describe("13. mismatched ids and details fail", () => {
  it("user shopId differs from the shop", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { userShopId: "shopOther" }).commit(),
    );
  });
  it("application shopId differs from the shop", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { appShopId: "shopOther" }).commit(),
    );
  });
  it("private profile is written under a different shop", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { privateShopId: "shopOther" }).commit(),
    );
  });
  it("the promoted shopId points at an EXISTING other shop (shopA)", async () => {
    await assertFails(
      approvalBatch(as(U.admin), {
        userShopId: "shopA",
        appShopId: "shopA",
      }).commit(),
    );
  });
  it("private profile names a different owner", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { ownerId: U.ownerB }).commit(),
    );
  });
  it("private profile points at a different application", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { applicationUid: U.customer }).commit(),
    );
    await assertFails(
      approvalBatch(as(U.admin), {
        ownerId: U.customer,
        applicationUid: U.customer,
      }).commit(),
    );
  });
  it("shop name or city differs from the application", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { shopName: "Different Name" }).commit(),
    );
    await assertFails(approvalBatch(as(U.admin), { city: "Gabes" }).commit());
  });
  it("private phone differs from the application", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { phone: "+21699999999" }).commit(),
    );
  });
  it("the user is promoted to something other than owner", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { userRole: "platformAdmin" }).commit(),
    );
    await assertFails(
      approvalBatch(as(U.admin), { userRole: "employee" }).commit(),
    );
  });
  it("reviewedBy is not the signed-in admin", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { reviewedBy: "someoneElse" }).commit(),
    );
  });
  it("a hand-written reviewedAt (not the server time) is refused", async () => {
    const db = as(U.admin);
    const b = approvalBatch(db, { skipApp: true });
    b.update(doc(db, "ownerApplications", U.applicant), {
      status: "approved",
      shopId: "shopNew",
      reviewedBy: U.admin,
      reviewedAt: new Date("2020-01-01"),
    });
    await assertFails(b.commit());
  });
  it("approves one applicant but promotes a different user", async () => {
    await assertFails(approvalBatch(as(U.admin), { skipUser: true }).commit());
    const db = as(U.admin);
    const b = approvalBatch(db, { skipUser: true });
    b.update(doc(db, "users", U.customer), {
      role: "owner",
      shopId: "shopNew",
    });
    await assertFails(b.commit());
  });
});

// ============================================================ 14. shops need an application
describe("14. shop creation without a valid pending application fails", () => {
  const publicShop = () => ({
    name: APP.shopName,
    city: APP.city,
    status: "active",
    createdAt: serverTimestamp(),
  });

  it("a bare shop by the admin is refused", async () => {
    await assertFails(
      setDoc(doc(as(U.admin), "shops", "shopNew"), publicShop()),
    );
  });
  it("shop + private profile without approving the application is refused", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { skipApp: true, skipUser: true }).commit(),
    );
  });
  it("a private profile pointing to a non-existent application is refused", async () => {
    await assertFails(
      approvalBatch(as(U.admin), {
        ownerId: "ghost",
        applicationUid: "ghost",
        skipUser: true,
        skipApp: true,
      }).commit(),
    );
  });
  it("a shop for an already APPROVED application is refused", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
    await assertFails(
      approvalBatch(as(U.admin), { shopId: "shopSecond" }).commit(),
    );
  });
  it("a shop for a REJECTED application is refused", async () => {
    await assertSucceeds(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
    await assertFails(approvalBatch(as(U.admin)).commit());
  });
  it("the shop has to have exactly the public fields", async () => {
    await assertFails(
      approvalBatch(as(U.admin), { shopExtra: { status: "draft" } }).commit(),
    );
    await assertFails(
      approvalBatch(as(U.admin), { shopExtra: { rating: 5 } }).commit(),
    );
  });
  it("an existing shop cannot be overwritten by an approval", async () => {
    await assertFails(approvalBatch(as(U.admin), { shopId: "shopA" }).commit());
  });
});

// ========================================================== 15. platformAdmins protection
describe("15. platformAdmins cannot be created or changed by the app", () => {
  const rec = () => ({ createdAt: serverTimestamp() });
  it("an ordinary user cannot create their own platformAdmins document", async () => {
    await assertFails(
      setDoc(doc(as(U.customer), "platformAdmins", U.customer), rec()),
    );
  });
  it("an ordinary user cannot create one for someone else", async () => {
    await assertFails(
      setDoc(doc(as(U.customer), "platformAdmins", U.stranger), rec()),
    );
  });
  it("the fake admin (users.role only) cannot create one", async () => {
    await assertFails(
      setDoc(doc(as(U.fakeAdmin), "platformAdmins", U.fakeAdmin), rec()),
    );
  });
  it("even a real administrator cannot create, change or delete platformAdmins documents", async () => {
    await assertFails(
      setDoc(doc(as(U.admin), "platformAdmins", "newAdmin"), rec()),
    );
    await assertFails(
      updateDoc(doc(as(U.admin), "platformAdmins", U.admin), { extra: 1 }),
    );
    await assertFails(deleteDoc(doc(as(U.admin), "platformAdmins", U.admin)));
  });
  it("users cannot read another user's admin record or list the collection", async () => {
    await assertFails(getDoc(doc(as(U.customer), "platformAdmins", U.admin)));
    await assertFails(getDocs(collection(as(U.admin), "platformAdmins")));
  });
  it("a user can read their own record (absent for customers, present for admins)", async () => {
    const mine = await assertSucceeds(
      getDoc(doc(as(U.customer), "platformAdmins", U.customer)),
    );
    assert(!mine.exists());
    const admin = await assertSucceeds(
      getDoc(doc(as(U.admin), "platformAdmins", U.admin)),
    );
    assert(admin.exists());
  });
  it("users.role == platformAdmin grants no administrator power", async () => {
    await assertFails(getDoc(doc(as(U.fakeAdmin), "users", U.customer)));
    await assertFails(
      getDoc(doc(as(U.fakeAdmin), "ownerApplications", U.applicant)),
    );
    await assertFails(
      getDoc(doc(as(U.fakeAdmin), "shops", "shopA", "private", "profile")),
    );
    await assertFails(
      getDocs(
        query(
          collection(as(U.fakeAdmin), "ownerApplications"),
          where("status", "==", "pending"),
        ),
      ),
    );
  });
});

// ======================================================== 16. terminal applications
describe("16. approved and rejected applications are terminal", () => {
  it("an approved application cannot be approved again", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
    await assertFails(
      approvalBatch(as(U.admin), { shopId: "shopSecond" }).commit(),
    );
  });
  it("an approved application cannot be rejected", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
    await assertFails(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
  });
  it("an approved application cannot be pointed at a different shop", async () => {
    await assertSucceeds(approvalBatch(as(U.admin)).commit());
    await assertFails(
      updateDoc(doc(as(U.admin), "ownerApplications", U.applicant), {
        shopId: "shopA",
        reviewedBy: U.admin,
        reviewedAt: serverTimestamp(),
      }),
    );
  });
  it("a rejected application cannot later be approved", async () => {
    await assertSucceeds(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
    await assertFails(approvalBatch(as(U.admin)).commit());
  });
  it("a rejected application cannot be reopened as pending", async () => {
    await assertSucceeds(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
    await assertFails(
      updateDoc(doc(as(U.admin), "ownerApplications", U.applicant), {
        status: "pending",
        reviewedBy: U.admin,
        reviewedAt: serverTimestamp(),
      }),
    );
  });
  it("a rejected application cannot be rejected twice or re-edited", async () => {
    await assertSucceeds(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
    await assertFails(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
  });
  it("the applicant cannot re-submit or reset it after rejection", async () => {
    await assertSucceeds(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
    await assertFails(
      setDoc(
        doc(as(U.applicant), "ownerApplications", U.applicant),
        newApplication(U.applicant),
      ),
    );
    await assertFails(
      updateDoc(doc(as(U.applicant), "ownerApplications", U.applicant), {
        status: "pending",
      }),
    );
  });
  it("terminal applications cannot be deleted by anyone", async () => {
    await setApplication({ status: "approved", shopId: "shopA" });
    await assertFails(
      deleteDoc(doc(as(U.admin), "ownerApplications", U.applicant)),
    );
    await assertFails(
      deleteDoc(doc(as(U.applicant), "ownerApplications", U.applicant)),
    );
  });
  it("terminal application plus a fresh four-write batch is still refused", async () => {
    await setApplication({
      status: "approved",
      shopId: "shopOld",
      reviewedBy: U.admin,
    });
    await assertFails(approvalBatch(as(U.admin)).commit());
  });
});

// ============================================================================ rejection
describe("rejection (allowed and denied)", () => {
  it("an administrator can reject a pending application", async () => {
    await assertSucceeds(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection(),
      ),
    );
  });
  it("a non-admin cannot reject it", async () => {
    await assertFails(
      updateDoc(
        doc(as(U.customer), "ownerApplications", U.applicant),
        rejection({ reviewedBy: U.customer }),
      ),
    );
    await assertFails(
      updateDoc(
        doc(as(U.fakeAdmin), "ownerApplications", U.applicant),
        rejection({ reviewedBy: U.fakeAdmin }),
      ),
    );
  });
  it("a rejection cannot carry a shopId or change other details", async () => {
    await assertFails(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection({ shopId: "shopA" }),
      ),
    );
    await assertFails(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection({ shopName: "Changed" }),
      ),
    );
  });
  it("reviewedBy must be the reviewing admin", async () => {
    await assertFails(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection({ reviewedBy: "someoneElse" }),
      ),
    );
  });
  it("status can only become approved or rejected", async () => {
    await assertFails(
      updateDoc(
        doc(as(U.admin), "ownerApplications", U.applicant),
        rejection({ status: "banana" }),
      ),
    );
  });
});

// ===================================================================== admin reads/queries
describe("administrator reads", () => {
  it("can list pending applications (the review queue)", async () => {
    const snap = await assertSucceeds(
      getDocs(
        query(
          collection(as(U.admin), "ownerApplications"),
          where("status", "==", "pending"),
        ),
      ),
    );
    assert(snap.size === 1);
  });
  it("can read users, applications and private profiles", async () => {
    await assertSucceeds(getDoc(doc(as(U.admin), "users", U.customer)));
    await assertSucceeds(
      getDoc(doc(as(U.admin), "ownerApplications", U.applicant)),
    );
    await assertSucceeds(
      getDoc(doc(as(U.admin), "shops", "shopA", "private", "profile")),
    );
  });
  it("non-admins cannot list the review queue", async () => {
    await assertFails(
      getDocs(
        query(
          collection(as(U.applicant), "ownerApplications"),
          where("status", "==", "pending"),
        ),
      ),
    );
    await assertFails(
      getDocs(
        query(
          collection(as(U.customer), "ownerApplications"),
          where("status", "==", "pending"),
        ),
      ),
    );
    await assertFails(getDocs(collection(as(U.customer), "users")));
  });
  it("nothing outside the agreed collections is accessible", async () => {
    await assertFails(getDoc(doc(as(U.admin), "secrets", "x")));
    await assertFails(setDoc(doc(as(U.admin), "secrets", "x"), { a: 1 }));
    await assertFails(
      setDoc(doc(as(U.customer), "appointments", "x"), { a: 1 }),
    );
  });
});

// =============================================================== Phase 2.6: employee invitations
const newInvitation = (extra = {}) => ({
  shopId: "shopA",
  email: "newhire@test.com",
  employeeType: "barber",
  role: "employee",
  status: "pending",
  createdBy: U.ownerA,
  createdAt: serverTimestamp(),
  ...extra,
});
const inviteRef = (db, id, shop = "shopA") =>
  doc(db, "shops", shop, "invitations", id);

/**
 * The three-write acceptance batch: invitation -> accepted, membership, user -> employee.
 * Options let each test break exactly one thing. Valid defaults: invitee accepts `inviteOk` at shopA.
 */
function acceptBatch(db, o = {}) {
  const uid = o.uid ?? U.invitee;
  const shopId = o.shopId ?? "shopA";
  const inviteId = o.inviteId ?? "inviteOk";
  const b = writeBatch(db);
  if (!o.skipMember) {
    const member = {
      userId: o.memberUserId ?? uid,
      status: o.memberStatus ?? "active",
      invitationId: o.memberInviteId ?? inviteId,
      createdAt: serverTimestamp(),
      ...(o.memberExtra ?? {}),
    };
    if (!o.omitMemberType) member.employeeType = o.memberType ?? "barber";
    b.set(doc(db, "shops", shopId, "employees", o.memberUid ?? uid), member);
  }
  if (!o.skipUser) {
    b.update(doc(db, "users", o.userUid ?? uid), {
      role: o.userRole ?? "employee",
      shopId: o.userShopId ?? shopId,
      employeeType: o.memberType ?? "barber",
      ...(o.userExtra ?? {}),
    });
  }
  if (!o.skipInvite) {
    b.update(inviteRef(db, inviteId, shopId), {
      status: o.status ?? "accepted",
      acceptedBy: o.acceptedBy ?? uid,
      acceptedAt: serverTimestamp(),
      ...(o.inviteExtra ?? {}),
    });
  }
  return b;
}
const revocation = (extra = {}) => ({
  status: "revoked",
  revokedAt: serverTimestamp(),
  ...extra,
});

describe("invitations: creation", () => {
  it("the verified owner of an active shop can invite an e-mail address", async () => {
    await assertSucceeds(
      setDoc(inviteRef(as(U.ownerA), "inv1"), newInvitation()),
    );
    await assertSucceeds(
      setDoc(
        inviteRef(as(U.ownerA), "inv2"),
        newInvitation({ employeeType: "nonBarber" }),
      ),
    );
  });
  it("cannot invite to another shop (path or data mismatch)", async () => {
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "inv1", "shopB"),
        newInvitation({ shopId: "shopB" }),
      ),
    );
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "inv1"),
        newInvitation({ shopId: "shopB" }),
      ),
    );
  });
  it("nobody but the shop's verified owner can create invitations", async () => {
    for (const who of [
      "customer",
      "forger",
      "empA",
      "admin",
      "fakeAdmin",
      "ownerB",
      "applicant",
    ]) {
      await assertFails(
        setDoc(
          inviteRef(as(U[who]), "inv1"),
          newInvitation({ createdBy: U[who] }),
        ),
      );
    }
    await assertFails(setDoc(inviteRef(anon(), "inv1"), newInvitation()));
  });
  it("cannot invite into a SUSPENDED shop", async () => {
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerS), "inv1", "shopSusp"),
        newInvitation({ shopId: "shopSusp", createdBy: U.ownerS }),
      ),
    );
  });
  it("rejects bad e-mail addresses (upper case, malformed, too long, own address)", async () => {
    for (const email of [
      "NewHire@test.com",
      "not-an-email",
      "a@b",
      "a b@test.com",
      `${"x".repeat(250)}@test.com`,
      `${U.ownerA}@test.com`,
      "",
    ]) {
      await assertFails(
        setDoc(inviteRef(as(U.ownerA), "inv1"), newInvitation({ email })),
      );
    }
  });
  it("must start pending, as an employee invitation, by the signed-in owner, at server time", async () => {
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "i1"),
        newInvitation({ status: "accepted" }),
      ),
    );
    await assertFails(
      setDoc(inviteRef(as(U.ownerA), "i2"), newInvitation({ role: "owner" })),
    );
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "i3"),
        newInvitation({ role: "platformAdmin" }),
      ),
    );
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "i4"),
        newInvitation({ createdBy: U.ownerB }),
      ),
    );
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "i5"),
        newInvitation({ createdAt: new Date() }),
      ),
    );
  });
  it("requires a supported employee type and rejects invalid values", async () => {
    const { employeeType, ...legacy } = newInvitation();
    await assertFails(setDoc(inviteRef(as(U.ownerA), "missingType"), legacy));
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "badType"),
        newInvitation({ employeeType: "manager" }),
      ),
    );
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "prelinkedBarber"),
        newInvitation({ barberId: "barberA" }),
      ),
    );
  });
  it("cannot carry extra fields (acceptedBy, expiresAt, ...)", async () => {
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "i1"),
        newInvitation({ acceptedBy: U.customer }),
      ),
    );
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "i2"),
        newInvitation({ expiresAt: new Date("2099-01-01") }),
      ),
    );
  });
  it("cannot overwrite an existing invitation with a create", async () => {
    await assertFails(
      setDoc(
        inviteRef(as(U.ownerA), "inviteOk"),
        newInvitation({ email: "other@test.com" }),
      ),
    );
  });
});

describe("invitations: visibility", () => {
  it("the owner reads and lists their own shop's invitations", async () => {
    await assertSucceeds(getDoc(inviteRef(as(U.ownerA), "inviteOk")));
    const all = await assertSucceeds(
      getDocs(collection(as(U.ownerA), "shops", "shopA", "invitations")),
    );
    assert(all.size >= 4);
  });
  it("other owners, employees, customers and anonymous users cannot read them", async () => {
    for (const who of ["ownerB", "forger", "empA", "customer", "stranger"]) {
      await assertFails(getDoc(inviteRef(as(U[who]), "inviteOk")));
    }
    await assertFails(getDoc(inviteRef(anon(), "inviteOk")));
    await assertFails(
      getDocs(collection(as(U.ownerB), "shops", "shopA", "invitations")),
    );
  });
  it("a platform administrator can read invitations", async () => {
    await assertSucceeds(getDoc(inviteRef(as(U.admin), "inviteOk")));
  });
  it("the invitee finds their pending invitations with a collection-group query", async () => {
    const q = query(
      collectionGroup(asV(U.invitee), "invitations"),
      where("email", "==", `${U.invitee}@test.com`),
      where("status", "==", "pending"),
    );
    const snap = await assertSucceeds(getDocs(q));
    assert(snap.size === 1 && snap.docs[0].id === "inviteOk");
  });
  it("the invitee can read their own invitation directly", async () => {
    await assertSucceeds(getDoc(inviteRef(asV(U.invitee), "inviteOk")));
  });
  it("a user cannot query or read someone else's invitations", async () => {
    const other = query(
      collectionGroup(asV(U.customer), "invitations"),
      where("email", "==", `${U.invitee}@test.com`),
      where("status", "==", "pending"),
    );
    await assertFails(getDocs(other));
    await assertFails(getDocs(collectionGroup(asV(U.customer), "invitations")));
    await assertFails(getDoc(inviteRef(asV(U.customer), "inviteOk")));
  });
  it("an UNVERIFIED e-mail cannot read invitations addressed to it", async () => {
    const q = query(
      collectionGroup(as(U.invitee), "invitations"),
      where("email", "==", `${U.invitee}@test.com`),
      where("status", "==", "pending"),
    );
    await assertFails(getDocs(q));
    await assertFails(getDoc(inviteRef(as(U.invitee), "inviteOk")));
  });
  it("anonymous users cannot run the collection-group query", async () => {
    await assertFails(
      getDocs(
        query(
          collectionGroup(anon(), "invitations"),
          where("status", "==", "pending"),
        ),
      ),
    );
  });
});

describe("invitations: revoke (owner) is final", () => {
  it("the owner can revoke a pending invitation", async () => {
    await assertSucceeds(
      updateDoc(inviteRef(as(U.ownerA), "inviteOk"), revocation()),
    );
  });
  it("a revoked invitation can no longer be accepted", async () => {
    await assertSucceeds(
      updateDoc(inviteRef(as(U.ownerA), "inviteOk"), revocation()),
    );
    await assertFails(acceptBatch(asV(U.invitee)).commit());
  });
  it("only the shop's owner can revoke", async () => {
    for (const who of [
      "ownerB",
      "forger",
      "empA",
      "customer",
      "admin",
      "fakeAdmin",
    ]) {
      await assertFails(
        updateDoc(inviteRef(as(U[who]), "inviteOk"), revocation()),
      );
    }
    await assertFails(
      updateDoc(inviteRef(asV(U.invitee), "inviteOk"), revocation()),
    );
    await assertFails(updateDoc(inviteRef(anon(), "inviteOk"), revocation()));
  });
  it("revocation cannot carry other changes or a hand-written time", async () => {
    await assertFails(
      updateDoc(
        inviteRef(as(U.ownerA), "inviteOk"),
        revocation({ email: "x@test.com" }),
      ),
    );
    await assertFails(
      updateDoc(
        inviteRef(as(U.ownerA), "inviteOk"),
        revocation({ revokedAt: new Date() }),
      ),
    );
    await assertFails(
      updateDoc(
        inviteRef(as(U.ownerA), "inviteOk"),
        revocation({ status: "accepted" }),
      ),
    );
  });
  it("accepted and revoked invitations are terminal", async () => {
    await assertFails(
      updateDoc(inviteRef(as(U.ownerA), "inviteRevoked"), revocation()),
    );
    await assertFails(
      updateDoc(inviteRef(as(U.ownerA), "inviteDone"), revocation()),
    );
    await assertFails(
      updateDoc(inviteRef(as(U.ownerA), "inviteRevoked"), {
        status: "pending",
      }),
    );
  });
  it("invitations can never be deleted", async () => {
    await assertFails(deleteDoc(inviteRef(as(U.ownerA), "inviteOk")));
    await assertFails(deleteDoc(inviteRef(as(U.admin), "inviteOk")));
  });
});

describe("invitations: acceptance (atomic three-write batch)", () => {
  it("a complete batch by the verified invitee commits", async () => {
    await assertSucceeds(acceptBatch(asV(U.invitee)).commit());
  });
  it("afterwards the user is an employee with an active membership and a used invitation", async () => {
    await assertSucceeds(acceptBatch(asV(U.invitee)).commit());
    await privileged(async (db) => {
      const user = (await getDoc(doc(db, "users", U.invitee))).data();
      const mem = (
        await getDoc(doc(db, "shops", "shopA", "employees", U.invitee))
      ).data();
      const inv = (await getDoc(inviteRef(db, "inviteOk"))).data();
      assert(user.role === "employee" && user.shopId === "shopA");
      assert(!("barberId" in user));
      assert(
        mem.userId === U.invitee &&
          mem.status === "active" &&
          mem.invitationId === "inviteOk",
      );
      assert(mem.employeeType === "barber");
      assert(inv.status === "accepted" && inv.acceptedBy === U.invitee);
    });
  });
  it("accepts a non-barber invitation with the exact type and no barber link", async () => {
    await privileged(async (db) =>
      invitation(db, "shopA", "inviteNonBarber", U.invitee, {
        employeeType: "nonBarber",
      }),
    );
    await assertSucceeds(
      acceptBatch(asV(U.invitee), {
        inviteId: "inviteNonBarber",
        memberInviteId: "inviteNonBarber",
        memberType: "nonBarber",
      }).commit(),
    );
    await privileged(async (db) => {
      const mem = (
        await getDoc(doc(db, "shops", "shopA", "employees", U.invitee))
      ).data();
      assert(mem.employeeType === "nonBarber" && !("barberId" in mem));
    });
  });
  it("rejects missing or mismatched type, including legacy invitations without a type", async () => {
    await assertFails(
      acceptBatch(asV(U.legacyInvitee), {
        uid: U.legacyInvitee,
        inviteId: "inviteLegacy",
        memberInviteId: "inviteLegacy",
      }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { memberType: "nonBarber" }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { memberType: "manager" }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { omitMemberType: true }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), {
        memberExtra: { barberId: "barberA" },
      }).commit(),
    );
  });
  it("a non-barber membership cannot carry a barber profile link", async () => {
    await privileged(async (db) =>
      invitation(db, "shopA", "inviteNonBarber", U.invitee, {
        employeeType: "nonBarber",
      }),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), {
        inviteId: "inviteNonBarber",
        memberInviteId: "inviteNonBarber",
        memberType: "nonBarber",
        memberExtra: { barberId: "barberA" },
      }).commit(),
    );
  });
  it("the new employee reads their own membership, not colleagues, not the private profile", async () => {
    await assertSucceeds(acceptBatch(asV(U.invitee)).commit());
    await assertSucceeds(
      getDoc(doc(asV(U.invitee), "shops", "shopA", "employees", U.invitee)),
    );
    await assertFails(
      getDoc(doc(asV(U.invitee), "shops", "shopA", "employees", U.empA)),
    );
    await assertFails(
      getDoc(doc(asV(U.invitee), "shops", "shopA", "private", "profile")),
    );
    await assertFails(getDoc(inviteRef(asV(U.invitee), "inviteForEmp")));
  });
  it("the owner then sees the new employee in the roster", async () => {
    await assertSucceeds(acceptBatch(asV(U.invitee)).commit());
    await assertSucceeds(
      getDoc(doc(as(U.ownerA), "shops", "shopA", "employees", U.invitee)),
    );
  });
  it("requires a VERIFIED e-mail", async () => {
    await assertFails(acceptBatch(as(U.invitee)).commit());
  });
  it("only the addressed e-mail can accept", async () => {
    await assertFails(
      acceptBatch(asV(U.customer), { uid: U.customer }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.stranger), { uid: U.stranger }).commit(),
    );
  });
  it("an administrator cannot accept on someone else's behalf", async () => {
    await assertFails(acceptBatch(asV(U.admin), { uid: U.invitee }).commit());
  });
  it("an expired invitation (older than 7 days) cannot be accepted", async () => {
    await assertFails(
      acceptBatch(asV(U.oldInvitee), {
        uid: U.oldInvitee,
        inviteId: "inviteOld",
      }).commit(),
    );
  });
  it("revoked and already-accepted invitations cannot be accepted", async () => {
    await assertFails(
      acceptBatch(asV(U.revInvitee), {
        uid: U.revInvitee,
        inviteId: "inviteRevoked",
      }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.doneInvitee), {
        uid: U.doneInvitee,
        inviteId: "inviteDone",
      }).commit(),
    );
  });
  it("an invitation can be used once", async () => {
    await assertSucceeds(acceptBatch(asV(U.invitee)).commit());
    await assertFails(acceptBatch(asV(U.invitee)).commit());
  });
  it("a suspended shop's invitation cannot be accepted", async () => {
    await assertFails(
      acceptBatch(asV(U.suspInvitee), {
        uid: U.suspInvitee,
        shopId: "shopSusp",
        inviteId: "inviteSusp",
      }).commit(),
    );
  });
  it("an existing owner or employee cannot be turned into an employee", async () => {
    await assertFails(
      acceptBatch(asV(U.ownerB), {
        uid: U.ownerB,
        inviteId: "inviteForOwner",
      }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.empB), {
        uid: U.empB,
        inviteId: "inviteForEmp",
      }).commit(),
    );
  });
  it("fails without the membership, the user promotion or the invitation update", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), { skipMember: true }).commit(),
    );
    await assertFails(acceptBatch(asV(U.invitee), { skipUser: true }).commit());
    await assertFails(
      acceptBatch(asV(U.invitee), { skipInvite: true }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), {
        skipMember: true,
        skipInvite: true,
      }).commit(),
    );
  });
  it("fails (and writes nothing) when one leg is missing", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), { skipMember: true }).commit(),
    );
    await privileged(async (db) => {
      assert(
        (await getDoc(doc(db, "users", U.invitee))).data().role === "customer",
      );
      assert(
        (await getDoc(inviteRef(db, "inviteOk"))).data().status === "pending",
      );
    });
  });
  it("fails when the user is promoted to anything but employee, or to another shop", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), { userRole: "owner" }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { userRole: "platformAdmin" }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { userShopId: "shopB" }).commit(),
    );
  });
  it("a customer cannot inject barberId while being promoted", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), {
        userExtra: { barberId: "barberA" },
      }).commit(),
    );
  });
  it("fails when membership and invitation disagree", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), { memberInviteId: "inviteOld" }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { memberUserId: U.customer }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { memberStatus: "suspended" }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { memberExtra: { role: "owner" } }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), {
        memberExtra: { barberId: "barberA" },
      }).commit(),
    );
  });
  it("fails when the membership is created for someone else", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), {
        memberUid: U.stranger,
        memberUserId: U.stranger,
      }).commit(),
    );
  });
  it("fails when acceptedBy names another user", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), { acceptedBy: U.customer }).commit(),
    );
  });
  it("fails when the invitation update carries extra changes", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), {
        inviteExtra: { email: "else@test.com" },
      }).commit(),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), {
        inviteExtra: { shopId: "shopB" },
      }).commit(),
    );
  });
  it("a user cannot make themselves an employee without an invitation", async () => {
    await assertFails(
      updateDoc(doc(asV(U.invitee), "users", U.invitee), {
        role: "employee",
        shopId: "shopA",
      }),
    );
    await assertFails(
      setDoc(doc(asV(U.invitee), "shops", "shopA", "employees", U.invitee), {
        userId: U.invitee,
        status: "active",
        invitationId: "inviteOk",
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      acceptBatch(asV(U.invitee), { skipInvite: true }).commit(),
    );
  });
  it("legacy employee profiles and barber associations remain intact", async () => {
    const memberRef = doc(as(U.empA), "shops", "shopA", "employees", U.empA);
    const userRef = doc(as(U.empA), "users", U.empA);
    await assertSucceeds(getDoc(memberRef));
    await assertSucceeds(updateDoc(userRef, { name: "Legacy Barber Updated" }));
    await privileged(async (db) => {
      const user = (await getDoc(doc(db, "users", U.empA))).data();
      const member = (
        await getDoc(doc(db, "shops", "shopA", "employees", U.empA))
      ).data();
      assert(
        user.role === "employee" &&
          user.shopId === "shopA" &&
          user.barberId === "barberA",
      );
      assert(member.status === "active" && member.barberId === "barberA");
    });
  });
  it("an invitation cannot be used to accept into a different shop", async () => {
    await assertFails(
      acceptBatch(asV(U.invitee), { shopId: "shopB" }).commit(),
    );
  });
  it("memberships remain immutable afterwards (no update, no delete)", async () => {
    await assertSucceeds(acceptBatch(asV(U.invitee)).commit());
    await assertFails(
      updateDoc(doc(asV(U.invitee), "shops", "shopA", "employees", U.invitee), {
        status: "suspended",
      }),
    );
    await assertFails(
      deleteDoc(doc(as(U.ownerA), "shops", "shopA", "employees", U.invitee)),
    );
  });
});

describe("barber links, profile photos and portfolio", () => {
  const PHOTO = "https://res.cloudinary.com/dofmbjoqy/image/upload/v1/work.jpg";
  const card = (db) => doc(db, "shops", "shopA", "barbers", "barberA");
  const photo = (db) =>
    doc(db, "shops", "shopA", "barbers", "barberA", "portfolio", "p1");
  const entry = (extra = {}) => ({
    imageUrl: PHOTO,
    title: "Low fade",
    category: "fade",
    createdAt: serverTimestamp(),
    ...extra,
  });
  const linkCard = (employeeId) =>
    privileged(async (db) => {
      await updateDoc(card(db), { employeeId });
    });
  const invite = (extra) => {
    const db = as(U.ownerA);
    return setDoc(doc(db, "shops", "shopA", "invitations", "linked"), {
      shopId: "shopA",
      email: "newhire@test.com",
      employeeType: "barber",
      role: "employee",
      status: "pending",
      createdBy: U.ownerA,
      createdAt: serverTimestamp(),
      ...extra,
    });
  };
  const recordStaff = () =>
    privileged(async (db) => {
      await setDoc(doc(db, "shops", "shopA", "privateStaff", "barberA"), {
        barberId: "barberA",
        email: "newhire@test.com",
        createdAt: new Date(),
      });
    });

  it("an invitation may link the card recorded for that e-mail", async () => {
    await recordStaff();
    await assertSucceeds(invite({ barberId: "barberA" }));
  });
  it("an invitation cannot link someone else's card", async () => {
    await recordStaff();
    await assertFails(
      invite({ barberId: "barberA", email: "other@test.com" }),
    );
  });
  it("a non-barber invitation cannot link a card", async () => {
    await recordStaff();
    await assertFails(
      invite({ barberId: "barberA", employeeType: "nonBarber" }),
    );
  });
  it("a barber updates the photo on their own card only", async () => {
    await linkCard(U.empA);
    await assertSucceeds(updateDoc(card(as(U.empA)), { photoUrl: PHOTO }));
    await assertFails(updateDoc(card(as(U.empB)), { photoUrl: PHOTO }));
    await assertFails(updateDoc(card(as(U.ownerA)), { photoUrl: PHOTO }));
  });
  it("an owner updates the photo on their own card", async () => {
    await linkCard(U.ownerA);
    await assertSucceeds(updateDoc(card(as(U.ownerA)), { photoUrl: PHOTO }));
  });
  it("a barber adds and deletes their own portfolio photo", async () => {
    await linkCard(U.empA);
    await assertSucceeds(setDoc(photo(as(U.empA)), entry({ minutes: 20 })));
    await assertSucceeds(getDoc(photo(as(U.customer))));
    await assertFails(deleteDoc(photo(as(U.ownerA))));
    await assertSucceeds(deleteDoc(photo(as(U.empA))));
  });
  it("others cannot write a barber's portfolio", async () => {
    await linkCard(U.empA);
    await assertFails(setDoc(photo(as(U.customer)), entry()));
    await assertFails(setDoc(photo(as(U.empB)), entry()));
    await assertFails(setDoc(photo(as(U.ownerA)), entry()));
  });
  it("rejects invalid portfolio data", async () => {
    await linkCard(U.empA);
    await assertFails(
      setDoc(photo(as(U.empA)), entry({ imageUrl: "https://x.test/a.jpg" })),
    );
    await assertFails(setDoc(photo(as(U.empA)), entry({ category: "other" })));
    await assertFails(setDoc(photo(as(U.empA)), entry({ extra: true })));
  });
});
