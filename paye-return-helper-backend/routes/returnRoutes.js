const express = require('express');
const controller = require('../controllers/returnController');
const { validateListQuery } = require('../middleware/validate');
const { auth } = require('../middleware/auth');

const router = express.Router();

router.use(auth);
router.get('/', validateListQuery, controller.list);
router.post('/', controller.create);
router.get('/:id', controller.get);
router.put('/:id', controller.update);
router.delete('/:id', controller.remove);
router.post('/:id/submit', controller.submit);

module.exports = router;