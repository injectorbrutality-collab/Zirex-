# ZIREX — Full Stack Rekber

ZIREX is a Cloudflare Workers + Hono application with Cloudflare D1. It provides user authentication, transaction creation/joining, manual payment proof submission, admin payment review, manual payout recording, disputes, notifications, settings, and audit trails.

> **Important money-flow limitation:** This implementation records QRIS/manual bank transfer evidence and admin decisions. A `funds_held` state is an application workflow status, not proof that customer funds are held in a regulated escrow/trust account. Do not advertise or operate real-money custody without an appropriately licensed payment/escrow partner and legal review.

## Stack
- Cloudflare Workers
- Hono REST API
- Cloudflare D1 (SQLite)
- Static frontend in `public/`
- Session cookie + server-side session records

## Database
Three ordered migrations are provided:
- `migrations/0001_init.sql` — core user, settings, transaction, event, notification tables.
- `migrations/0002_security_and_ledger.sql` — sessions, rate limits, payment ledger, payout ledger, disputes, audit logs, help articles and transaction messages.
- `migrations/0003_search_indexes.sql` — supporting search and lookup indexes.

Apply migrations:

```bash
npm install
npx wrangler d1 create zirex-db
```

Copy the returned database ID into `wrangler.toml`, then:

```bash
npm run db:local
npm run db:remote
```

For local development, `wrangler dev` uses the local D1 database. Apply local migrations before starting it.

## Secrets and deployment

A strong session secret and one-time setup token are mandatory (each at least 32 characters):

```bash
openssl rand -base64 48
npx wrangler secret put SESSION_SECRET
npx wrangler secret put SETUP_TOKEN
```

Set the exact production origin in `wrangler.toml` as `ALLOWED_ORIGIN`, e.g. `https://zirex.example.com`. Never use a wildcard origin with credentialed cookies. Then:

```bash
npm run typecheck
npm run deploy
```

## First admin

After applying migrations and setting both `SESSION_SECRET` and `SETUP_TOKEN`, call `POST /api/setup` once:

```json
{
  "name": "ZIREX Administrator",
  "email": "admin@example.com",
  "password": "Use-A-Unique-Password-12+",
  "setup_token": "the-value-you-set-as-SETUP_TOKEN"
}
```

Setup is disabled once any user exists. The endpoint requires the secret SETUP_TOKEN and is disabled once any user exists. Keep the token private.

## API overview

### Public/auth
- `GET /api/health`
- `GET /api/auth/csrf`
- `POST /api/setup` (one-time)
- `POST /api/auth/register`
- `POST /api/auth/login`

### Authenticated
- `POST /api/auth/logout`
- `GET /api/auth/sessions`
- `DELETE /api/auth/sessions/:id`
- `GET /api/me`
- `GET /api/public-settings`
- `GET /api/summary`
- `GET /api/transactions`
- `POST /api/transactions`
- `GET /api/transactions/:id`
- `POST /api/transactions/join`
- `POST /api/transactions/:id/payment`
- `POST /api/transactions/:id/confirm-received`
- `POST /api/transactions/:id/dispute`
- `GET /api/notifications`
- `POST /api/notifications/read`
- `GET /api/help`

### Admin-only
- `GET /api/admin/overview`
- `GET /api/admin/transactions`
- `POST /api/admin/transactions/:id/review-payment`
- `POST /api/admin/transactions/:id/payout`
- `POST /api/admin/transactions/:id/resolve`
- `GET/PATCH /api/admin/settings`
- `GET /api/admin/users`
- `PATCH /api/admin/users/:id`
- `GET /api/admin/audit-logs`
- `GET /api/admin/payments`
- `GET /api/admin/payouts`

## Security included
- PBKDF2-SHA-256 password hashing (310,000 iterations)
- Signed, HttpOnly, SameSite session cookie plus server-side revocable session record
- Secure cookie flag on HTTPS
- CSRF double-submit cookie/header for authenticated state-changing requests
- Same-origin / cross-site request checks and restrictive credentialed CORS
- Per-IP rate limits for registration, login and one-time setup (D1-backed)
- Role checks for administrator endpoints
- Transaction participant checks for private transaction details
- Prepared SQL statements for user input
- Security response headers and Content Security Policy
- Audit log table and payment/payout/dispute ledgers
- Input length/range checks on key user-provided fields

## Current limitations / production hardening still required
- Payment proof currently remains in the legacy D1 `payment_proof` field as a base64 image for compatibility. For production, move uploads to a private R2 bucket, validate file signatures server-side, and serve them through an authenticated download endpoint. Do not make a proof bucket public.
- D1 rate limiting is a baseline; use Cloudflare WAF/Rate Limiting or Durable Objects for stronger distributed abuse controls.
- Add email verification, password reset, MFA for admins, formal data-retention controls, monitoring/alerts, backups, and an independent security review before production.
- Review transaction state transitions and money handling with a licensed payment provider/legal counsel. Manual payment proof verification does not itself constitute custody or escrow.

## Local checks
```bash
npm install
npm run typecheck
npm run db:local
npm run dev
```

## Added ledger/admin endpoints
- `POST /api/admin/transactions/:id/refund` — records a completed manual refund with transfer reference after a dispute is resolved as refund.
- `GET /api/admin/refunds` — refund ledger.

The D1 schema also includes `payments`, `payouts`, `refunds`, `disputes`, `sessions`, `rate_limits`, `audit_logs`, `help_articles`, and `transaction_messages` in addition to the core tables.

## Frontend ↔ API integration (v1.2)

The browser application now reads application records from the Hono API backed by D1. Static demo transaction/help/user rows have been removed from the UI.

### Connected workflows
- Login/register/logout and CSRF cookie bootstrap.
- User dashboard counts and transaction list from D1.
- Transaction creation, join by invitation code, detail/event history, edit (buyer-owned and only before seller/payment progression), delete (buyer-owned and only before seller/payment history), status filtering and keyword search.
- Manual proof submission, payment review, buyer receipt confirmation, dispute opening/resolution, manual payout/refund recording.
- Notifications read/list, published help article search.
- Admin overview, searchable transaction/user lists, user suspension/activation and soft deletion, payment/payout/refund ledgers, fee/QRIS/support settings, audit logs API, and help article create/read/update/delete/publish.

### New endpoints
- `PATCH /api/transactions/:id` — update eligible buyer-owned transaction.
- `DELETE /api/transactions/:id` — remove eligible transaction only before seller joins and before payment records exist.
- `GET /api/transactions?q=&status=` — user transaction search/filter.
- `GET /api/admin/transactions?q=&status=` — admin transaction search/filter.
- `GET /api/admin/users?q=&status=` — admin user search/filter.
- `DELETE /api/admin/users/:id` — soft-delete a non-admin account (sets status to `deleted`, revokes sessions, preserves linked records and audit history).
- `GET/POST /api/admin/help`, `PATCH/DELETE /api/admin/help/:id` — help article CRUD and publication control.
- `GET /api/help?q=` — search published help articles.

`migrations/0003_search_indexes.sql` adds supporting indexes. Apply all migrations in order for existing installations:

```bash
npm run db:local
npm run db:remote
```

### Verification performed for this update
- `node --check public/app.js` — passed.
- All three SQL migrations executed against an in-memory SQLite database — passed.
- SQL smoke test for transaction search, update, and eligible delete — passed.
- Cloudflare Workers TypeScript compilation, D1 remote integration, browser end-to-end tests, and production deployment have **not** been run in this environment. Install dependencies and run `npm run typecheck`, `npm run dev`, then test with a provisioned D1 database before deployment.

### Data and deletion behavior
- User-facing dashboard, transaction list, details, notifications, settings and help content are fetched from the API/database; empty database states are displayed as empty states rather than demo content.
- Payment, payout and refund rows are financial/audit ledgers and are intentionally not directly editable/deletable through ordinary CRUD UI. Corrections should be represented by a new reversal/refund/administrative event, not destructive edits.
- User deletion is a soft delete to preserve referential integrity and transaction/audit history. Accounts marked `deleted` cannot authenticate.
- Transaction deletion is restricted to pre-transaction cases; transactions with a joined seller or payment history cannot be deleted.
