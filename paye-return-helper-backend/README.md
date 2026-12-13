# Etaxfiler PAYE Return Helper API

Node.js and Express backend for calculating PAYE and managing monthly PAYE return drafts in PostgreSQL. All payroll calculations use `decimal.js`; monetary results are serialized as two-decimal strings.

## Requirements

- Node.js 18 or newer
- A PostgreSQL database, such as a Neon project
- Optional Resend account and verified sender address for submission receipts

## Install and run

```sh
npm install
cp .env.example .env
```

Set `DATABASE_URL` in `.env` to the Neon connection string. Then start the API:

Generate the two required secrets locally and place them in `.env`:

```sh
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

Use the first output for `ENCRYPTION_KEY` and the second for `JWT_SECRET`. Do not reuse the sample placeholders.

```sh
npm start
```

The API listens on port `3000` unless `PORT` is set. On startup it creates `paye_returns` if it does not exist. Neon connection TLS is configured with `rejectUnauthorized: false`; keep the connection string private and do not commit `.env`.

For automatic restarts during development, use `npm run dev`. Run the full test suite with:

```sh
npm test
```

The API tests mock the data model, so they do not need a running PostgreSQL instance. The schema initialization and queries require a valid Neon/PostgreSQL `DATABASE_URL` when starting the real server.

## Environment

| Variable | Required | Purpose |
| --- | --- | --- |
| `PORT` | No | HTTP port; defaults to `3000` |
| `DATABASE_URL` | Yes to start server | PostgreSQL/Neon connection string |
| `RESEND_API_KEY` | No | Enables asynchronous submission receipts |
| `RESEND_FROM_EMAIL` | No | Verified Resend sender address |
| `ENCRYPTION_KEY` | Yes to start server | 32-byte AES key as exactly 64 hexadecimal characters |
| `JWT_SECRET` | Yes to start server | Random signing secret of at least 32 characters |

Receipts are skipped if the API key, sender address, or return email is absent. A receipt delivery failure is logged and does not change the successful submission response. Generate keys locally, keep them out of source control, and back up `ENCRYPTION_KEY` securely: encrypted returns cannot be decrypted if that key is lost.

## Authentication and data protection

Register with `POST /api/auth/register` using `full_name`, `email`, and a password of at least six characters. Login with `POST /api/auth/login`; both return a bearer token. Send it as `Authorization: Bearer <token>` for `GET /api/auth/me` and all `/api/returns` requests. Returns are scoped to their owner. Sensitive return fields and financial figures are stored as AES-256-GCM ciphertext and decrypted in API responses. List searches decrypt only the authenticated user's rows before filtering. Return list/detail responses are cached per user for 60 seconds and invalidated on writes.

## Endpoints

- `GET /api/health`
- `POST /api/paye/calculate` with `{ "gross_salary": "30000.00" }`
- `GET /api/returns?status=Draft&search=Ada`
- `GET /api/returns/:id`
- `POST /api/returns`
- `PUT /api/returns/:id`
- `DELETE /api/returns/:id`
- `POST /api/returns/:id/submit`

Return mutations calculate deductions and PAYE on the server. Drafts may have a zero gross salary; submission requires a positive salary, a full name, a valid KRA PIN, and a `YYYY-MM` tax month. Submitted records cannot be edited or deleted. Validation responses use `{ "success": false, "error": { "code": "VALIDATION_ERROR", "message": "...", "field": "..." } }`.

## Assumptions

- The assessment's provided rates, caps, band widths, and relief are the calculation source of truth; tax rules can be revised centrally in `config/taxRules.js`.
- NSSF, SHIF, housing levy, taxable pay, tax before relief, and final PAYE are rounded to two decimals using `ROUND_HALF_UP` where applicable.
- `gross_salary` accepts non-negative decimal values up to the PostgreSQL `NUMERIC(12, 2)` limit. Inputs with more than two fractional digits are rejected.
- Required profile fields are collected when creating a return because the database schema declares them `NOT NULL`; a draft may defer salary entry by omitting it or setting it to zero.
- Search matches full name or KRA PIN case-insensitively. The status filter accepts only `Draft` and `Submitted`.

## How I worked

I implemented the tax rules as a centralized configuration and a pure `decimal.js` calculation service, then wired the Express API to a PostgreSQL model with draft-only conditional mutations. I added focused calculator and Supertest coverage, used mocked persistence so API tests run without cloud credentials, and documented the Neon/Resend setup and validation assumptions.