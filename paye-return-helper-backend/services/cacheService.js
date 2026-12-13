const DEFAULT_TTL_MS = 60_000;
const entries = new Map();

function get(key) {
  const entry = entries.get(key);
  if (!entry) return undefined;
  if (entry.expiresAt <= Date.now()) {
    entries.delete(key);
    return undefined;
  }
  return entry.value;
}

function set(key, value, ttlMs = DEFAULT_TTL_MS) {
  entries.set(key, { value, expiresAt: Date.now() + ttlMs });
  return value;
}

function invalidateUser(userId) {
  const prefix = `${userId}:`;
  for (const key of entries.keys()) {
    if (key.startsWith(prefix)) entries.delete(key);
  }
}

function clear() {
  entries.clear();
}

module.exports = { get, set, invalidateUser, clear, DEFAULT_TTL_MS };
