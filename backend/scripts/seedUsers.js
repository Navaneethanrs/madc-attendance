// Creates (or updates the password for) the default admin and scanner
// accounts, using credentials from .env. Safe to re-run.
//
// Usage:  npm run seed:users
require('dotenv').config();
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');

async function run() {
  await mongoose.connect(process.env.MONGODB_URI);
  console.log('Connected to MongoDB.');

  const accounts = [
    {
      username: (process.env.DEFAULT_ADMIN_USERNAME || 'admin').toLowerCase(),
      password: process.env.DEFAULT_ADMIN_PASSWORD || 'madc@admin123',
      role: 'admin',
      displayName: 'MADC Admin',
    },
    {
      username: (process.env.DEFAULT_SCANNER_USERNAME || 'scanner').toLowerCase(),
      password: process.env.DEFAULT_SCANNER_PASSWORD || 'madc@scan123',
      role: 'scanner',
      displayName: 'MADC Scanner',
    },
  ];

  for (const acc of accounts) {
    const passwordHash = await bcrypt.hash(acc.password, 10);
    const user = await User.findOneAndUpdate(
      { username: acc.username },
      { username: acc.username, passwordHash, role: acc.role, displayName: acc.displayName, active: true },
      { upsert: true, new: true }
    );
    console.log(`Seeded ${user.role} account: ${user.username}`);
  }

  console.log('\nDone. Login with:');
  accounts.forEach((a) => console.log(`  ${a.role.padEnd(8)} -> username: ${a.username}  password: ${a.password}`));

  await mongoose.disconnect();
}

run().catch((err) => {
  console.error('Seeding failed:', err);
  process.exit(1);
});
