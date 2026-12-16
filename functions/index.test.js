const test = require("node:test");
const assert = require("node:assert/strict");
const { queueProjection, reminderMessage } = require("./index");

test("reminder copy follows the customer's language", () => {
  assert.match(reminderMessage("fr").body, /30 minutes/);
  assert.match(reminderMessage("ar").body, /30/);
  assert.match(reminderMessage(undefined).body, /30 minutes/);
});

test("the public queue projection exists only while a booking is checked in", () => {
  const appointment = {
    shopId: "shop-1",
    barberId: "barber-1",
    start: new Date("2030-01-01T10:00:00Z"),
    status: "checkedIn",
    customerId: "private-customer-id",
  };
  assert.deepEqual(queueProjection(appointment), {
    shopId: "shop-1",
    barberId: "barber-1",
    start: appointment.start,
  });
  assert.equal(queueProjection({ ...appointment, status: "completed" }), null);
});
