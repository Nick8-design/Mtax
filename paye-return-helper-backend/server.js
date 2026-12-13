require('dotenv').config();

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const logger = require('./middleware/logger');
const payeRoutes = require('./routes/payeRoutes');
const returnRoutes = require('./routes/returnRoutes');
const authRoutes = require('./routes/authRoutes');
const { notFound, errorHandler } = require('./middleware/errorHandler');
const { initializeSchema } = require('./database/db');
const { assertEncryptionKey } = require('./services/encryptionService');
const { getJwtSecret } = require('./middleware/auth');

function describeDatabaseError(error) {
	const nestedErrors = error.errors?.map((nestedError) => {
		const code = nestedError.code ? `${nestedError.code}: ` : '';
		return `${code}${nestedError.message || nestedError.name}`;
	}).join('; ');
	const code = error.code ? ` (${error.code})` : '';
	return `${error.message || error.name}${code}${nestedErrors ? `; connection attempts: ${nestedErrors}` : ''}`;
}

const app = express();

app.use(helmet());
app.use(cors());
app.use(express.json({ limit: '1mb' }));
app.use(logger);

app.get('/api/health', (req, res) => {
	res.json({ status: 'ok' });
});
app.use('/api/auth', authRoutes);
app.use('/api/paye', payeRoutes);
app.use('/api/returns', returnRoutes);
app.use(notFound);
app.use(errorHandler);

if (require.main === module) {
	const port = Number(process.env.PORT) || 3000;
	Promise.resolve()
		.then(() => {
			assertEncryptionKey();
			getJwtSecret();
			return initializeSchema();
		})
		.then(() => {
			app.listen(port, () => console.log(`PAYE Return Helper API listening on port ${port}`));
		})
		.catch((error) => {
			console.error('Unable to initialize the database schema:', describeDatabaseError(error));
			if (error.code === 'ETIMEDOUT' || error.errors?.some((item) => item.code === 'ETIMEDOUT')) {
				console.error('Check that DATABASE_URL points to an active Neon endpoint and that outbound TCP port 5432 is allowed.');
			}
			process.exitCode = 1;
		});
}

module.exports = { app };
