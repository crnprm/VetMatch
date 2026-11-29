import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, setDoc, Timestamp } from 'firebase/firestore';

const here = path.dirname(fileURLToPath(import.meta.url));

/// Starts a test environment against the emulator that `npm test` runs.
export async function createEnv() {
  return initializeTestEnvironment({
    projectId: 'demo-vetmatch',
    firestore: {
      rules: readFileSync(path.join(here, '..', '..', 'firestore.rules'), 'utf8'),
    },
  });
}

export const ts = (date) => Timestamp.fromDate(date);
export const daysAgo = (n) => ts(new Date(Date.now() - n * 24 * 60 * 60 * 1000));
export const minutesAgo = (n) => ts(new Date(Date.now() - n * 60 * 1000));

/// Writes [docs] ({path: data}) with the rules turned off.
export async function seed(env, docs) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const [p, d] of Object.entries(docs)) await setDoc(doc(db, p), d);
  });
}

export const owner = (name) => ({ role: 'owner', name, shareCode: 'VM-' + name.toUpperCase() });

export const pet = (ownerId, over = {}) => ({
  ownerId,
  name: 'Pamuk',
  species: 'cat',
  breed: 'sphynx',
  sex: 'female',
  birthDate: ts(new Date(2024, 0, 1)),
  neutered: false,
  chipNo: '900000000000001',
  active: true,
  ...over,
});

/// Two owners, a vet, a clinic and one sphynx pet each (alice female, bob male).
export function baseData() {
  return {
    'users/alice': owner('alice'),
    'users/bob': owner('bob'),
    'users/carol': owner('carol'),
    'users/vet1': { role: 'vet', name: 'Dr. Ece', shareCode: 'VM-V1', clinicId: 'clinic1' },
    'users/vet2': { role: 'vet', name: 'Dr. Can', shareCode: 'VM-V2', clinicId: 'clinic2' },
    'clinics/clinic1': {
      name: 'Kayısı', species: ['cat'], capabilities: [], address: 'a', phone: '1',
      workingHours: [], googleRating: 4.5,
    },
    'pets/petA': pet('alice'),
    'pets/petB': pet('bob', { name: 'Duman', sex: 'male' }),
  };
}
