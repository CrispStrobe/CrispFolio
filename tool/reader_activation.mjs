// A waiting worker can already have a complete cache. Check the registration
// and cache cleanup together, outside the reader scope. Playwright's
// waitForFunction accepts the Promise itself as truthy for an async predicate.
import {setTimeout as delay} from 'node:timers/promises';

export async function waitForReaderActivation(monitor, {site, firstKey, secondKey},
    {timeout = 45000, interval = 100} = {}) {
  const end = Date.now() + timeout;
  let state;
  do {
    state = await monitor.evaluate(async site => {
      const registration = await navigator.serviceWorker.getRegistration(site);
      const prefix = 'crispfolio-' + site + '|';
      const keys = (await caches.keys()).filter(key => key.startsWith(prefix));
      return {
        active: registration?.active?.state,
        waiting: !!registration?.waiting,
        keys: keys.map(key => key.slice(prefix.length)),
      };
    }, site);
    if (state.active === 'activated' && !state.waiting &&
        state.keys.includes(secondKey) && !state.keys.includes(firstKey) &&
        !state.keys.includes('interrupted') && !state.keys.includes('mixed')) return;
    if (Date.now() >= end) break;
    await delay(interval);
  } while (true);
  throw Error('Reader activation did not finish: ' + JSON.stringify(state));
}
