const functions = require('firebase-functions');
const admin = require('firebase-admin');
const {
  assertAnonymousRegistration,
  assertAnonymousSwitchRequest,
  hashSecret,
} = require('./anonymous_switch_credentials');
const { publishDailyLyric } = require('./daily_lyric');
const {
  LIKE_NOTIFICATION_AT,
  COMMENT_NOTIFICATION_AT,
  claimHourlyNotificationSlot,
} = require('./notification_throttle');

admin.initializeApp();

function publicUserName(raw) {
  if (!raw || typeof raw !== 'string') return '誰か';
  const t = raw.trim();
  if (!t) return '誰か';
  if (t.startsWith('anonymous+') && t.includes('@')) return '匿名ユーザー';
  if (/^匿名ユーザー[\s·．.][\w.\-]+$/.test(t)) return '匿名ユーザー';
  return t;
}

/**
 * 投稿にいいねが付いたら投稿者へプッシュ＋アプリ内通知を作成する。
 * 同じ投稿者へのいいね通知は1時間に1件まで。
 * デプロイ: firebase deploy --only functions:notifyOnPostLike
 */
exports.notifyOnPostLike = functions.firestore
  .document('posts/{postId}/likedUsers/{likerId}')
  .onCreate(async (snap, context) => {
    const postId = context.params.postId;
    const likerId = context.params.likerId;
    if (!postId || !likerId) return null;

    const db = admin.firestore();
    const postSnap = await db.collection('posts').doc(postId).get();
    if (!postSnap.exists) return null;

    const posterId = postSnap.data().posterId;
    if (!posterId || posterId === likerId) return null;

    const slot = await claimHourlyNotificationSlot(
      db,
      posterId,
      LIKE_NOTIFICATION_AT,
      () => admin.firestore.FieldValue.serverTimestamp(),
    );
    if (!slot.claimed) {
      functions.logger.info('Skip like notification within the hourly limit', {
        posterId,
        postId,
      });
      return null;
    }

    const [posterSnap, likerSnap] = await Promise.all([
      db.collection('users').doc(posterId).get(),
      db.collection('users').doc(likerId).get(),
    ]);

    const likerName = publicUserName(likerSnap.data() && likerSnap.data().userName);
    const fcmToken = posterSnap.data() && posterSnap.data().fcmToken;

    await db.collection('users').doc(posterId).collection('notifications').add({
      type: 'like',
      postId,
      fromUserId: likerId,
      fromUserName: likerName,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    if (!fcmToken) {
      functions.logger.info('No fcmToken for poster', { posterId });
      return null;
    }

    try {
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: 'いいねされました',
          body: `${likerName}さんがあなたの歌詞にいいねしました`,
        },
        data: {
          type: 'like',
          postId,
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
            },
          },
        },
      });
    } catch (e) {
      functions.logger.error('FCM send failed', e);
    }

    return null;
  });

/**
 * 投稿にコメントが付いたら投稿者へプッシュ＋アプリ内通知を作成する。
 * 同じ投稿者へのコメント通知は1時間に1件まで。
 * デプロイ: firebase deploy --only functions:notifyOnPostComment
 */
exports.notifyOnPostComment = functions.firestore
  .document('posts/{postId}/comments/{commentId}')
  .onCreate(async (snap, context) => {
    const postId = context.params.postId;
    const commentId = context.params.commentId;
    if (!postId || !commentId) return null;

    const commentData = snap.data() || {};
    const commenterId = commentData.posterId;
    if (!commenterId) return null;

    const rawComment = typeof commentData.comment === 'string' ? commentData.comment.trim() : '';
    const commentPreview =
      rawComment.length > 80 ? `${rawComment.slice(0, 80)}…` : rawComment;

    const db = admin.firestore();
    const postSnap = await db.collection('posts').doc(postId).get();
    if (!postSnap.exists) return null;

    const posterId = postSnap.data().posterId;
    if (!posterId || posterId === commenterId) return null;

    const slot = await claimHourlyNotificationSlot(
      db,
      posterId,
      COMMENT_NOTIFICATION_AT,
      () => admin.firestore.FieldValue.serverTimestamp(),
    );
    if (!slot.claimed) {
      functions.logger.info('Skip comment notification within the hourly limit', {
        posterId,
        postId,
      });
      return null;
    }

    const [posterSnap, commenterSnap] = await Promise.all([
      db.collection('users').doc(posterId).get(),
      db.collection('users').doc(commenterId).get(),
    ]);

    const commenterName = publicUserName(
      commenterSnap.data() && commenterSnap.data().userName,
    );
    const fcmToken = posterSnap.data() && posterSnap.data().fcmToken;

    await db.collection('users').doc(posterId).collection('notifications').add({
      type: 'comment',
      postId,
      commentId,
      commentPreview,
      fromUserId: commenterId,
      fromUserName: commenterName,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    if (!fcmToken) {
      functions.logger.info('No fcmToken for poster', { posterId });
      return null;
    }

    const pushBody = commentPreview
      ? `${commenterName}さん: ${commentPreview}`
      : `${commenterName}さんがあなたの歌詞にコメントしました`;

    try {
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: 'コメントされました',
          body: pushBody,
        },
        data: {
          type: 'comment',
          postId,
          commentId,
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
            },
          },
        },
      });
    } catch (e) {
      functions.logger.error('FCM send failed', e);
    }

    return null;
  });

/**
 * 匿名アカウント本人が切替用の秘密鍵を登録する。
 * デプロイ: firebase deploy --only functions:registerAnonymousSwitchSecret,functions:createAnonymousSwitchToken
 */
exports.registerAnonymousSwitchSecret = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'ログインが必要です。');
  }

  const secret = data && data.secret;
  let secretHash;
  try {
    secretHash = assertAnonymousRegistration(context.auth, secret);
  } catch (e) {
    throw new functions.https.HttpsError(e.code, e.message);
  }

  await admin.firestore()
    .collection('anonymousSwitchCredentials')
    .doc(context.auth.uid)
    .collection('devices')
    .doc(secretHash)
    .set({
      secretHash,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

  return { registered: true };
});

/**
 * 秘密鍵を持つ端末に、保存済み匿名アカウントのカスタムトークンを発行する。
 * デプロイ: firebase deploy --only functions:registerAnonymousSwitchSecret,functions:createAnonymousSwitchToken
 */
exports.createAnonymousSwitchToken = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'ログインが必要です。');
  }
  const targetUid = data && data.uid;
  const secret = data && data.secret;
  if (typeof targetUid !== 'string' || targetUid.length === 0) {
    throw new functions.https.HttpsError('invalid-argument', 'uid が必要です。');
  }

  let target;
  try {
    target = await admin.auth().getUser(targetUid);
  } catch (e) {
    if (e.code === 'auth/user-not-found') {
      throw new functions.https.HttpsError('not-found', 'ユーザーが見つかりません。');
    }
    throw e;
  }

  const credentialRef = admin.firestore()
    .collection('anonymousSwitchCredentials')
    .doc(targetUid)
    .collection('devices');
  let credentialHash;
  try {
    const requestedHash = hashSecret(secret);
    const credential = await credentialRef.doc(requestedHash).get();
    credentialHash = assertAnonymousSwitchRequest({
      auth: context.auth,
      uid: targetUid,
      secret,
      userRecord: target,
      storedSecretHash: credential.exists ? credential.data().secretHash : null,
    });
  } catch (e) {
    throw new functions.https.HttpsError(e.code, e.message);
  }

  if (!credentialHash) {
    throw new functions.https.HttpsError('permission-denied', '切り替え用の秘密鍵を確認できませんでした。');
  }
  const token = await admin.auth().createCustomToken(targetUid);
  return { token };
});

/**
 * 毎日12:00（日本時間）に今日の歌詞を確定し、プッシュ通知を送る。
 * 管理者がその日付を選んでいればそれを使い、未設定なら投稿から自動で1件選ぶ。
 * デプロイ: firebase deploy --only functions:publishDailyLyric
 */
exports.publishDailyLyric = functions.pubsub
  .schedule('0 12 * * *')
  .timeZone('Asia/Tokyo')
  .onRun(async () => {
    const result = await publishDailyLyric(admin.firestore(), admin.messaging());
    functions.logger.info('publishDailyLyric', result);
    return null;
  });
