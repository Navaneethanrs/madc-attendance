const express = require('express');
const multer = require('multer');
const router = express.Router();
const ctrl = require('../controllers/memberController');
const { verifyToken, requireRole } = require('../middleware/auth');

const upload = multer({ storage: multer.memoryStorage(), limits: { fileSize: 10 * 1024 * 1024 } });

router.use(verifyToken);

// Scanner needs read access too (e.g. to show member details), admin gets full CRUD.
router.get('/', requireRole('scanner', 'admin'), ctrl.list);
router.post('/', requireRole('admin'), ctrl.create);
router.put('/:id', requireRole('admin'), ctrl.update);
router.delete('/:id', requireRole('admin'), ctrl.remove);
router.post('/import', requireRole('admin'), upload.single('file'), ctrl.importFile);

module.exports = router;
