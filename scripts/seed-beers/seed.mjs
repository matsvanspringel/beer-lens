// Zet de bierdataset (beers.json) in Firestore.
// Gebruik: zie README.md in deze map.
import { readFile } from 'node:fs/promises';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const AXES = ['bitter', 'sweet', 'sour', 'fruity', 'malty', 'hoppy'];

function validate(beer) {
  const errors = [];
  if (!/^[a-z0-9_]{1,64}$/.test(beer.id ?? '')) errors.push('id: alleen a-z, 0-9 en _');
  for (const key of ['name', 'brewery', 'style', 'color', 'colorName', 'description']) {
    if (typeof beer[key] !== 'string' || beer[key].length === 0) errors.push(`${key} ontbreekt`);
  }
  if (!/^#[0-9A-Fa-f]{6}$/.test(beer.color ?? '')) errors.push('color: gebruik #RRGGBB');
  if (typeof beer.abv !== 'number' || beer.abv < 0 || beer.abv > 20) errors.push('abv: 0-20');
  for (const axis of AXES) {
    const v = beer.flavorProfile?.[axis];
    if (!Number.isInteger(v) || v < 0 || v > 5) errors.push(`flavorProfile.${axis}: 0-5`);
  }
  return errors;
}

const beers = JSON.parse(await readFile(new URL('./beers.json', import.meta.url), 'utf8'));
const problems = beers.flatMap((b) => validate(b).map((e) => `${b.id ?? '?'}: ${e}`));
if (problems.length > 0) {
  console.error('Ongeldige dataset:\n' + problems.join('\n'));
  process.exit(1);
}

const projectId = process.env.FIREBASE_PROJECT_ID ?? 'beerlens-z07vu';
initializeApp({ credential: applicationDefault(), projectId });
const db = getFirestore();

const batch = db.batch();
for (const { id, ...data } of beers) {
  batch.set(db.collection('beers').doc(id), data);
}
await batch.commit();
console.log(`${beers.length} bieren bewaard in project ${projectId}.`);
