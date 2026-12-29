'use strict';

const ANDROID_PUBLISHER_SCOPE = 'https://www.googleapis.com/auth/androidpublisher';

/**
 * Create the official Google Play Developer API client using Application Default
 * Credentials. Do not log requests or tokens: purchase tokens are bearer secrets.
 */
async function createPlayApiClient() {
  const { google } = require('googleapis');
  const auth = new google.auth.GoogleAuth({
    scopes: [ANDROID_PUBLISHER_SCOPE],
  });
  return google.androidpublisher({ version: 'v3', auth });
}

module.exports = { ANDROID_PUBLISHER_SCOPE, createPlayApiClient };
