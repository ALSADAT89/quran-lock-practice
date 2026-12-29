'use strict';

const express = require('express');
const { createPlayApiClient } = require('./play-api');
const { createVerifyPurchaseHandler } = require('./verify-purchase');
const { createRateLimiter } = require('./rate-limit');

const DEFAULT_PACKAGE_NAME = 'com.quranlock.app';
const DEFAULT_PRODUCT_ID = 'voice_practice_unlock';
const PACKAGE_NAME_PATTERN = /^[A-Za-z0-9._]{1,255}$/;
const PRODUCT_ID_PATTERN = /^[A-Za-z0-9._-]{1,150}$/;

function positiveInteger(value, fallback, name) {
  if (value === undefined || value === '') return fallback;
  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed) || parsed < 1) {
    throw new TypeError(`${name} must be a positive integer`);
  }
  return parsed;
}

function resolveConfiguration(options = {}, env = process.env) {
  const packageName = options.packageName ?? env.PLAY_PACKAGE_NAME ?? DEFAULT_PACKAGE_NAME;
  const configuredProductId =
    options.productId ??
    env.PLAY_PRODUCT_ID ??
    (env.NODE_ENV === 'production' ? undefined : DEFAULT_PRODUCT_ID);

  if (typeof packageName !== 'string' || !PACKAGE_NAME_PATTERN.test(packageName)) {
    throw new TypeError('A valid Play package name is required');
  }
  if (typeof configuredProductId !== 'string' ||
      !PRODUCT_ID_PATTERN.test(configuredProductId)) {
    throw new TypeError('Set a valid PLAY_PRODUCT_ID before starting the production verifier');
  }

  const trustProxyHops = positiveInteger(env.TRUST_PROXY_HOPS, 0, 'TRUST_PROXY_HOPS');
  const requestsPerMinute = positiveInteger(
    env.VERIFY_MAX_REQUESTS_PER_MINUTE,
    60,
    'VERIFY_MAX_REQUESTS_PER_MINUTE',
  );

  return { packageName, configuredProductId, trustProxyHops, requestsPerMinute };
}

async function createApp(options = {}) {
  const env = options.env ?? process.env;
  const config = resolveConfiguration(options, env);
  const playApi = options.playApi || (await createPlayApiClient());

  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', config.trustProxyHops);
  app.use(express.json({ limit: '8kb', type: 'application/json' }));

  app.get('/healthz', (_req, res) => {
    res.set('Cache-Control', 'no-store');
    return res.status(200).json({ ok: true });
  });

  app.use('/v1/verify-purchase', (_req, res, next) => {
    res.set('Cache-Control', 'no-store');
    next();
  });
  app.post(
    '/v1/verify-purchase',
    createRateLimiter({ maxRequests: config.requestsPerMinute }),
    createVerifyPurchaseHandler({
      playApi,
      packageName: config.packageName,
      configuredProductId: config.configuredProductId,
    }),
  );

  // Parser and unexpected errors use the same non-sensitive response. Never log
  // request bodies here: they contain bearer purchase tokens.
  app.use((error, _req, res, _next) => {
    if (res.headersSent) return;
    const status = error && error.type === 'entity.too.large' ? 413 : 400;
    return res.status(status).json({ verified: false });
  });
  return app;
}

if (require.main === module) {
  const port = positiveInteger(process.env.PORT, 8080, 'PORT');
  const host = process.env.HOST ||
    (process.env.NODE_ENV === 'production' ? '0.0.0.0' : '127.0.0.1');
  createApp()
    .then((app) => {
      // Public deployment must use an HTTPS-enforcing ingress. Local HTTP is
      // intentionally loopback-only by default.
      app.listen(port, host);
    })
    .catch(() => {
      process.stderr.write('Unable to start purchase verifier. Check server configuration.\n');
      process.exitCode = 1;
    });
}

module.exports = {
  createApp,
  resolveConfiguration,
  DEFAULT_PACKAGE_NAME,
  DEFAULT_PRODUCT_ID,
};
