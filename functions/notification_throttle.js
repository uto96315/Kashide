const HOUR_MS = 60 * 60 * 1000;

const LIKE_NOTIFICATION_AT = 'lastLikeNotificationAt';
const COMMENT_NOTIFICATION_AT = 'lastCommentNotificationAt';

function timestampMillis(value) {
  if (value == null) return null;
  if (typeof value.toMillis === 'function') return value.toMillis();
  if (value instanceof Date) return value.getTime();
  if (typeof value === 'number' && Number.isFinite(value)) return value;
  return null;
}

function shouldSendHourlyNotification(lastMillis, nowMillis, windowMs = HOUR_MS) {
  if (lastMillis == null) return true;
  return nowMillis - lastMillis >= windowMs;
}

/**
 * 同じ種類の通知を、1ユーザーあたり1時間に1件までに制限する。
 * 送ってよいときだけ時刻を先に書き、同時に来た通知が二重に通らないようにする。
 */
async function claimHourlyNotificationSlot(
  db,
  userId,
  fieldName,
  serverTimestamp,
  nowMs = Date.now(),
) {
  const userRef = db.collection('users').doc(userId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(userRef);
    const data = snap.exists ? snap.data() || {} : {};
    const lastMillis = timestampMillis(data[fieldName]);
    if (!shouldSendHourlyNotification(lastMillis, nowMs)) {
      return { claimed: false, userData: data };
    }
    if (snap.exists) {
      tx.update(userRef, { [fieldName]: serverTimestamp() });
    }
    return { claimed: true, userData: data };
  });
}

module.exports = {
  HOUR_MS,
  LIKE_NOTIFICATION_AT,
  COMMENT_NOTIFICATION_AT,
  timestampMillis,
  shouldSendHourlyNotification,
  claimHourlyNotificationSlot,
};
