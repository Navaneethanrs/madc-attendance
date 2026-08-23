const XLSX = require('xlsx');
const Member = require('../models/Member');

async function list(req, res) {
  try {
    const search = (req.query.search || '').trim();
    let query = { active: true };
    if (search) {
      const re = new RegExp(search, 'i');
      query = { active: true, $or: [{ rollNumber: re }, { name: re }] };
    }
    const members = await Member.find(query).sort({ rollNumber: 1 });
    return res.json({ success: true, data: { count: members.length, members } });
  } catch (err) {
    console.error('List members error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function create(req, res) {
  try {
    const { rollNumber, name, dept, year, phone, email } = req.body;
    if (!rollNumber || !name) {
      return res.status(400).json({ success: false, message: 'Roll number and name are required.' });
    }
    const existing = await Member.findOne({ rollNumber: rollNumber.trim().toUpperCase() });
    if (existing) {
      return res.status(409).json({ success: false, message: 'A member with this roll number already exists.' });
    }
    const member = await Member.create({ rollNumber, name, dept, year, phone, email });
    return res.status(201).json({ success: true, data: member });
  } catch (err) {
    console.error('Create member error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function update(req, res) {
  try {
    const { id } = req.params;
    const { rollNumber, name, dept, year, phone, email, active } = req.body;

    if (rollNumber) {
      const clash = await Member.findOne({ rollNumber: rollNumber.trim().toUpperCase(), _id: { $ne: id } });
      if (clash) {
        return res.status(409).json({ success: false, message: 'Another member already uses this roll number.' });
      }
    }

    const member = await Member.findByIdAndUpdate(
      id,
      { rollNumber, name, dept, year, phone, email, active },
      { new: true, runValidators: true }
    );

    if (!member) return res.status(404).json({ success: false, message: 'Member not found.' });
    return res.json({ success: true, data: member });
  } catch (err) {
    console.error('Update member error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function remove(req, res) {
  try {
    const { id } = req.params;
    const member = await Member.findByIdAndDelete(id);
    if (!member) return res.status(404).json({ success: false, message: 'Member not found.' });
    return res.json({ success: true, message: 'Member deleted.' });
  } catch (err) {
    console.error('Delete member error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

// Accepts an uploaded .xlsx/.xls/.csv file (via multer, in-memory buffer)
// and upserts members into MongoDB. Understands the common column-name
// variants clubs tend to use (roll no / roll number / rollno, name / member
// name, dept / department, etc.) so it isn't locked to one exact header.
async function importFile(req, res) {
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No file uploaded.' });
    }

    const workbook = XLSX.read(req.file.buffer, { type: 'buffer' });
    const sheet = workbook.Sheets[workbook.SheetNames[0]];
    const rows = XLSX.utils.sheet_to_json(sheet, { defval: '' });

    const pick = (row, candidates) => {
      const keys = Object.keys(row);
      for (const cand of candidates) {
        const match = keys.find((k) => k.trim().toLowerCase() === cand);
        if (match && String(row[match]).trim() !== '') return String(row[match]).trim();
      }
      return '';
    };

    const results = { imported: 0, updated: 0, invalid: [], duplicatesInFile: 0 };
    const seenRolls = new Set();

    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      const rollNumber = pick(row, ['roll no', 'roll number', 'rollno', 'roll_no']).toUpperCase();
      const name = pick(row, ['name', 'member name', 'student name']);
      const dept = pick(row, ['dept', 'department']);
      const yearRaw = pick(row, ['year']);
      const phone = pick(row, ['phone no', 'phone', 'phone number', 'mobile']);
      const email = pick(row, ['email address', 'email']).toLowerCase();

      if (!rollNumber || !name) {
        results.invalid.push({ row: i + 2, reason: 'Missing roll number or name' });
        continue;
      }

      if (seenRolls.has(rollNumber)) {
        results.duplicatesInFile += 1;
        continue; // keep the first occurrence in the file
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
        await existing.save();
        results.updated += 1;
      } else {
        await Member.create({ rollNumber, name, dept, year, phone, email });
        results.imported += 1;
      }
    }

    return res.json({ success: true, data: results });
  } catch (err) {
    console.error('Import error:', err);
    return res.status(500).json({ success: false, message: 'Unable to process the file. Please check its format.' });
  }
}

module.exports = { list, create, update, remove, importFile };
