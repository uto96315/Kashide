const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { after, before, test } = require('node:test');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc } = require('firebase/firestore');

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-kashide',
    firestore: {
      rules: fs.readFileSync(path.resolve(__dirname, '../../firestore.rules'), 'utf8'),
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

test('a user can create a post attributed to themselves', async () => {
  const db = testEnv.authenticatedContext('alice').firestore();
  await assertSucceeds(setDoc(doc(db, 'posts', 'own-post'), { posterId: 'alice' }));
});

test('a user cannot create a post attributed to another user', async () => {
  const db = testEnv.authenticatedContext('alice').firestore();
  await assertFails(setDoc(doc(db, 'posts', 'spoofed-post'), { posterId: 'victim' }));
});

test('an unauthenticated user cannot create a post', async () => {
  const db = testEnv.unauthenticatedContext().firestore();
  await assertFails(setDoc(doc(db, 'posts', 'anonymous-post'), { posterId: 'alice' }));
});

test('clients cannot read or write anonymous switch credentials', async () => {
  const db = testEnv.authenticatedContext('alice').firestore();
  const credential = doc(db, 'anonymousSwitchCredentials', 'alice', 'devices', 'secret-hash');
  await assertFails(getDoc(credential));
  await assertFails(setDoc(credential, { secretHash: 'secret-hash' }));
});
