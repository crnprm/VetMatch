import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where, writeBatch, serverTimestamp } from 'firebase/firestore';
import { baseData, createEnv, seed, daysAgo, minutesAgo, pet } from './helpers.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, baseData());
});
// One Firestore instance per user, so a batch and its refs match.
const dbs = new Map();
const db = (uid) => {
  if (!dbs.has(uid)) dbs.set(uid, env.authenticatedContext(uid).firestore());
  return dbs.get(uid);
};
const ID = 'petB_petA';

const request = (over = {}) => ({
  fromPetId: 'petB', toPetId: 'petA', fromOwnerId: 'bob', toOwnerId: 'alice',
  status: 'pending', createdAt: minutesAgo(60), resendAllowed: false, sendCount: 1, windowStart: minutesAgo(60),
  ...over,
});

/// Bob sends (or resends) to Alice's pet. [count]/[stats] are the new counter
/// values; a window start of null means "now" (a new window).
function send({ uid = 'bob', count = 1, windowStart = null, stats = 1, statsWindow = null, flag = false } = {}) {
  const d = db(uid);
  const b = writeBatch(d);
  b.set(doc(d, 'matchRequests/' + ID), {
    fromPetId: 'petB', toPetId: 'petA', fromOwnerId: uid, toOwnerId: 'alice', status: 'pending',
    createdAt: serverTimestamp(), resendAllowed: false, sendCount: count,
    windowStart: windowStart ?? serverTimestamp(),
  });
  b.set(doc(d, 'requestStats/' + uid + '_alice'), {
    fromUid: uid, toUid: 'alice', sendCount: stats, windowStart: statsWindow ?? serverTimestamp(),
  });
  if (flag) b.set(doc(d, 'users/alice/spamSenders/' + uid), { flaggedAt: serverTimestamp() });
  return b.commit();
}

describe('sending', () => {
  test('a first request succeeds and both sides can read it', async () => {
    await assertSucceeds(send());
    await assertSucceeds(getDoc(doc(db('alice'), 'matchRequests/' + ID)));
    await assertFails(getDoc(doc(db('carol'), 'matchRequests/' + ID)));
  });

  test('sending for someone else\'s pet or to an inactive pet fails', async () => {
    await assertFails(send({ uid: 'carol' }));
    await seed(env, { 'pets/petA': pet('alice', { active: false }) });
    await assertFails(send());
  });

  test('no new request while one is pending or accepted', async () => {
    await seed(env, { ['matchRequests/' + ID]: request() });
    await assertFails(send());
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'accepted' }) });
    await assertFails(send());
  });

  test('a rejected request waits 30 days', async () => {
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'rejected', rejectedAt: daysAgo(10) }) });
    await assertFails(send());
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'rejected', rejectedAt: daysAgo(31) }) });
    await assertSucceeds(send());
  });

  test('resendAllowed lifts the wait, and only the receiver can set it', async () => {
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'rejected', rejectedAt: daysAgo(1) }) });
    await assertFails(updateDoc(doc(db('bob'), 'matchRequests/' + ID), { resendAllowed: true }));
    await assertSucceeds(updateDoc(doc(db('alice'), 'matchRequests/' + ID), { resendAllowed: true }));
    await assertSucceeds(send());
  });

  test('a cancelled request can be resent at once', async () => {
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'cancelled' }) });
    await assertSucceeds(send());
  });

  test('a withdrawn request can be resent at once', async () => {
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'withdrawn' }) });
    await assertSucceeds(send());
  });

  test('only the sender withdraws', async () => {
    await seed(env, { ['matchRequests/' + ID]: request() });
    await assertFails(updateDoc(doc(db('alice'), 'matchRequests/' + ID), { status: 'withdrawn' }));
    await assertSucceeds(updateDoc(doc(db('bob'), 'matchRequests/' + ID), { status: 'withdrawn' }));
  });

  test('a blocked user cannot send', async () => {
    await seed(env, { 'users/alice/private/blocks': { userIds: ['bob'] } });
    await assertFails(send());
  });
});

describe('reading', () => {
  test('owners list their incoming and outgoing requests (the app\'s queries)', async () => {
    await seed(env, { ['matchRequests/' + ID]: request() });
    const reqs = (uid) => collection(db(uid), 'matchRequests');
    await assertSucceeds(getDocs(query(reqs('alice'), where('toOwnerId', '==', 'alice'))));
    await assertSucceeds(getDocs(query(reqs('bob'), where('fromOwnerId', '==', 'bob'))));
    await assertFails(getDocs(query(reqs('carol'), where('toOwnerId', '==', 'alice'))));
  });

  test('a missing request or stats can be read, an existing one only by its owners', async () => {
    await assertSucceeds(getDoc(doc(db('carol'), 'matchRequests/petX_petY')));
    await assertSucceeds(getDoc(doc(db('carol'), 'requestStats/carol_alice')));
    await seed(env, { ['matchRequests/' + ID]: request() });
    await assertFails(getDoc(doc(db('carol'), 'matchRequests/' + ID)));
  });
});

describe('spam counter', () => {
  test('inside the 3-minute window the count must go up by one', async () => {
    const start = minutesAgo(1);
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'withdrawn', sendCount: 2, windowStart: start }) });
    // Reset inside the window: rejected.
    await assertFails(send({ count: 1 }));
    await assertSucceeds(send({ count: 3, windowStart: start }));
  });

  test('after the window the count starts again at one', async () => {
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'withdrawn', sendCount: 4, windowStart: minutesAgo(5) }) });
    await assertSucceeds(send({ count: 1 }));
  });

  test('the request stats must be counted in the same batch', async () => {
    const start = minutesAgo(2);
    await seed(env, { 'requestStats/bob_alice': { fromUid: 'bob', toUid: 'alice', sendCount: 3, windowStart: start } });
    await assertFails(send({ stats: 1 }));
    await assertSucceeds(send({ stats: 4, statsWindow: start }));
  });

  test('reaching 5 sends needs the spam flag in the same batch', async () => {
    const start = minutesAgo(1);
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'withdrawn', sendCount: 4, windowStart: start }) });
    await assertFails(send({ count: 5, windowStart: start }));
    await assertSucceeds(send({ count: 5, windowStart: start, flag: true }));
  });

  test('reaching 15 sends to one owner needs the spam flag', async () => {
    const start = minutesAgo(5);
    await seed(env, { 'requestStats/bob_alice': { fromUid: 'bob', toUid: 'alice', sendCount: 14, windowStart: start } });
    await assertFails(send({ stats: 15, statsWindow: start }));
    await assertSucceeds(send({ stats: 15, statsWindow: start, flag: true }));
  });
});

describe('answering', () => {
  beforeEach(async () => {
    await seed(env, { ['matchRequests/' + ID]: request() });
  });

  test('only the receiver accepts, and only with the contact share', async () => {
    await assertFails(updateDoc(doc(db('alice'), 'matchRequests/' + ID), { status: 'accepted' }));
    const b = writeBatch(db('alice'));
    b.update(doc(db('alice'), 'matchRequests/' + ID), { status: 'accepted' });
    b.set(doc(db('alice'), 'contactShares/alice_bob'), {
      userIds: ['alice', 'bob'], matchRequestId: ID, createdAt: serverTimestamp(),
    });
    await assertSucceeds(b.commit());
  });

  test('only the receiver rejects', async () => {
    await assertFails(updateDoc(doc(db('bob'), 'matchRequests/' + ID), { status: 'rejected', rejectedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(db('alice'), 'matchRequests/' + ID), { status: 'rejected', rejectedAt: serverTimestamp() }));
  });

  test('either owner cancels a pending request; others cannot', async () => {
    await assertFails(updateDoc(doc(db('carol'), 'matchRequests/' + ID), { status: 'cancelled' }));
    await assertSucceeds(updateDoc(doc(db('alice'), 'matchRequests/' + ID), { status: 'cancelled' }));
  });

  test('accepted is final', async () => {
    await seed(env, { ['matchRequests/' + ID]: request({ status: 'accepted' }) });
    await assertFails(updateDoc(doc(db('alice'), 'matchRequests/' + ID), { status: 'cancelled' }));
  });
});
