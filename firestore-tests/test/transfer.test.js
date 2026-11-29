import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where, writeBatch, serverTimestamp } from 'firebase/firestore';
import { baseData, createEnv, seed, minutesAgo } from './helpers.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, {
    ...baseData(),
    'healthRecords/rec1': {
      petId: 'petA', ownerId: 'alice', testType: 'hcm_echo', vetId: 'vet1', clinicId: 'clinic1',
      status: 'approved', createdAt: new Date(),
    },
    'healthDocuments/rec1': { ownerId: 'alice', vetId: 'vet1', imageBase64: 'abc' },
    'matchRequests/petB_petA': {
      fromPetId: 'petB', toPetId: 'petA', fromOwnerId: 'bob', toOwnerId: 'alice',
      status: 'pending', createdAt: minutesAgo(5), resendAllowed: false, sendCount: 1, windowStart: minutesAgo(5),
    },
  });
});
// One Firestore instance per user, so a batch and its refs match.
const dbs = new Map();
const db = (uid) => {
  if (!dbs.has(uid)) dbs.set(uid, env.authenticatedContext(uid).firestore());
  return dbs.get(uid);
};
const transfer = (status = 'pending') => ({
  petId: 'petA', fromOwnerId: 'alice', toOwnerId: 'carol', status, createdAt: minutesAgo(1),
});

describe('transfer', () => {
  test('only the owner sends a transfer, to an owner account', async () => {
    const t = { petId: 'petA', fromOwnerId: 'alice', toOwnerId: 'carol', status: 'pending', createdAt: serverTimestamp() };
    await assertFails(setDoc(doc(db('bob'), 'transferRequests/petA'), { ...t, fromOwnerId: 'bob' }));
    await assertFails(setDoc(doc(db('alice'), 'transferRequests/petA'), { ...t, toOwnerId: 'vet1' }));
    await assertSucceeds(setDoc(doc(db('alice'), 'transferRequests/petA'), t));
    // One open transfer per pet.
    await assertFails(setDoc(doc(db('alice'), 'transferRequests/petA'), { ...t, toOwnerId: 'bob' }));
  });

  test('accepting moves the pet, records and documents and cancels requests in one batch', async () => {
    await seed(env, { 'transferRequests/petA': transfer() });
    const d = db('carol');
    // The receiver can find the pet's pending requests.
    const pending = await assertSucceeds(getDocs(query(collection(d, 'matchRequests'),
      where('toPetId', '==', 'petA'), where('status', '==', 'pending'))));
    await assertSucceeds(getDocs(query(collection(d, 'matchRequests'),
      where('fromPetId', '==', 'petA'), where('status', '==', 'pending'))));
    // Without a pending transfer the same query is refused.
    await assertFails(getDocs(query(collection(db('bob'), 'matchRequests'), where('toPetId', '==', 'petA'))));
    const b = writeBatch(d);
    b.update(doc(d, 'transferRequests/petA'), { status: 'accepted' });
    b.update(doc(d, 'pets/petA'), { ownerId: 'carol' });
    b.update(doc(d, 'healthRecords/rec1'), { ownerId: 'carol' });
    b.update(doc(d, 'healthDocuments/rec1'), { ownerId: 'carol' });
    for (const r of pending.docs) b.update(r.ref, { status: 'cancelled' });
    await assertSucceeds(b.commit());
    await assertSucceeds(getDoc(doc(d, 'healthDocuments/rec1')));
    await assertFails(getDoc(doc(db('alice'), 'healthDocuments/rec1')));
  });

  test('the pet cannot be taken without accepting a transfer', async () => {
    await seed(env, { 'transferRequests/petA': transfer() });
    await assertFails(updateDoc(doc(db('carol'), 'pets/petA'), { ownerId: 'carol' }));
    await assertFails(updateDoc(doc(db('carol'), 'healthDocuments/rec1'), { ownerId: 'carol' }));
    // Someone who is not the receiver cannot accept.
    const d = db('bob');
    const b = writeBatch(d);
    b.update(doc(d, 'transferRequests/petA'), { status: 'accepted' });
    b.update(doc(d, 'pets/petA'), { ownerId: 'bob' });
    await assertFails(b.commit());
  });

  test('owners list their incoming and outgoing transfers (the app\'s queries)', async () => {
    await seed(env, { 'transferRequests/petA': transfer() });
    await assertSucceeds(getDocs(query(collection(db('carol'), 'transferRequests'), where('toOwnerId', '==', 'carol'))));
    await assertSucceeds(getDocs(query(collection(db('alice'), 'transferRequests'), where('fromOwnerId', '==', 'alice'))));
    await assertFails(getDocs(query(collection(db('bob'), 'transferRequests'), where('toOwnerId', '==', 'carol'))));
  });

  test('a third user cannot read a transfer', async () => {
    await seed(env, { 'transferRequests/petA': transfer() });
    await assertFails(getDoc(doc(db('bob'), 'transferRequests/petA')));
    await assertSucceeds(getDoc(doc(db('carol'), 'transferRequests/petA')));
  });

  test('the receiver rejects, the sender cancels', async () => {
    await seed(env, { 'transferRequests/petA': transfer() });
    await assertFails(updateDoc(doc(db('alice'), 'transferRequests/petA'), { status: 'rejected' }));
    await assertSucceeds(updateDoc(doc(db('carol'), 'transferRequests/petA'), { status: 'rejected' }));
    await seed(env, { 'transferRequests/petA': transfer() });
    await assertFails(updateDoc(doc(db('carol'), 'transferRequests/petA'), { status: 'cancelled' }));
    await assertSucceeds(updateDoc(doc(db('alice'), 'transferRequests/petA'), { status: 'cancelled' }));
  });
});
