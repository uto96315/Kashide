const assert = require('node:assert/strict');
const test = require('node:test');

const {
  assertAnonymousRegistration,
  assertAnonymousSwitchRequest,
  hashSecret,
} = require('../anonymous_switch_credentials');

const secret = 'a'.repeat(43);
const anonymousAuth = {
  uid: 'current-user',
  token: { firebase: { sign_in_provider: 'anonymous' } },
};
const anonymousUserRecord = { providerData: [] };

test('only an authenticated anonymous user can register a valid secret', () => {
  assert.equal(assertAnonymousRegistration(anonymousAuth, secret), hashSecret(secret));
  assert.throws(
    () => assertAnonymousRegistration(null, secret),
    { code: 'unauthenticated' },
  );
  assert.throws(
    () => assertAnonymousRegistration(
      { token: { firebase: { sign_in_provider: 'password' } } },
      secret,
    ),
    { code: 'failed-precondition' },
  );
  assert.throws(
    () => assertAnonymousRegistration(anonymousAuth, 'short'),
    { code: 'invalid-argument' },
  );
});

test('switch tokens require the target account secret and an anonymous target', () => {
  assert.equal(
    assertAnonymousSwitchRequest({
      auth: { uid: 'another-signed-in-user' },
      uid: 'target-user',
      secret,
      userRecord: anonymousUserRecord,
      storedSecretHash: hashSecret(secret),
    }),
    hashSecret(secret),
  );
  assert.throws(
    () => assertAnonymousSwitchRequest({
      auth: { uid: 'attacker' },
      uid: 'target-user',
      secret: 'b'.repeat(43),
      userRecord: anonymousUserRecord,
      storedSecretHash: hashSecret(secret),
    }),
    { code: 'permission-denied' },
  );
  assert.throws(
    () => assertAnonymousSwitchRequest({
      auth: { uid: 'attacker' },
      uid: 'target-user',
      secret,
      userRecord: { providerData: [{ providerId: 'password' }] },
      storedSecretHash: hashSecret(secret),
    }),
    { code: 'failed-precondition' },
  );
  assert.throws(
    () => assertAnonymousSwitchRequest({
      auth: { uid: 'attacker' },
      uid: 'target-user',
      secret,
      userRecord: anonymousUserRecord,
      storedSecretHash: null,
    }),
    { code: 'permission-denied' },
  );
});
