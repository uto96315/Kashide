const crypto = require('node:crypto');

const SECRET_PATTERN = /^[A-Za-z0-9_-]{43}$/;

function credentialError(code, message) {
  const error = new Error(message);
  error.code = code;
  return error;
}

function hashSecret(secret) {
  if (typeof secret !== 'string' || !SECRET_PATTERN.test(secret)) {
    throw credentialError('invalid-argument', '切り替え用の秘密鍵が正しくありません。');
  }
  return crypto.createHash('sha256').update(secret, 'utf8').digest('hex');
}

function assertAnonymousRegistration(auth, secret) {
  if (!auth) {
    throw credentialError('unauthenticated', 'ログインが必要です。');
  }
  if (auth.token?.firebase?.sign_in_provider !== 'anonymous') {
    throw credentialError('failed-precondition', '匿名アカウントでログインしてください。');
  }
  return hashSecret(secret);
}

function assertAnonymousSwitchRequest({
  auth,
  uid,
  secret,
  userRecord,
  storedSecretHash,
}) {
  if (!auth) {
    throw credentialError('unauthenticated', 'ログインが必要です。');
  }
  if (typeof uid !== 'string' || uid.length === 0) {
    throw credentialError('invalid-argument', 'uid が必要です。');
  }

  const requestedHash = hashSecret(secret);
  if (!Array.isArray(userRecord?.providerData) || userRecord.providerData.length !== 0) {
    throw credentialError('failed-precondition', 'このアカウントは匿名アカウントではありません。');
  }
  if (typeof storedSecretHash !== 'string' || !/^[a-f0-9]{64}$/.test(storedSecretHash)) {
    throw credentialError('permission-denied', '切り替え用の秘密鍵を確認できませんでした。');
  }

  const requested = Buffer.from(requestedHash, 'hex');
  const stored = Buffer.from(storedSecretHash, 'hex');
  if (!crypto.timingSafeEqual(requested, stored)) {
    throw credentialError('permission-denied', '切り替え用の秘密鍵を確認できませんでした。');
  }
  return requestedHash;
}

module.exports = {
  assertAnonymousRegistration,
  assertAnonymousSwitchRequest,
  hashSecret,
};
