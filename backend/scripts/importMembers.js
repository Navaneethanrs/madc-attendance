// One-time (or repeatable) import of the club member list from an
// Excel (.xlsx) or CSV file into MongoDB. Column names are matched
// case-insensitively and understand common variants, so this works
// with both a plain "Roll Number / Name" sheet and a Google Form
// export like the one MADC actually uses (Timestamp, Email Address,
// name, roll no, dept, year, phone no, photo).
//
// Usage:
//   node scripts/importMembers.js ../data/members.csv
//   npm run import:members -- ../data/members.csv
require('dotenv').config();
const path = require('path');
const mongoose = require('mongoose');
const XLSX = require('xlsx');
const Member = require('../models/Member');

const filePath = process.argv[2];

if (!filePath) {
  console.error('Usage: node scripts/importMembers.js <path-to-excel-or-csv>');
  process.exit(1);
}

function pick(row, candidates) {
  const keys = Object.keys(row);
  for (const cand of candidates) {
    const match = keys.find((k) => k.trim().toLowerCase() === cand);
    if (match && String(row[match]).trim() !== '') return String(row[match]).trim();
  }
  return '';
}

async function run() {
  await mongoose.connect(process.env.MONGODB_URI);
  console.log('Connected to MongoDB.');

  const workbook = XLSX.readFile(path.resolve(filePath));
  const sheet = workbook.Sheets[workbook.SheetNames[0]];
  const rows = XLSX.utils.sheet_to_json(sheet, { defval: '' });

  let imported = 0;
  let updated = 0;
  let skipped = 0;
  const seenRolls = new Set();

  for (let i = 0; i < rows.length; i++) {
    const row = rows[i];
    const rollNumber = pick(row, ['roll no', 'roll number', 'rollno', 'roll_no']).toUpperCase();
    const name = pick(row, ['name', 'member name', 'student name']);
    const dept = pick(row, ['dept', 'department']);
    const yearRaw = pick(row, ['year']);
    const phone = pick(row, ['phone no', 'phone', 'phone number', 'mobile']);
    const email = pick(row, ['email address', 'email']).toLowerCase();
    const photoUrl = pick(row, ['photo', 'photo url']);

    if (!rollNumber || !name) {
      console.warn(`Row ${i + 2}: skipped (missing roll number or name)`);
      skipped += 1;
      continue;
    }

    if (seenRolls.has(rollNumber)) {
      console.warn(`Row ${i + 2}: duplicate roll number ${rollNumber} in file, keeping first occurrence`);
      skipped += 1;
      continue;
    }
    seenRolls.add(rollNumber);

    const year = yearRaw ? parseInt(yearRaw, 10) : null;

    const existing = await Member.findOne({ rollNumber });
    if (existing) {
      existing.name = name;
      if (dept) existing.dept = dept;
      if (year) existing.year = year;
      if (phone) existing.phone = phone;
      if (email) existing.email = email;
      if (photoUrl) existing.photoUrl = photoUrl;
      await existing.save();
      updated += 1;
    } else {
      await Member.create({ rollNumber, name, dept, year, phone, email, photoUrl });
      imported += 1;
    }
  }

  console.log('\nImport complete.');
  console.log(`  New members:     ${imported}`);
  console.log(`  Updated members: ${updated}`);
  console.log(`  Skipped rows:    ${skipped}`);

  await mongoose.disconnect();
}

run().catch((err) => {
  console.error('Import failed:', err);
  process.exit(1);
});
