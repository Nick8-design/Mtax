const jwt = require('jsonwebtoken');

function getJwtSecret() {
  const secret = process.env.JWT_SECRET || (process.env.NODE_ENV === 'test' ? 'test-only-jwt-secret' : null);
  if (!secret || secret.length < 32) {
    throw new Error('JWT_SECRET must be configured with at least 32 characters');
  }
  return secret;
}

function auth(req, res, next) {
  const authorization = req.get('authorization') || '';
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!match) {
    return res.status(401).json({
      success: false,
      error: { code: 'UNAUTHORIZED', message: 'A valid Bearer token is required' },
    });
  }

  try {
    const payload = jwt.verify(match[1], getJwtSecret());
    if (!payload.sub || !payload.email || !payload.full_name) throw new Error('Invalid token claims');
    req.user = { id: payload.sub, email: payload.email, full_name: payload.full_name };
    return next();
  } catch {
    return res.status(401).json({
      success: false,
      error: { code: 'UNAUTHORIZED', message: 'Invalid or expired token' },
    });
  }
}

module.exports = { auth, getJwtSecret };
