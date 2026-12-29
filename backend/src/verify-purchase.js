'use strict';

const PRODUCT_ID_PATTERN = /^[A-Za-z0-9._-]{1,150}$/;
const MAX_PURCHASE_TOKEN_LENGTH = 4096;

function validateRequestBody(body, configuredProductId) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) return false;
  const { productId, purchaseToken } = body;
  if (typeof productId !== 'string' || !PRODUCT_ID_PATTERN.test(productId)) return false;
  if (productId !== configuredProductId) return false;
  if (typeof purchaseToken !== 'string' || purchaseToken.length === 0) return false;
  if (purchaseToken.length > MAX_PURCHASE_TOKEN_LENGTH) return false;
  // Reject control characters without attempting to normalize or otherwise alter
  // the opaque token before sending it to Google.
  if (/[\u0000-\u001f\u007f]/.test(purchaseToken)) return false;
  return true;
}

/**
 * Returns an Express-compatible handler. playApi is injectable so tests can
 * exercise decisions without credentials or calls to Google.
 */
function createVerifyPurchaseHandler({ playApi, packageName, configuredProductId }) {
  if (!playApi || !playApi.purchases || !playApi.purchases.productsv2) {
    throw new TypeError('A Play API client is required');
  }
  if (typeof packageName !== 'string' || typeof configuredProductId !== 'string') {
    throw new TypeError('Package name and configured product ID are required');
  }

  return async function verifyPurchaseHandler(req, res) {
    if (!validateRequestBody(req.body, configuredProductId)) {
      return res.status(400).json({ verified: false });
    }

    const { purchaseToken } = req.body;
    try {
      const result = await playApi.purchases.productsv2.getproductpurchasev2({
        packageName,
        token: purchaseToken,
      });
      const purchase = result && result.data;
      const items = purchase && purchase.productLineItem;
      const verified =
        purchase &&
        purchase.purchaseStateContext &&
        purchase.purchaseStateContext.purchaseState === 'PURCHASED' &&
        Array.isArray(items) &&
        items.length === 1 &&
        items[0] &&
        items[0].productId === configuredProductId;

      if (!verified) return res.status(200).json({ verified: false });
      return res.status(200).json({ verified: true, productId: configuredProductId });
    } catch (_error) {
      // Keep upstream details and the bearer purchase token out of responses/logs.
      return res.status(502).json({ verified: false });
    }
  };
}

module.exports = { createVerifyPurchaseHandler, validateRequestBody };
