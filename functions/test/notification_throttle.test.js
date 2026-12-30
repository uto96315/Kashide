const assert = require('node:assert/strict');
const test = require('node:test');
const {
  HOUR_MS,
  LIKE_NOTIFICATION_AT,
  shouldSendHourlyNotification,
  timestampMillis,
  claimHourlyNotificationSlot,
} = require('../notification_throttle');

test('hourly window allows the first notification and blocks the next hour', () => {
  const now = Date.parse('2026-12-29T02:00:00.000Z');
  assert.equal(shouldSendHourlyNotification(null, now), true);
  assert.equal(shouldSendHourlyNotification(now - HOUR_MS + 1, now), false);
  assert.equal(shouldSendHourlyNotification(now - HOUR_MS, now), true);
});

test('timestamp millis reads Firestore timestamps and dates', () => {
  assert.equal(timestampMillis(null), null);
  assert.equal(
    timestampMillis({ toMillis: () => 1234 }),
    1234,
  );
  assert.equal(timestampMillis(new Date(5678)), 5678);
});

function fakeDb(initial) {
  let data = initial;
  const writes = [];
  return {
    writes,
    current: () => data,
    collection() {
      return {
        doc() {
          return { id: 'poster' };
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        async get() {
          return {
            exists: data != null,
            data: () => data,
          };
        },
        update(_ref, patch) {
          writes.push(patch);
          data = { ...data, ...patch };
        },
      };
      return fn(tx);
    },
  };
}

test('claim writes the slot before sending and rejects a second claim', async () => {
  const now = Date.parse('2026-12-29T02:00:00.000Z');
  const db = fakeDb({ fcmToken: 'token' });
  const stamp = () => ({ toMillis: () => now });

  const first = await claimHourlyNotificationSlot(
    db,
    'poster',
    LIKE_NOTIFICATION_AT,
    stamp,
    now,
  );
  assert.equal(first.claimed, true);
  assert.equal(db.writes.length, 1);
  assert.equal(db.current().fcmToken, 'token');

  const second = await claimHourlyNotificationSlot(
    db,
    'poster',
    LIKE_NOTIFICATION_AT,
    stamp,
    now + 10 * 60 * 1000,
  );
  assert.equal(second.claimed, false);
  assert.equal(db.writes.length, 1);
});
