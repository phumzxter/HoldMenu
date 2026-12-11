# HoldMenu licence service

A small Cloudflare Worker between Paddle and the app. Paddle tells it about each sale, it makes a
licence key, and the app activates with that key on up to 2 Macs. Cloudflare's free plan is enough.

```
buyer ──► buy page (Paddle checkout) ──► Paddle ──webhook──► this Worker ──► key (shown + emailed)
app ──"activate HM-…"──► this Worker ──► signed token ──► app checks it offline with its public key
```

## One-time setup

### 1. Paddle (start in the sandbox: sandbox-vendors.paddle.com)
1. **Catalog → Products → New product.** Name it "HoldMenu", with a one-time price of **$9.99**. Copy the
   price id (`pri_…`).
2. **Developer tools → Authentication.**
   - Make an **API key** with read access to transactions and customers. This becomes `PADDLE_API_KEY`.
   - Make a **client-side token** for the buy page.
3. **Developer tools → Notifications → New destination.**
   - URL: `https://holdmenu-license.<you>.workers.dev/paddle`
   - Events: `transaction.completed`, `adjustment.created`, `adjustment.updated`
   - Copy its secret key. This becomes `PADDLE_WEBHOOK_SECRET`.
4. **Checkout → Website approval:** add the domain the buy page lives on.

### 2. Cloudflare Worker
From this folder (`server/license`):
```bash
npx wrangler login
npx wrangler kv namespace create LICENSES      # paste the id into wrangler.toml
npx wrangler secret put PADDLE_WEBHOOK_SECRET
npx wrangler secret put PADDLE_API_KEY
npx wrangler secret put SIGNING_KEY             # from private/licensing/secrets.txt
npx wrangler secret put KEY_SECRET              # from private/licensing/secrets.txt
npx wrangler deploy
```
Put your price id in `PRICE_IDS` in `wrangler.toml`.

To email keys, make a free Resend account, then run `npx wrangler secret put RESEND_API_KEY` and set
`FROM_EMAIL`. Without email, buyers still see their key on the buy page, and you can look up any key in the
KV store by `txn:<transaction id>`.

### 3. Point the app and the buy page at it
- `Sources/HoldMenu/License.swift`: set `apiBase` to the Worker URL and `buyURL` to the buy page.
- `buy.html`: fill in `CONFIG` (client token, price id, Worker URL).

### 4. Going live
1. In `wrangler.toml`, set `PADDLE_ENV = "live"` and update the secrets with your live Paddle keys.
2. In `buy.html`, set `environment: 'production'` and use the live token and price id.
3. Make a fresh notification destination in the live dashboard.

## Keys and secrets
- `SIGNING_KEY` (private) signs activations. Only the Worker has it. The app holds just the public half,
  in `License.swift`.
- `KEY_SECRET` turns a Paddle transaction id into its licence key.
- Both live in `private/licensing/secrets.txt`, which is not committed. **Back that file up**: if it's
  lost, already-issued keys can't be re-derived, and a new signing key needs an app update.

## Your own copy
To get a key for yourself, make a 100%-off discount in Paddle and buy through the sandbox or live checkout.

## Tests
The service was tested against a fake KV store and a fake Paddle (25 checks):
- signatures and old signatures,
- keys from the webhook and from the buy page agreeing,
- unpaid transactions refused,
- the 2-Mac limit, deactivating to make room,
- refunds revoking the key.
