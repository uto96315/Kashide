const admin = require('firebase-admin');

const BACKGROUND_KEYS = [
  'rainy_window',
  'train_window',
  'sea',
  'town',
  'morning',
  'forest',
  'night',
  'anime_seisyun',
  'anime_hanabi',
  'anime_shituren',
  'anime_cyusyouga01',
  'anime_cyusyouga02',
];

function tokyoDateId(date = new Date()) {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Tokyo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(date);
}

function stableHash(value) {
  let hash = 0;
  for (const unit of value) {
    hash = (hash * 31 + unit.charCodeAt(0)) & 0x7fffffff;
  }
  return hash;
}

function backgroundKeyFor(dateId) {
  return BACKGROUND_KEYS[stableHash(dateId) % BACKGROUND_KEYS.length];
}

function firstLyricLine(text) {
  return String(text || '')
    .split('\n')
    .map((line) => line.trim())
    .find((line) => line.length > 0) || '';
}

function notificationBody(text, singName, artist) {
  const line = firstLyricLine(text);
  const clipped = line.length > 42 ? `${line.slice(0, 42)}…` : line;
  if (clipped) return `今日は「${clipped}」`;
  const song = [singName, artist].map((part) => String(part || '').trim()).filter(Boolean).join(' / ');
  return song ? `今日は ${song}` : '今日の歌詞を開いてみてください';
}

function choosePost(posts, usedIds) {
  const usable = posts.filter((post) => firstLyricLine(post.text));
  return usable.find((post) => !usedIds.has(post.id)) || usable[0] || null;
}

async function loadCandidatePosts(db) {
  const snap = await db.collection('posts').orderBy('createdAt', 'desc').limit(200).get();
  return snap.docs.map((doc) => ({
    id: doc.id,
    text: doc.get('text'),
    singName: doc.get('singName'),
    artist: doc.get('artist'),
  }));
}

async function usedPostIds(db) {
  const snap = await db.collection('dailyLyrics').limit(120).get();
  const ids = new Set();
  snap.forEach((doc) => {
    const postId = doc.get('postId');
    if (typeof postId === 'string' && postId) ids.add(postId);
  });
  return ids;
}

async function ensureDailyLyric(db, dateId) {
  const ref = db.collection('dailyLyrics').doc(dateId);
  const existing = await ref.get();
  const data = existing.data() || {};
  if (existing.exists && data.enabled === true && typeof data.postId === 'string' && data.postId) {
    const post = await db.collection('posts').doc(data.postId).get();
    return {
      dateId,
      postId: data.postId,
      text: post.get('text'),
      singName: post.get('singName'),
      artist: post.get('artist'),
    };
  }

  const chosen = choosePost(await loadCandidatePosts(db), await usedPostIds(db));
  if (!chosen) return null;
  await ref.set({
    postId: chosen.id,
    enabled: true,
    source: 'auto',
    backgroundKey: backgroundKeyFor(dateId),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    createdAt: existing.exists ? data.createdAt || admin.firestore.FieldValue.serverTimestamp() : admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });
  return { dateId, ...chosen };
}

async function claimNotification(db, dateId) {
  const ref = db.collection('dailyLyrics').doc(dateId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (snap.get('notifiedAt')) return false;
    tx.set(ref, { notifiedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
    return true;
  });
}

async function fcmTokens(db) {
  const tokens = new Set();
  let query = db.collection('users').orderBy(admin.firestore.FieldPath.documentId()).limit(300);
  while (true) {
    const snap = await query.get();
    if (snap.empty) break;
    snap.forEach((doc) => {
      const token = doc.get('fcmToken');
      if (typeof token === 'string' && token) tokens.add(token);
    });
    if (snap.size < 300) break;
    query = db.collection('users')
      .orderBy(admin.firestore.FieldPath.documentId())
      .startAfter(snap.docs[snap.docs.length - 1])
      .limit(300);
  }
  return [...tokens];
}

async function sendDailyLyricPush(messaging, tokens, dateId, body) {
  let successCount = 0;
  let failureCount = 0;
  for (let index = 0; index < tokens.length; index += 500) {
    const result = await messaging.sendEachForMulticast({
      tokens: tokens.slice(index, index + 500),
      notification: {
        title: '今日の歌詞が届いています',
        body,
      },
      data: {
        type: 'daily_lyric',
        dailyLyricId: dateId,
      },
      apns: {
        payload: {
          aps: { sound: 'default' },
        },
      },
    });
    successCount += result.successCount;
    failureCount += result.failureCount;
  }
  return { successCount, failureCount };
}

async function publishDailyLyric(db, messaging, date = new Date()) {
  const dateId = tokyoDateId(date);
  const lyric = await ensureDailyLyric(db, dateId);
  if (!lyric) return { dateId, sent: false, reason: 'no-posts' };
  const claimed = await claimNotification(db, dateId);
  if (!claimed) return { dateId, sent: false, reason: 'already-notified' };

  const tokens = await fcmTokens(db);
  if (tokens.length === 0) return { dateId, sent: false, reason: 'no-tokens' };
  try {
    const result = await sendDailyLyricPush(
      messaging,
      tokens,
      dateId,
      notificationBody(lyric.text, lyric.singName, lyric.artist),
    );
    return { dateId, sent: true, ...result };
  } catch (error) {
    await db.collection('dailyLyrics').doc(dateId).set({
      notifiedAt: admin.firestore.FieldValue.delete(),
    }, { merge: true });
    throw error;
  }
}

module.exports = {
  tokyoDateId,
  notificationBody,
  choosePost,
  backgroundKeyFor,
  publishDailyLyric,
};
