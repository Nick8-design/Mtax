const express = require('express');
const { calculate } = require('../controllers/payeController');
const { validateCalculateBody } = require('../middleware/validate');

const router = express.Router();

router.post('/calculate', validateCalculateBody, calculate);

module.exports = router;