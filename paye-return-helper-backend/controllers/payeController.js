const { calculatePaye } = require('../services/payeCalculator');

function calculate(req, res) {
  res.json({ success: true, data: calculatePaye(req.body.gross_salary) });
}

module.exports = { calculate };