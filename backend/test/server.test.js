'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createApp, resolveConfiguration, DEFAULT_PRODUCT_ID } = require('../src/server');
const { createRateLimiter } = require('../src/rate-limit');

const PRODUCT_ID = 'voice_practice_unlock';

function fakePlayApi() {
  return {
    purchases: {
      productsv2: {
        getproductpurchasev2: async () => ({
          data: {
            purchaseStateContext: { purchaseState: 'PURCHASED' },
            productLineItem: [{ productId: PRODUCT_ID }],
          },
        }),
      },
    },
  };
}

async function withServer(app, callback) {
  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    const address = server.address();
    await callback(`http://127.0.0.1:${address.port}`);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

test('development config uses the provisional product but production requires explicit ID', () => {
  assert.equal(
    resolveConfiguration({}, { NODE_ENV: 'development' }).configuredProductId,
    DEFAULT_PRODUCT_ID,
  );
  assert.throws(
    () => resolveConfiguration({}, { NODE_ENV: 'production' }),
    /PLAY_PRODUCT_ID/,
  );
  assert.equal(
    resolveConfiguration({}, {
      NODE_ENV: 'production',
      PLAY_PRODUCT_ID: PRODUCT_ID,
    }).configuredProductId,
    PRODUCT_ID,
  );
});

test('invalid proxy and request-limit settings fail during startup', () => {
  assert.throws(
    () => resolveConfiguration({}, { TRUST_PROXY_HOPS: 'any' }),
    /TRUST_PROXY_HOPS/,
  );
  assert.throws(
    () => resolveConfiguration({}, { VERIFY_MAX_REQUESTS_PER_MINUTE: '0' }),
    /VERIFY_MAX_REQUESTS_PER_MINUTE/,
  );
});

test('rate limiter bounds requests and resets expired windows', () => {
  let currentTime = 1_000;
  let nextCalls = 0;
  const middleware = createRateLimiter({
    windowMs: 1_000,
    maxRequests: 1,
    now: () => currentTime,
  });
  const request = { ip: '192.0.2.1' };
  const response = {
    headers: {},
    set(name, value) { this.headers[name] = value; return this; },
    status(code) { this.statusCode = code; return this; },
    json(value) { this.body = value; return this; },
  };
  const next = () => { nextCalls += 1; };

  middleware(request, response, next);
  assert.equal(nextCalls, 1);
  assert.equal(response.headers['RateLimit-Remaining'], '0');

  middleware(request, response, next);
  assert.equal(response.statusCode, 429);
  assert.deepEqual(response.body, { verified: false });
  assert.equal(nextCalls, 1);

  currentTime += 1_001;
  middleware(request, response, next);
  assert.equal(nextCalls, 2);
});

test('health route is cache-safe and purchase route is rate-limited with no-store headers', async () => {
  const app = await createApp({
    productId: PRODUCT_ID,
    playApi: fakePlayApi(),
    env: { NODE_ENV: 'test', VERIFY_MAX_REQUESTS_PER_MINUTE: '1' },
  });

  await withServer(app, async (baseUrl) => {
    const health = await fetch(`${baseUrl}/healthz`);
    assert.equal(health.status, 200);
    assert.deepEqual(await health.json(), { ok: true });
    assert.equal(health.headers.get('cache-control'), 'no-store');

    const payload = JSON.stringify({ productId: PRODUCT_ID, purchaseToken: 'test-token' });
    const first = await fetch(`${baseUrl}/v1/verify-purchase`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: payload,
    });
    assert.equal(first.status, 200);
    assert.deepEqual(await first.json(), { verified: true, productId: PRODUCT_ID });
    assert.equal(first.headers.get('cache-control'), 'no-store');
    assert.equal(first.headers.get('ratelimit-limit'), '1');

    const second = await fetch(`${baseUrl}/v1/verify-purchase`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: payload,
    });
    assert.equal(second.status, 429);
    assert.deepEqual(await second.json(), { verified: false });
  });
});
