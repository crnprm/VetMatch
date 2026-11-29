import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc, updateDoc, writeBatch, serverTimestamp } from 'firebase/firestore';
import { baseData, createEnv, seed } from './helpers.js';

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

describe('users', () => {
  test('a user cannot create themselves as a vet', async () => {
    await assertFails(setDoc(doc(db('dave'), 'users/dave'), { role: 'vet', name: 'D', shareCode: 'VM-D' }));
    await assertSucceeds(setDoc(doc(db('dave'), 'users/dave'), { role: 'owner', name: 'D', shareCode: 'VM-D' }));
  });

  test('a user cannot create someone else or set a clinic', async () => {
    await assertFails(setDoc(doc(db('dave'), 'users/erin'), { role: 'owner', name: 'E', shareCode: 'VM-E' }));
    await assertFails(setDoc(doc(db('dave'), 'users/dave'), { role: 'owner', name: 'D', shareCode: 'VM-D', clinicId: 'clinic1' }));
  });

  test('the owner updates name and place but not role or share code', async () => {
    await assertSucceeds(updateDoc(doc(db('alice'), 'users/alice'), { name: 'Ayşe', city: 'Malatya', district: 'Battalgazi' }));
    await assertFails(updateDoc(doc(db('alice'), 'users/alice'), { role: 'vet' }));
    await assertFails(updateDoc(doc(db('alice'), 'users/alice'), { shareCode: 'VM-X' }));
    await assertFails(updateDoc(doc(db('bob'), 'users/alice'), { name: 'X' }));
  });

  test('signed-out users read nothing', async () => {
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users/alice')));
  });
});

describe('contact', () => {
  beforeEach(async () => {
    await seed(env, {
      'users/alice/private/contact': { phone: '+905550000001', address: 'Malatya' },
      'users/bob/private/contact': { phone: '+905550000002' },
      'matchRequests/petB_petA': {
        fromPetId: 'petB', toPetId: 'petA', fromOwnerId: 'bob', toOwnerId: 'alice',
        status: 'pending', createdAt: new Date(), resendAllowed: false, sendCount: 1, windowStart: new Date(),
      },
    });
  });

  const accept = (uid) => {
    const b = writeBatch(db(uid));
    b.update(doc(db(uid), 'matchRequests/petB_petA'), { status: 'accepted' });
    b.set(doc(db(uid), 'contactShares/alice_bob'), {
      userIds: ['alice', 'bob'], matchRequestId: 'petB_petA', createdAt: serverTimestamp(),
    });
    return b.commit();
  };

  test('the owner reads and writes their own contact', async () => {
    await assertSucceeds(getDoc(doc(db('alice'), 'users/alice/private/contact')));
    await assertSucceeds(setDoc(doc(db('alice'), 'users/alice/private/contact'), { phone: '1', address: 'x' }));
    await assertFails(setDoc(doc(db('bob'), 'users/alice/private/contact'), { phone: '1' }));
  });

  test('the phone is hidden until accepted, visible after, hidden again after blocking', async () => {
    await assertFails(getDoc(doc(db('bob'), 'users/alice/private/contact')));
    await assertSucceeds(accept('alice'));
    await assertSucceeds(getDoc(doc(db('bob'), 'users/alice/private/contact')));
    await assertSucceeds(getDoc(doc(db('alice'), 'users/bob/private/contact')));
    await assertFails(getDoc(doc(db('carol'), 'users/alice/private/contact')));

    const b = writeBatch(db('alice'));
    b.set(doc(db('alice'), 'users/alice/private/blocks'), { userIds: ['bob'] });
    b.delete(doc(db('alice'), 'contactShares/alice_bob'));
    await assertSucceeds(b.commit());
    await assertFails(getDoc(doc(db('bob'), 'users/alice/private/contact')));
  });

  test('a contact share cannot be created without accepting in the same batch', async () => {
    await assertFails(setDoc(doc(db('alice'), 'contactShares/alice_bob'), {
      userIds: ['alice', 'bob'], matchRequestId: 'petB_petA', createdAt: serverTimestamp(),
    }));
    // The sender cannot accept their own request.
    await assertFails(accept('bob'));
  });

  test('blocking can delete a share that does not exist', async () => {
    await assertSucceeds(deleteDoc(doc(db('alice'), 'contactShares/alice_bob')));
  });

  test('a third user cannot delete a share', async () => {
    await assertSucceeds(accept('alice'));
    await assertFails(deleteDoc(doc(db('carol'), 'contactShares/alice_bob')));
  });
});

describe('blocks and notifications', () => {
  test('only the owner reads and writes the block list', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'users/alice/private/blocks'), { userIds: ['bob'] }));
    await assertSucceeds(getDoc(doc(db('alice'), 'users/alice/private/blocks')));
    await assertFails(getDoc(doc(db('bob'), 'users/alice/private/blocks')));
    await assertFails(setDoc(doc(db('bob'), 'users/alice/private/blocks'), { userIds: [] }));
  });

  test('only the owner reads and writes notification state', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'users/alice/private/notifications'), { seen: ['a'], deleted: [] }));
    await assertFails(getDoc(doc(db('bob'), 'users/alice/private/notifications')));
    await assertFails(setDoc(doc(db('alice'), 'users/alice/private/notifications'), { other: 1 }));
  });
});

describe('spam senders', () => {
  test('the sender can flag but not read or delete; the receiver reads and deletes', async () => {
    await assertSucceeds(setDoc(doc(db('bob'), 'users/alice/spamSenders/bob'), { flaggedAt: serverTimestamp() }));
    await assertFails(getDoc(doc(db('bob'), 'users/alice/spamSenders/bob')));
    await assertFails(deleteDoc(doc(db('bob'), 'users/alice/spamSenders/bob')));
    await assertSucceeds(getDoc(doc(db('alice'), 'users/alice/spamSenders/bob')));
    await assertSucceeds(deleteDoc(doc(db('alice'), 'users/alice/spamSenders/bob')));
  });

  test('nobody can flag someone else', async () => {
    await assertFails(setDoc(doc(db('carol'), 'users/alice/spamSenders/bob'), { flaggedAt: serverTimestamp() }));
  });
});

describe('photos', () => {
  const photo = { imageBase64: 'abc' };
  test('users write only their own photo', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'userPhotos/alice'), photo));
    await assertFails(setDoc(doc(db('bob'), 'userPhotos/alice'), photo));
    await assertSucceeds(getDoc(doc(db('bob'), 'userPhotos/alice')));
  });

  test('photos over 900 KB are rejected', async () => {
    await assertFails(setDoc(doc(db('alice'), 'userPhotos/alice'), { imageBase64: 'a'.repeat(900 * 1024 + 1) }));
  });

  test('only the pet owner writes the pet photo', async () => {
    await assertSucceeds(setDoc(doc(db('alice'), 'petPhotos/petA'), photo));
    await assertFails(setDoc(doc(db('bob'), 'petPhotos/petA'), photo));
  });

  test('only a vet of the clinic writes the clinic photo', async () => {
    await assertSucceeds(setDoc(doc(db('vet1'), 'clinicPhotos/clinic1'), photo));
    await assertFails(setDoc(doc(db('vet2'), 'clinicPhotos/clinic1'), photo));
    await assertFails(setDoc(doc(db('alice'), 'clinicPhotos/clinic1'), photo));
  });
});
