'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createVerifyPurchaseHandler } = require('../src/verify-purchase');

const PACKAGE_NAME = 'com.quranlock.app';
const PRODUCT_ID = 'voice_practice_unlock';
const TOKEN = 'opaque-test-purchase-token';

function setup(apiResult) {
  const calls = [];
  const playApi = {
    purchases: {
      productsv2: {
        getproductpurchasev2: async (params) => {
          calls.push(params);
          if (apiResult instanceof Error) throw apiResult;
          return { data: apiResult };
        },
      },
    },
  };
  const handler = createVerifyPurchaseHandler({
    playApi,
    packageName: PACKAGE_NAME,
    configuredProductId: PRODUCT_ID,
  });
  return { handler, calls };
}

async function invoke(handler, body) {
  const result = { statusCode: null, body: null };
  const res = {
    status(code) {
      result.statusCode = code;
      return this;
    },
    json(value) {
      result.body = value;
      return this;
    },
  };
  await handler({ body }, res);
  return result;
}

function purchase(purchaseState, productId = PRODUCT_ID) {
  return {
    purchaseStateContext: { purchaseState },
    productLineItem: [{ productId }],
  };
}

test('verified PURCHASED purchase with exactly the configured product', async () => {
  const { handler, calls } = setup(purchase('PURCHASED'));
  const response = await invoke(handler, { productId: PRODUCT_ID, purchaseToken: TOKEN });

  assert.equal(response.statusCode, 200);
  assert.deepEqual(response.body, { verified: true, productId: PRODUCT_ID });
  assert.deepEqual(calls, [{ packageName: PACKAGE_NAME, token: TOKEN }]);
});

test('PENDING purchase fails closed', async () => {
  const { handler } = setup(purchase('PENDING'));
  const response = await invoke(handler, { productId: PRODUCT_ID, purchaseToken: TOKEN });

  assert.equal(response.statusCode, 200);
  assert.deepEqual(response.body, { verified: false });
});

test('CANCELLED purchase fails closed', async () => {
  const { handler } = setup(purchase('CANCELLED'));
  const response = await invoke(handler, { productId: PRODUCT_ID, purchaseToken: TOKEN });

  assert.equal(response.statusCode, 200);
  assert.deepEqual(response.body, { verified: false });
});

test('a Play response for a different product fails closed', async () => {
  const { handler } = setup(purchase('PURCHASED', 'some.other.product'));
  const response = await invoke(handler, { productId: PRODUCT_ID, purchaseToken: TOKEN });

  assert.equal(response.statusCode, 200);
  assert.deepEqual(response.body, { verified: false });
});

test('missing purchase token is rejected without calling Google', async () => {
  const { handler, calls } = setup(purchase('PURCHASED'));
  const response = await invoke(handler, { productId: PRODUCT_ID });

  assert.equal(response.statusCode, 400);
  assert.deepEqual(response.body, { verified: false });
  assert.deepEqual(calls, []);
});

test('Google API failure returns a generic fail-closed response', async () => {
  const { handler } = setup(new Error(`upstream failure for ${TOKEN}`));
  const response = await invoke(handler, { productId: PRODUCT_ID, purchaseToken: TOKEN });

  assert.equal(response.statusCode, 502);
  assert.deepEqual(response.body, { verified: false });
  assert.equal(JSON.stringify(response.body).includes(TOKEN), false);
});
