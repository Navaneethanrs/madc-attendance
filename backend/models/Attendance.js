const mongoose = require('mongoose');

const AttendanceSchema = new mongoose.Schema(
  {
    rollNumber: {
      type: String,
      required: true,
      trim: true,
      uppercase: true,
      index: true,
    },
    memberName: {
      type: String,
      required: true,
      trim: true,
    },
    // Stored as YYYY-MM-DD so each calendar day is its own attendance session.
    date: {
      type: String,
      required: true,
      index: true,
    },
    status: {
      type: String,
      enum: ['present'],
      default: 'present',
    },
    method: {
      type: String,
      enum: ['scanner', 'manual'],
      required: true,
    },
    markedBy: {
      type: String, // username of the scanner/admin who marked it
      default: '',
    },
    markedAt: {
      type: Date,
      default: Date.now,
    },
  },
  { timestamps: true }
);

// THE core duplicate-attendance guarantee: one member can only have
// one attendance document per date. This is enforced at the database
// level, not just in application code, so it holds even under
// concurrent scans.
AttendanceSchema.index({ rollNumber: 1, date: 1 }, { unique: true });

module.exports = mongoose.model('Attendance', AttendanceSchema);
