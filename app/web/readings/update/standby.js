// The recovery window must leave the old reader's control so its update
// can activate normally. This worker controls only readings/update/ and
// handles no requests. Every visit to the recovery page stays online.
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));
