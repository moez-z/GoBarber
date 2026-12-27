const { initializeApp } = require("firebase-admin/app");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const {
  onDocumentCreated,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");

initializeApp();

const db = getFirestore();
const minute = 60 * 1000;

function reminderMessage(languageCode) {
  if (languageCode === "ar") {
    return {
      title: "تذكير بموعدك",
      body: "موعدك يبدأ بعد حوالي 30 دقيقة.",
    };
  }
  return {
    title: "Rappel de rendez-vous",
    body: "Votre rendez-vous commence dans environ 30 minutes.",
  };
}

function queueProjection(appointment) {
  if (
    !appointment ||
    appointment.status !== "checkedIn" ||
    typeof appointment.shopId !== "string" ||
    typeof appointment.barberId !== "string" ||
    !appointment.start
  ) {
    return null;
  }
  return {
    shopId: appointment.shopId,
    barberId: appointment.barberId,
    start: appointment.start,
  };
}

exports.syncCheckedInQueue = onDocumentWritten(
  { document: "appointments/{appointmentId}", region: "europe-west1" },
  async (event) => {
    const appointmentId = event.params.appointmentId;
    const previous = queueProjection(
      event.data?.before.exists ? event.data.before.data() : null,
    );
    const currentSnapshot = await db
      .collection("appointments")
      .doc(appointmentId)
      .get();
    const current = queueProjection(
      currentSnapshot.exists ? currentSnapshot.data() : null,
    );

    if (current) {
      await db
        .collection("shops")
        .doc(current.shopId)
        .collection("barberQueue")
        .doc(appointmentId)
        .set({ barberId: current.barberId, start: current.start });
    }
    if (
      previous &&
      (!current ||
        previous.shopId !== current.shopId ||
        previous.barberId !== current.barberId)
    ) {
      await db
        .collection("shops")
        .doc(previous.shopId)
        .collection("barberQueue")
        .doc(appointmentId)
        .delete();
    }
  },
);

function nextShopRating(current, rating) {
  if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
    throw new Error("Shop rating must be an integer from 1 to 5.");
  }
  const count = Number.isInteger(current?.reviews) && current.reviews >= 0
    ? current.reviews
    : 0;
  const average = count > 0 && typeof current?.rating === "number"
    ? current.rating
    : 0;
  return {
    rating: (average * count + rating) / (count + 1),
    reviews: count + 1,
  };
}

exports.aggregateShopRating = onDocumentCreated(
  {
    document: "shops/{shopId}/ratings/{appointmentId}",
    region: "europe-west1",
  },
  async (event) => {
    const ratingRef = event.data.ref;
    const shopRef = db.collection("shops").doc(event.params.shopId);
    await db.runTransaction(async (transaction) => {
      const [ratingSnapshot, shopSnapshot] = await Promise.all([
        transaction.get(ratingRef),
        transaction.get(shopRef),
      ]);
      if (!ratingSnapshot.exists || ratingSnapshot.data().processedAt) return;
      if (!shopSnapshot.exists) {
        throw new Error(`Rated shop does not exist: ${event.params.shopId}`);
      }

      const aggregate = nextShopRating(
        shopSnapshot.data(),
        ratingSnapshot.data().rating,
      );
      transaction.update(shopRef, aggregate);
      transaction.update(ratingRef, { processedAt: Timestamp.now() });
    });
  },
);

async function claimReminder(appointmentId, now) {
  const claimRef = db.collection("appointmentReminderClaims").doc(appointmentId);
  const leaseUntil = Timestamp.fromMillis(now + 5 * minute);
  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(claimRef);
    const current = snapshot.data();
    if (
      current?.state === "sent" ||
      (current?.state === "claimed" &&
        current.leaseUntil?.toMillis() > now)
    ) {
      return null;
    }
    transaction.set(claimRef, { state: "claimed", leaseUntil });
    return claimRef;
  });
}

async function sendReminder(appointmentId, appointment, now) {
  if (appointment.status !== "confirmed") return;
  const claimRef = await claimReminder(appointmentId, now);
  if (claimRef === null) return;

  try {
    const userRef = db.collection("users").doc(appointment.customerId);
    const [user, tokenSnapshot] = await Promise.all([
      userRef.get(),
      userRef.collection("notificationTokens").get(),
    ]);
    const tokenDocs = tokenSnapshot.docs;
    if (tokenDocs.length === 0) {
      await claimRef.delete();
      return;
    }

    const languageCode = user.data()?.languageCode;
    const message = reminderMessage(languageCode);
    const tokens = tokenDocs.map((doc) => doc.id).slice(0, 500);
    const result = await getMessaging().sendEachForMulticast({
      tokens,
      notification: message,
      data: { appointmentId },
      android: { priority: "high" },
    });

    const invalidTokens = [];
    result.responses.forEach((response, index) => {
      if (
        !response.success &&
        [
          "messaging/invalid-registration-token",
          "messaging/registration-token-not-registered",
        ].includes(response.error?.code)
      ) {
        invalidTokens.push(tokenDocs[index].ref.delete());
      }
    });
    await Promise.all(invalidTokens);

    if (result.successCount > 0) {
      await claimRef.set({ state: "sent", sentAt: Timestamp.now() });
    } else {
      await claimRef.delete();
    }
  } catch (error) {
    await claimRef.delete();
    throw error;
  }
}

exports.sendAppointmentReminders = onSchedule(
  { schedule: "every 1 minutes", timeZone: "UTC", region: "europe-west1" },
  async () => {
    const now = Date.now();
    const from = Timestamp.fromMillis(now + 29 * minute);
    const until = Timestamp.fromMillis(now + 31 * minute);
    const appointments = await db
      .collection("appointments")
      .where("start", ">=", from)
      .where("start", "<=", until)
      .get();

    for (const appointment of appointments.docs) {
      await sendReminder(appointment.id, appointment.data(), now);
    }
  },
);

exports.reminderMessage = reminderMessage;
exports.queueProjection = queueProjection;
exports.nextShopRating = nextShopRating;
