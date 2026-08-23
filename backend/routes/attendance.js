const express = require('express');
const router = express.Router();
const ctrl = require('../controllers/attendanceController');
const { verifyToken, requireRole } = require('../middleware/auth');

router.use(verifyToken);

// Scanner + Admin can mark attendance and see today's feed.
router.post('/scan', requireRole('scanner', 'admin'), ctrl.scan);
router.post('/manual', requireRole('scanner', 'admin'), ctrl.manual);
router.get('/lookup/:rollNumber', requireRole('scanner', 'admin'), ctrl.lookup);
router.get('/today', requireRole('scanner', 'admin'), ctrl.today);

// Admin-only reporting.
router.get('/present', requireRole('admin'), ctrl.present);
router.get('/absent', requireRole('admin'), ctrl.absent);
router.get('/history', requireRole('admin'), ctrl.history);
router.get('/sessions', requireRole('admin'), ctrl.sessions);

module.exports = router;
