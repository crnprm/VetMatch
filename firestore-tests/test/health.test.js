import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, writeBatch, serverTimestamp, Timestamp } from 'firebase/firestore';
import { baseData, createEnv, seed, pet } from './helpers.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, {
    ...baseData(),
    'healthRecords/rec1': {
      petId: 'petA', ownerId: 'alice', testType: 'hcm_echo', vetId: 'vet1', clinicId: 'clinic1',
      status: 'pending', createdAt: new Date(),
    },
    'healthDocuments/rec1': { ownerId: 'alice', vetId: 'vet1', imageBase64: 'abc' },
  });
});
// One Firestore instance per user, so a batch and its refs match.
const dbs = new Map();
const db = (uid) => {
  if (!dbs.has(uid)) dbs.set(uid, env.authenticatedContext(uid).firestore());
  return dbs.get(uid);
};
const inAYear = () => Timestamp.fromMillis(Date.now() + 365 * 24 * 3600 * 1000);

const submit = (uid, { petId = 'petA', vetId = 'vet1', clinicId = 'clinic1', withDoc = true } = {}) => {
  const b = writeBatch(db(uid));
  b.set(doc(db(uid), 'healthRecords/rec2'), {
    petId, ownerId: uid, testType: 'hcm_echo', vetId, clinicId, status: 'pending', createdAt: serverTimestamp(),
  });
  if (withDoc) b.set(doc(db(uid), 'healthDocuments/rec2'), { ownerId: uid, vetId, imageBase64: 'abc' });
  return b.commit();
};

describe('pets', () => {
  test('owners create active pets for themselves only', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'pets/p9'), pet('alice')));
    await assertFails(setDoc(doc(db('alice'), 'pets/p10'), pet('bob')));
    await assertFails(setDoc(doc(db('alice'), 'pets/p11'), pet('alice', { active: false })));
  });

  test('rabbits, birds and fish can be added; unknown species cannot', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'pets/p12'), pet('alice', { species: 'rabbit', breed: 'holland_lop' })));
    await assertSucceeds(setDoc(doc(db('alice'), 'pets/p13'), pet('alice', { species: 'bird', breed: 'budgerigar', chipNo: '' })));
    await assertSucceeds(setDoc(doc(db('alice'), 'pets/p14'), pet('alice', { species: 'fish', breed: 'clownfish', chipNo: '' })));
    await assertFails(setDoc(doc(db('alice'), 'pets/p15'), pet('alice', { species: 'hamster', breed: 'mixed' })));
  });

  test('only the owner updates; ownerId cannot be changed directly', async () => {
    await assertSucceeds(updateDoc(doc(db('alice'), 'pets/petA'), { active: false }));
    await assertFails(updateDoc(doc(db('bob'), 'pets/petA'), { name: 'X' }));
    await assertFails(updateDoc(doc(db('alice'), 'pets/petA'), { ownerId: 'bob' }));
    await assertFails(updateDoc(doc(db('bob'), 'pets/petA'), { ownerId: 'bob' }));
  });
});

describe('health records', () => {
  test('the owner submits a record and its document together', async () => {
    await assertSucceeds(submit('alice'));
  });

  test('a record without its document, for another pet, or a vet of another clinic fails', async () => {
    await assertFails(submit('alice', { withDoc: false }));
    await assertFails(submit('alice', { petId: 'petB' }));
    await assertFails(submit('alice', { vetId: 'vet2', clinicId: 'clinic1' }));
  });

  test('a third user cannot read the document; the owner and the vet can', async () => {
    await assertFails(getDoc(doc(db('bob'), 'healthDocuments/rec1')));
    await assertFails(getDoc(doc(db('vet2'), 'healthDocuments/rec1')));
    await assertSucceeds(getDoc(doc(db('alice'), 'healthDocuments/rec1')));
    await assertSucceeds(getDoc(doc(db('vet1'), 'healthDocuments/rec1')));
    // Records themselves are readable for eligibility.
    await assertSucceeds(getDoc(doc(db('bob'), 'healthRecords/rec1')));
  });

  test('the document cannot be changed after creation', async () => {
    await assertFails(updateDoc(doc(db('alice'), 'healthDocuments/rec1'), { imageBase64: 'x' }));
  });

  test('only the assigned vet approves or rejects', async () => {
    await assertFails(updateDoc(doc(db('vet2'), 'healthRecords/rec1'), {
      status: 'approved', approvedAt: serverTimestamp(), validUntil: inAYear(),
    }));
    await assertFails(updateDoc(doc(db('alice'), 'healthRecords/rec1'), {
      status: 'approved', approvedAt: serverTimestamp(), validUntil: inAYear(),
    }));
    await assertSucceeds(updateDoc(doc(db('vet1'), 'healthRecords/rec1'), {
      status: 'approved', approvedAt: serverTimestamp(), validUntil: inAYear(),
    }));
  });

  test('rejecting needs a reason', async () => {
    await assertFails(updateDoc(doc(db('vet1'), 'healthRecords/rec1'), { status: 'rejected', rejectionReason: '' }));
    await assertSucceeds(updateDoc(doc(db('vet1'), 'healthRecords/rec1'), { status: 'rejected', rejectionReason: 'Bulanık' }));
  });

  test('the owner withdraws a pending record, not a decided one', async () => {
    await assertFails(updateDoc(doc(db('bob'), 'healthRecords/rec1'), { status: 'withdrawn' }));
    await assertSucceeds(updateDoc(doc(db('alice'), 'healthRecords/rec1'), { status: 'withdrawn' }));
    await assertFails(updateDoc(doc(db('vet1'), 'healthRecords/rec1'), { status: 'rejected', rejectionReason: 'x' }));
  });
});
