#!/usr/bin/env node
/**
 * Script to seed Spanish postal codes into Firestore including locality data.
 *
 * Usage:
 *   1. npm install firebase-admin csv-parser
 *   2. export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json
 *   3. Place a CSV file with the columns "codigo_postal", "localidad" y
 *      "provincia" (o nombres equivalentes) en tools/data/spain_postal_codes.csv.
 *   4. node tools/seed_postal_codes.js
 */

const fs = require('fs');
const path = require('path');
const csv = require('csv-parser');
const admin = require('firebase-admin');

const DATA_FILE = path.join(__dirname, 'data', 'spain_postal_codes.csv');
const BATCH_SIZE = 400;

function ensureEnv() {
  if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    console.error(
      'GOOGLE_APPLICATION_CREDENTIALS environment variable not set.\n' +
      'Please point it to your Firebase service account JSON file.'
    );
    process.exit(1);
  }
}

function ensureDataFile() {
  if (!fs.existsSync(DATA_FILE)) {
    console.error(
      `No se encontró el archivo de datos en ${DATA_FILE}.\n` +
      'Coloca un CSV llamado "spain_postal_codes.csv" en tools/data/ con al menos las columnas:\n' +
      'codigo_postal y localidad (delimitado por ; o ,).'
    );
    process.exit(1);
  }
}

function detectSeparator(sampleLine) {
  const commaCount = (sampleLine.match(/,/g) || []).length;
  const semicolonCount = (sampleLine.match(/;/g) || []).length;
  if (semicolonCount > commaCount) {
    return ';';
  }
  return ',';
}

function normaliseString(value) {
  if (!value) return '';
  return value.toString().trim();
}

function capitalise(value) {
  if (!value) return '';
  return value
    .toLowerCase()
    .split(' ')
    .filter(Boolean)
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(' ');
}

async function loadPostalData() {
  ensureDataFile();
  const firstLine = fs
    .readFileSync(DATA_FILE, 'utf8')
    .split(/\r?\n/)
    .find((line) => line.trim().length > 0);
  const separator = detectSeparator(firstLine ?? '');

  const postalMap = new Map();

  await new Promise((resolve, reject) => {
    fs.createReadStream(DATA_FILE)
      .pipe(csv({ separator }))
      .on('data', (row) => {
        try {
          const codeRaw =
            row.codigo_postal ??
            row.CODIGO_POSTAL ??
            row.codigoPostal ??
            row.CP ??
            row.cp ??
            row.postal ??
            row['Codigo Postal'] ??
            '';
          const localityRaw =
            row.localidad ??
            row.LOCALIDAD ??
            row.municipio ??
            row.MUNICIPIO ??
            row.poblacion ??
            row.POBLACION ??
            row['Nombre municipio'] ??
            row['Localidad'] ??
            '';

          const code = normaliseString(codeRaw);
          const locality = capitalise(normaliseString(localityRaw));

          if (!code || !locality) {
            return;
          }
          const normalizedCode = code.padStart(5, '0');

          const existing = postalMap.get(normalizedCode);
          if (existing) {
            // Keep the alphabetically first locality to have deterministic value.
            if (locality.localeCompare(existing) < 0) {
              postalMap.set(normalizedCode, locality);
            }
          } else {
            postalMap.set(normalizedCode, locality);
          }
        } catch (err) {
          console.warn('Fila ignorada por error de parseo', err);
        }
      })
      .on('end', resolve)
      .on('error', reject);
  });

  return postalMap;
}

async function seedPostalCodes() {
  ensureEnv();
  const postalMap = await loadPostalData();

  if (postalMap.size === 0) {
    console.error(
      'No se generó ningún código postal. Revisa el contenido del CSV.'
    );
    process.exit(1);
  }

  admin.initializeApp();
  const db = admin.firestore();
  const collection = db.collection('locations');

  console.log(
    `Seeding ${postalMap.size} postal codes into Firestore collection "locations"...`
  );

  let batch = db.batch();
  let operationsInBatch = 0;
  let total = 0;

  const entries = Array.from(postalMap.entries()).sort((a, b) =>
    a[0].localeCompare(b[0])
  );

  for (const [code, locality] of entries) {
    const docRef = collection.doc(code);
    batch.set(docRef, {
      code,
      name: locality,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    operationsInBatch += 1;
    total += 1;

    if (operationsInBatch >= BATCH_SIZE) {
      console.log(`Ready committed ${total} postal codes...`);
      await batch.commit();
      console.log(`Committed ${total} postal codes...`);
      batch = db.batch();
      operationsInBatch = 0;
    }
  }

  if (operationsInBatch > 0) {
    await batch.commit();
  }

  console.log(`Finished seeding ${total} postal codes.`);
  process.exit(0);
}

seedPostalCodes().catch((err) => {
  console.error('Failed to seed postal codes:', err);
  process.exit(1);
});
