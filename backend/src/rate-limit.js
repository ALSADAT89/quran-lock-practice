'use strict';

/**
 * Small in-memory guardrail for a single verifier instance. Production must also
 * apply a distributed rate limit at the HTTPS ingress/API gateway; this store is
 * intentionally not represented as a cross-instance abuse control.
 */
function createRateLimiter({
  windowMs = 60_000,
  maxRequests = 60,
  maxTrackedKeys = 10_000,
  now = Date.now,
} = {}) {
  if (!Number.isSafeInteger(windowMs) || windowMs < 1 ||
      !Number.isSafeInteger(maxRequests) || maxRequests < 1 ||
      !Number.isSafeInteger(maxTrackedKeys) || maxTrackedKeys < 1) {
    throw new TypeError('Rate-limit settings must be positive safe integers');
  }

  const buckets = new Map();
  let callsSinceCleanup = 0;

  return function rateLimitMiddleware(req, res, next) {
    const current = now();
    const key = req.ip || req.socket?.remoteAddress || 'unknown';
    let bucket = buckets.get(key);

    if (!bucket || bucket.resetAt <= current) {
      if (!bucket && buckets.size >= maxTrackedKeys) {
        for (const [storedKey, storedBucket] of buckets) {
          if (storedBucket.resetAt <= current) buckets.delete(storedKey);
        }
      }
      if (!bucket && buckets.size >= maxTrackedKeys) {
        res.set('Retry-After', String(Math.ceil(windowMs / 1000)));
        return res.status(429).json({ verified: false });
      }
      bucket = { count: 0, resetAt: current + windowMs };
      buckets.set(key, bucket);
    }

    bucket.count += 1;
    const remaining = Math.max(0, maxRequests - bucket.count);
    res.set('RateLimit-Limit', String(maxRequests));
    res.set('RateLimit-Remaining', String(remaining));
    res.set('RateLimit-Reset', String(Math.ceil(bucket.resetAt / 1000)));

    if (bucket.count > maxRequests) {
      res.set('Retry-After', String(Math.max(1, Math.ceil((bucket.resetAt - current) / 1000))));
      return res.status(429).json({ verified: false });
    }

    callsSinceCleanup += 1;
    if (callsSinceCleanup >= 256) {
      callsSinceCleanup = 0;
      for (const [storedKey, storedBucket] of buckets) {
        if (storedBucket.resetAt <= current) buckets.delete(storedKey);
      }
    }

    return next();
  };
}

module.exports = { createRateLimiter };
