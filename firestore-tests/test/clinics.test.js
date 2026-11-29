import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, serverTimestamp } from 'firebase/firestore';
import { baseData, createEnv, seed } from './helpers.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, { ...baseData(), 'breedRules/sphynx': { species: 'cat', breed: 'Sfenks', requiredTests: [], minAgeMonths: 12, maxAgeMonths: 96 } });
});
// One Firestore instance per user, so a batch and its refs match.
const dbs = new Map();
const db = (uid) => {
  if (!dbs.has(uid)) dbs.set(uid, env.authenticatedContext(uid).firestore());
  return dbs.get(uid);
};

describe('clinics', () => {
  test('signed-in users read clinics and breed rules', async () => {
    await assertSucceeds(getDoc(doc(db('alice'), 'clinics/clinic1')));
    await assertSucceeds(getDoc(doc(db('alice'), 'breedRules/sphynx')));
    await assertFails(setDoc(doc(db('vet1'), 'breedRules/sphynx'), { species: 'cat' }));
  });

  test('only the clinic vet edits address, phone and hours', async () => {
    const info = { address: 'Yeni', phone: '2', workingHours: ['Her gün'] };
    await assertSucceeds(updateDoc(doc(db('vet1'), 'clinics/clinic1'), info));
    await assertFails(updateDoc(doc(db('vet2'), 'clinics/clinic1'), info));
    await assertFails(updateDoc(doc(db('alice'), 'clinics/clinic1'), info));
    await assertFails(updateDoc(doc(db('vet1'), 'clinics/clinic1'), { googleRating: 5 }));
    await assertFails(setDoc(doc(db('vet1'), 'clinics/new'), { name: 'X' }));
  });
});

describe('reviews', () => {
  const review = (name, rating = 5) => ({ authorName: name, rating, comment: 'İyi', createdAt: serverTimestamp() });

  test('a user writes one review, under their own uid', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'clinics/clinic1/reviews/alice'), review('alice')));
    // Saving again replaces the same single review.
    await assertSucceeds(setDoc(doc(db('alice'), 'clinics/clinic1/reviews/alice'), review('alice', 3)));
    // A second review would need a second document id.
    await assertFails(setDoc(doc(db('alice'), 'clinics/clinic1/reviews/alice2'), review('alice')));
  });

  test('rating must be 1 to 5 and the name must be the author\'s', async () => {
    await assertFails(setDoc(doc(db('alice'), 'clinics/clinic1/reviews/alice'), review('alice', 6)));
    await assertFails(setDoc(doc(db('alice'), 'clinics/clinic1/reviews/alice'), review('bob')));
  });
});
