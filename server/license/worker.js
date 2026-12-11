// HoldMenu licence service: a Cloudflare Worker between Paddle and the app.
//
//   POST /paddle      Paddle webhook. A completed transaction creates a licence key (and emails it if
//                     RESEND_API_KEY is set); an approved refund revokes it.
//   GET  /claim?txn=  The buy page calls this after checkout. Checks with Paddle that the transaction is
//                     paid and returns its licence key.
//   POST /activate    {key, machine, name}  Adds this Mac (up to MAX_MACS) and returns a signed token the app
//                     verifies offline with its built-in public key.
//   POST /deactivate  {key, machine}        Frees this Mac's place.
//   POST /validate    {key, machine}        The app checks in now and then; refunded keys come back revoked.
//
// Bindings (wrangler.toml): LICENSES (KV). Secrets (wrangler secret put): PADDLE_WEBHOOK_SECRET,
// PADDLE_API_KEY, SIGNING_KEY (Ed25519 PKCS8, base64), KEY_SECRET; optional RESEND_API_KEY.
// Vars: PADDLE_ENV ("sandbox" or "live"), MAX_MACS, FROM_EMAIL, PRICE_IDS (comma list; empty = any).
//
// A key is derived from the Paddle transaction id with HMAC, so the webhook and /claim always agree, and
// nothing secret ever reaches the app: the app holds only the public half of the signing key.

const JSON_HEADERS = { 'content-type': 'application/json', 'access-control-allow-origin': '*' };
const reply = (status, body) => new Response(JSON.stringify(body), { status, headers: JSON_HEADERS });
const enc = new TextEncoder();
const b64 = buf => btoa(String.fromCharCode(...new Uint8Array(buf)));
const b64url = s => b64(enc.encode(s)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const unb64 = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
const hex = buf => [...new Uint8Array(buf)].map(b => b.toString(16).padStart(2, '0')).join('');

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === 'OPTIONS') return new Response(null, { headers: { ...JSON_HEADERS, 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'GET,POST' } });
    try {
      if (req.method === 'POST' && url.pathname === '/paddle') return await webhook(req, env);
      if (req.method === 'GET' && url.pathname === '/claim') return await claim(url.searchParams.get('txn') || '', env);
      if (req.method === 'POST' && url.pathname === '/activate') return await activate(await req.json(), env);
      if (req.method === 'POST' && url.pathname === '/deactivate') return await deactivate(await req.json(), env);
      if (req.method === 'POST' && url.pathname === '/validate') return await validate(await req.json(), env);
      if (url.pathname === '/') return reply(200, { service: 'holdmenu-license', ok: true });
      return reply(404, { error: 'not_found' });
    } catch (e) {
      return reply(500, { error: 'server', detail: String(e && e.message || e) });
    }
  },
};

// ---- keys and records ----

const ALPHABET = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';   // Crockford base32: no I, L, O, U
async function keyFor(txn, env) {
  const k = await crypto.subtle.importKey('raw', enc.encode(env.KEY_SECRET), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const mac = new Uint8Array(await crypto.subtle.sign('HMAC', k, enc.encode('holdmenu:' + txn)));
  let s = '';
  for (let i = 0; i < 20; i++) s += ALPHABET[mac[i] & 31];
  return 'HM-' + s.match(/.{5}/g).join('-');
}
export const normalizeKey = k => {
  const s = String(k || '').toUpperCase().replace(/[^0-9A-Z]/g, '').replace(/^HM/, '')
    .replace(/[IL]/g, '1').replace(/O/g, '0');
  return s.length === 20 ? 'HM-' + s.match(/.{5}/g).join('-') : null;
};
const getRec = async (env, key) => key ? JSON.parse(await env.LICENSES.get('lic:' + key) || 'null') : null;
const putRec = (env, key, rec) => env.LICENSES.put('lic:' + key, JSON.stringify(rec));

async function ensureLicence(env, txn, email) {
  const key = await keyFor(txn, env);
  let rec = await getRec(env, key), created = false;
  if (!rec) { rec = { txn, email: email || null, created: new Date().toISOString(), revoked: false, macs: [] }; created = true; }
  else if (email && !rec.email) rec.email = email;
  await putRec(env, key, rec);
  await env.LICENSES.put('txn:' + txn, key);
  return { key, rec, created };
}

// ---- Paddle ----

const paddleAPI = env => env.PADDLE_ENV === 'live' ? 'https://api.paddle.com' : 'https://sandbox-api.paddle.com';
async function paddleGet(env, path) {
  const r = await fetch(paddleAPI(env) + path, { headers: { authorization: 'Bearer ' + env.PADDLE_API_KEY } });
  if (!r.ok) throw new Error('paddle ' + path + ' ' + r.status);
  return (await r.json()).data;
}
const wantedPrice = (env, items) => {
  const ids = String(env.PRICE_IDS || '').split(',').map(s => s.trim()).filter(Boolean);
  return !ids.length || (items || []).some(it => ids.includes(it.price?.id || it.price_id));
};

export async function verifyPaddleSignature(header, body, secret, now = Date.now()) {
  const parts = Object.fromEntries(String(header || '').split(';').map(p => p.split('=')));
  if (!parts.ts || !parts.h1) return false;
  if (Math.abs(now / 1000 - Number(parts.ts)) > 300) return false;   // replay window: 5 minutes
  const k = await crypto.subtle.importKey('raw', enc.encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const want = hex(await crypto.subtle.sign('HMAC', k, enc.encode(parts.ts + ':' + body)));
  if (want.length !== parts.h1.length) return false;
  let diff = 0;
  for (let i = 0; i < want.length; i++) diff |= want.charCodeAt(i) ^ parts.h1.charCodeAt(i);
  return diff === 0;
}

async function webhook(req, env) {
  const body = await req.text();
  if (!await verifyPaddleSignature(req.headers.get('paddle-signature'), body, env.PADDLE_WEBHOOK_SECRET)) return reply(401, { error: 'signature' });
  const ev = JSON.parse(body), d = ev.data || {};
  if (ev.event_type === 'transaction.completed' && wantedPrice(env, d.items)) {
    let email = null;
    if (d.customer_id) { try { email = (await paddleGet(env, '/customers/' + d.customer_id)).email; } catch (_) {} }
    const { key, created } = await ensureLicence(env, d.id, email);
    if (created && email) await sendKey(env, email, key);
  }
  if ((ev.event_type === 'adjustment.created' || ev.event_type === 'adjustment.updated')
      && d.action === 'refund' && d.status === 'approved' && d.transaction_id) {
    const key = await env.LICENSES.get('txn:' + d.transaction_id);
    const rec = await getRec(env, key);
    if (rec) { rec.revoked = true; rec.revokedAt = new Date().toISOString(); await putRec(env, key, rec); }
  }
  return reply(200, { ok: true });
}

async function claim(txn, env) {
  if (!/^txn_[a-z0-9]{10,}$/.test(txn)) return reply(400, { error: 'bad_txn' });
  const known = await env.LICENSES.get('txn:' + txn);
  if (known) { const rec = await getRec(env, known); return rec?.revoked ? reply(403, { error: 'revoked' }) : reply(200, { key: known, email: rec?.email || null }); }
  // The webhook may not have arrived yet: ask Paddle directly.
  const t = await paddleGet(env, '/transactions/' + txn);
  if (!['completed', 'paid'].includes(t.status)) return reply(409, { error: 'not_paid', status: t.status });
  if (!wantedPrice(env, t.items)) return reply(400, { error: 'wrong_product' });
  let email = null;
  if (t.customer_id) { try { email = (await paddleGet(env, '/customers/' + t.customer_id)).email; } catch (_) {} }
  const { key, created } = await ensureLicence(env, txn, email);
  if (created && email) await sendKey(env, email, key);
  return reply(200, { key, email });
}

async function sendKey(env, to, key) {
  if (!env.RESEND_API_KEY || !env.FROM_EMAIL) return;
  const text = `Thanks for buying HoldMenu!\n\nYour licence key:\n\n    ${key}\n\nTo activate: click the HoldMenu icon in the menu bar, choose "Enter licence key…", and paste it.\nIt works on up to ${env.MAX_MACS || 2} Macs. To move it to a new Mac, use "Deactivate this Mac" in Settings → General on the old one.\n\nKeep this email: it's your proof of purchase.`;
  try {
    await fetch('https://api.resend.com/emails', {
      method: 'POST', headers: { authorization: 'Bearer ' + env.RESEND_API_KEY, 'content-type': 'application/json' },
      body: JSON.stringify({ from: env.FROM_EMAIL, to, subject: 'Your HoldMenu licence key', text }),
    });
  } catch (_) { /* the buy page still shows the key */ }
}

// ---- the app ----

const validMachine = m => typeof m === 'string' && /^[0-9a-f]{32}$/.test(m);

async function signToken(env, payload) {
  const k = await crypto.subtle.importKey('pkcs8', unb64(env.SIGNING_KEY), { name: 'Ed25519' }, false, ['sign']);
  const p = b64url(JSON.stringify(payload));
  const sig = await crypto.subtle.sign({ name: 'Ed25519' }, k, enc.encode(p));
  return p + '.' + b64(sig).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function activate(body, env) {
  const key = normalizeKey(body.key), machine = body.machine;
  if (!key || !validMachine(machine)) return reply(400, { error: 'bad_request' });
  const rec = await getRec(env, key);
  if (!rec) return reply(404, { error: 'unknown_key' });
  if (rec.revoked) return reply(403, { error: 'revoked' });
  const max = Number(env.MAX_MACS || 2);
  const name = String(body.name || 'Mac').slice(0, 60);
  const mine = rec.macs.find(m => m.id === machine);
  if (mine) { if (body.name) mine.name = name; mine.seen = new Date().toISOString(); }
  else {
    if (rec.macs.length >= max) return reply(409, { error: 'limit', max, macs: rec.macs.map(m => m.name) });
    rec.macs.push({ id: machine, name, at: new Date().toISOString() });
  }
  await putRec(env, key, rec);
  const token = await signToken(env, { k: key, m: machine, e: rec.email || '', t: Math.floor(Date.now() / 1000) });
  return reply(200, { token, key, email: rec.email || null, max, used: rec.macs.length });
}

async function deactivate(body, env) {
  const key = normalizeKey(body.key), machine = body.machine;
  if (!key || !validMachine(machine)) return reply(400, { error: 'bad_request' });
  const rec = await getRec(env, key);
  if (!rec) return reply(404, { error: 'unknown_key' });
  rec.macs = rec.macs.filter(m => m.id !== machine);
  await putRec(env, key, rec);
  return reply(200, { ok: true });
}

async function validate(body, env) {
  const key = normalizeKey(body.key), machine = body.machine;
  if (!key || !validMachine(machine)) return reply(400, { error: 'bad_request' });
  const rec = await getRec(env, key);
  if (!rec) return reply(404, { error: 'unknown_key' });
  if (rec.revoked) return reply(403, { error: 'revoked' });
  if (!rec.macs.some(m => m.id === machine)) return reply(409, { error: 'not_activated' });
  return reply(200, { ok: true });
}
