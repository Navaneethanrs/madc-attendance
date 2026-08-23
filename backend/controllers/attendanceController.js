const Member = require('../models/Member');
const Attendance = require('../models/Attendance');
const { todayString, isValidDateString } = require('../utils/date');

// Shared logic used by both /scan and /manual. The only difference
// between the two entry points is the `method` value that gets stored,
// so both routes funnel into this function to guarantee identical
// duplicate-attendance protection.
async function markAttendance({ rollNumberRaw, method, markedBy, dateOverride, markedAtOverride }) {
  const rollNumber = (rollNumberRaw || '').trim().toUpperCase();

  if (!rollNumber) {
    return { httpStatus: 400, body: { success: false, message: 'Roll number is required.' } };
  }

  const member = await Member.findOne({ rollNumber });
  if (!member) {
    return {
      httpStatus: 404,
      body: { success: false, message: 'Member Not Found. Please check the Roll Number.' },
    };
  }

  const date = (dateOverride && isValidDateString(dateOverride)) ? dateOverride : todayString();

  try {
    const recordData = {
      rollNumber: member.rollNumber,
      memberName: member.name,
      date,
      status: 'present',
      method,
      markedBy: markedBy || '',
    };
    if (markedAtOverride) {
      recordData.markedAt = new Date(markedAtOverride);
    }
    const record = await Attendance.create(recordData);

    return {
      httpStatus: 201,
      body: {
        success: true,
        message: 'Attendance marked successfully.',
        data: {
          rollNumber: member.rollNumber,
          name: member.name,
          dept: member.dept,
          year: member.year,
          date: record.date,
          time: record.markedAt,
          method: record.method,
        },
      },
    };
  } catch (err) {
    // E11000 duplicate key -> the {rollNumber, date} unique index caught
    // a repeat scan/entry for the same member on the same day.
    if (err.code === 11000) {
      return {
        httpStatus: 409,
        body: {
          success: false,
          alreadyMarked: true,
          message: 'Attendance already marked.',
          data: {
            rollNumber: member.rollNumber,
            name: member.name,
            date,
          },
        },
      };
    }
    throw err;
  }
}

async function scan(req, res) {
  try {
    const { rollNumber, date, markedAt } = req.body;
    const result = await markAttendance({
      rollNumberRaw: rollNumber,
      method: 'scanner',
      markedBy: req.user?.username,
      dateOverride: date,
      markedAtOverride: markedAt,
    });
    return res.status(result.httpStatus).json(result.body);
  } catch (err) {
    console.error('Scan attendance error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function manual(req, res) {
  try {
    const { rollNumber, date, markedAt } = req.body;
    const result = await markAttendance({
      rollNumberRaw: rollNumber,
      method: 'manual',
      markedBy: req.user?.username,
      dateOverride: date,
      markedAtOverride: markedAt,
    });
    return res.status(result.httpStatus).json(result.body);
  } catch (err) {
    console.error('Manual attendance error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

// Roll number lookup without marking attendance - used by the manual
// entry screen's "SEARCH" step before the operator confirms.
async function lookup(req, res) {
  try {
    const rollNumber = (req.params.rollNumber || '').trim().toUpperCase();
    const member = await Member.findOne({ rollNumber });
    if (!member) {
      return res.status(404).json({ success: false, message: 'Member Not Found. Please check the Roll Number.' });
    }
    const date = todayString();
    const existing = await Attendance.findOne({ rollNumber, date });
    return res.json({
      success: true,
      data: {
        rollNumber: member.rollNumber,
        name: member.name,
        dept: member.dept,
        year: member.year,
        alreadyMarked: !!existing,
        markedAt: existing ? existing.markedAt : null,
      },
    });
  } catch (err) {
    console.error('Lookup error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function today(req, res) {
  try {
    const date = todayString();
    const records = await Attendance.find({ date }).sort({ markedAt: -1 });
    return res.json({ success: true, data: { date, count: records.length, records } });
  } catch (err) {
    console.error('Today attendance error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

function resolveDate(req) {
  const q = req.query.date;
  if (q && isValidDateString(q)) return q;
  return todayString();
}

async function present(req, res) {
  try {
    const date = resolveDate(req);
    const search = (req.query.search || '').trim();

    let records = await Attendance.find({ date }).sort({ markedAt: -1 });

    if (search) {
      const re = new RegExp(search, 'i');
      records = records.filter((r) => re.test(r.rollNumber) || re.test(r.memberName));
    }

    return res.json({ success: true, data: { date, count: records.length, records } });
  } catch (err) {
    console.error('Present list error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function absent(req, res) {
  try {
    const date = resolveDate(req);
    const search = (req.query.search || '').trim();

    const presentDocs = await Attendance.find({ date }).select('rollNumber');
    const presentRolls = new Set(presentDocs.map((d) => d.rollNumber));

    let members = await Member.find({ active: true }).sort({ rollNumber: 1 });
    let absentMembers = members.filter((m) => !presentRolls.has(m.rollNumber));

    if (search) {
      const re = new RegExp(search, 'i');
      absentMembers = absentMembers.filter((m) => re.test(m.rollNumber) || re.test(m.name));
    }

    return res.json({ success: true, data: { date, count: absentMembers.length, members: absentMembers } });
  } catch (err) {
    console.error('Absent list error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

async function history(req, res) {
  try {
    const date = resolveDate(req);
    const totalMembers = await Member.countDocuments({ active: true });
    const presentCount = await Attendance.countDocuments({ date });
    const absentCount = Math.max(totalMembers - presentCount, 0);
    const percentage = totalMembers > 0 ? Math.round((presentCount / totalMembers) * 1000) / 10 : 0;

    return res.json({
      success: true,
      data: {
        date,
        totalMembers,
        present: presentCount,
        absent: absentCount,
        attendancePercentage: percentage,
      },
    });
  } catch (err) {
    console.error('History error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

// Distinct list of dates that have at least one attendance record - lets
// the Admin app populate a date picker without guessing.
async function sessions(req, res) {
  try {
    const dates = await Attendance.distinct('date');
    dates.sort().reverse();
    return res.json({ success: true, data: dates });
  } catch (err) {
    console.error('Sessions error:', err);
    return res.status(500).json({ success: false, message: 'Unable to connect to server. Please try again.' });
  }
}

module.exports = { scan, manual, lookup, today, present, absent, history, sessions };
