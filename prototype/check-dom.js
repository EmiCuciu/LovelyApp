// Tiny static check: every getElementById('...') in app.js must exist in index.html,
// except ids that app.js creates at runtime.
const fs = require('fs');

const html = fs.readFileSync(__dirname + '/index.html', 'utf8');
const js = fs.readFileSync(__dirname + '/app.js', 'utf8');

const htmlIds = new Set([...html.matchAll(/\bid="([^"]+)"/g)].map(m => m[1]));
const referenced = [...js.matchAll(/getElementById\(['"]([^'"]+)['"]\)/g)].map(m => m[1]);
const dynamicIds = new Set(['milestone-banner']); // created by renderMilestoneBanner()
const missing = [...new Set(referenced)].filter(id => !htmlIds.has(id) && !dynamicIds.has(id));

if (missing.length) {
  console.error('Missing DOM ids:', missing.join(', '));
  process.exit(1);
}
console.log(`DOM check ok: ${referenced.length} getElementById references, ${htmlIds.size} html ids.`);
