# Etaxfiler PAYE Return Helper ("Tax Filing Bila Stress")

A full-stack mobile application and REST API for preparing, calculating, saving, submitting, and exporting monthly Kenyan PAYE (Pay-As-You-Earn) tax returns.

- **Mobile App (Mtax):** Flutter + Riverpod + `go_router` + Dio + Offline Sync + PDF Export
- **Backend API:** Node.js + Express + PostgreSQL (Neon Serverless) + `decimal.js` + AES-256-GCM Encryption + JWT Auth + Resend
- **Live Hosted API (Render):** `https://paye-return-helper-backend.onrender.com` *(Health check: `https://paye-return-helper-backend.onrender.com/api/health`)*

> **Quick Note for Reviewers:** The backend API is **already live on Render**, so you can run the Flutter app immediately without setting up a local server or database. If you prefer to run and test the backend locally, full setup instructions are included below.

---

## System Architecture

```mermaid
flowchart LR
    subgraph Mobile["Flutter Mobile App (Riverpod)"]
        UI["UI Layer (Wizard, List, Detail, PDF)"]
        State["Riverpod Providers + SyncService"]
        Cache["Local Cache & Offline Queue (SharedPreferences)"]
        Net["Dio HTTP Client + JWT Interceptor"]
        UI --> State
        State --> Cache
        State --> Net
    end

    subgraph Backend["Node.js + Express API (Render)"]
        Auth["Auth Middleware (JWT)"]
        Routes["Express Routes (/api/auth, /api/paye, /api/returns)"]
        Calc["PAYE Calculator (decimal.js + config/taxRules.js)"]
        Enc["Encryption Service (AES-256-GCM)"]
        MemCache["In-Memory TTL Cache"]
        Email["Email Service (Resend)"]
        Routes --> Auth
        Routes --> Calc
        Routes --> MemCache
        Routes --> Enc
        Routes --> Email
    end

    DB[("Neon PostgreSQL (HTTPS Serverless)")]

    Net -- "HTTPS / JSON" --> Routes
    Enc -- "Encrypted Records" --> DB
```

### Why This Architecture & Design Choices

1. **Server as the Single Source of Truth (`decimal.js` + `config/taxRules.js`):**
   - All official deductions (NSSF, SHIF, Housing Levy, tax bands, personal relief) are isolated in `config/taxRules.js` and computed with `decimal.js` (`ROUND_HALF_UP`)—never JavaScript floating point—so rates can be updated without rewriting business logic.
   - The Flutter app shows a live client-side preview while typing in Step 2, then displays and stores the server-verified calculation in Step 3.
2. **Neon PostgreSQL over HTTPS (`@neondatabase/serverless`):**
   - Instead of raw TCP port `5432` pools (which can suffer from idle drops or ISP/firewall timeouts), the backend connects to Neon over stateless HTTPS (`443`), keeping cold starts fast and connections reliable.
3. **Encryption at Rest (`services/encryptionService.js`):**
   - Sensitive taxpayer fields (`full_name`, `kra_pin`, `email`, and financial figures) are encrypted with **AES-256-GCM** (unique random IV + auth tag per write) before being stored in PostgreSQL and decrypted on read.
4. **Two-Layer Caching & Offline-First Drafts:**
   - **Backend:** An in-memory TTL cache per `user_id` serves repeated `GET /api/returns` queries fast and invalidates automatically on any `POST`, `PUT`, `DELETE`, or `submit`.
   - **Mobile:** `SharedPreferences` caches the user's returns for instant startup and offline viewing. Drafts created or edited offline are queued locally and automatically synced via `connectivity_plus` when internet access returns.
5. **Clean Separation of Concerns:**
   - **Backend:** `config/` -> `routes/` -> `middleware/` -> `controllers/` -> `services/` -> `models/` -> `database/`.
   - **Flutter:** `lib/data/` (models & Riverpod providers) -> `lib/network/` (Dio client & services) -> `lib/ui/` (pages & reusable components) -> `lib/util/` (validators, formatters, PDF exporter).

---

## Screenshots

| Login / Returns List | Step 1–2: Details & Salary | Step 3: Breakdown & PDF |
| :---: | :---: | :---: |
| ![Returns List](screenshots/01_returns_list.jpeg) | ![Wizard](screenshots/02_wizard.jpeg) | ![Summary PDF](screenshots/03_summary_pdf.jpeg) |


---

## Option 1: Run Only the Flutter App (Using the Hosted Render API)

If you want to test the app immediately against the live backend on Render:

### 1. Clone the Repository
```bash
git clone [https://github.com/Nick8-design/Mtax](https://github.com/Nick8-design/Mtax)
cd Mtax/mtax
```

### 2. Configure `.env`
Create a `.env` file in the Flutter project root (you can copy `.env.example`):

```env
API_BASE_URL=[https://paye-return-helper-backend.onrender.com/api](https://paye-return-helper-backend.onrender.com/api)
```
> **Note:** Render's free tier may take 20–30 seconds to wake up on the very first request after inactivity.

### 3. Install Dependencies & Run
```bash
flutter pub get
flutter run
```

---

## Option 2: Run the Backend Locally & Connect the App

### A. Backend Setup (`paye-return-helper-backend`)

1. **Navigate & install dependencies:**
   ```bash
   cd paye-return-helper-backend
   npm install
   ```

2. **Configure environment variables:**
   Create a `.env` file from `.env.example`:
   ```env
   PORT=3000
   DATABASE_URL=postgresql://<user>:<password>@<neon-host>/<db>?sslmode=require
   JWT_SECRET=your_long_random_jwt_secret
   # Generate with: node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
   ENCRYPTION_KEY=your_64_character_hex_key
   RESEND_API_KEY=re_xxxxxxxxx        # Optional: email receipts gracefully skip if omitted
   RESEND_FROM_EMAIL=onboarding@resend.dev
   ```

3. **Start the server:**
   ```bash
   npm run dev
   ```
   The server auto-creates the `users` and `paye_returns` tables on startup and listens on `http://localhost:3000`.
   Verify it is running:
   ```bash
   curl http://localhost:3000/api/health
   # Expected: {"status":"ok"}
   ```

### B. Pointing the Flutter App to Your Local Backend

Edit `.env` in the Flutter project root (`lib/network/api_client.dart` reads `API_BASE_URL` via `flutter_dotenv`):

- **Android Emulator:**
  ```env
  API_BASE_URL=[http://10.0.2.2:3000/api](http://10.0.2.2:3000/api)
  ```
- **Physical Android Phone (same Wi-Fi as your computer):**
  Find your machine's LAN IP (`ip a` or `hostname -I` on Linux, `ipconfig` on Windows) and set:
  ```env
  API_BASE_URL=http://<YOUR_LAN_IP>:3000/api
  ```
- **Desktop / iOS Simulator:**
  ```env
  API_BASE_URL=http://localhost:3000/api
  ```

Restart the Flutter app (`flutter run`) after editing `.env`.

---

## Running Tests (One Command Each)

### Backend Unit & API Integration Tests
Runs all `decimal.js` calculation tests (all 4 spec test vectors + band boundaries + edge cases), AES-256-GCM encryption tests, and Supertest API endpoint tests:
```bash
cd paye-return-helper-backend
npm test
```

### Flutter Unit & Widget Tests
Runs KRA PIN validation tests, offline draft/cache tests, PDF generation tests, and UI widget tests:
```bash
cd mtax
flutter test
```

---

## Backend API Endpoints

All `/api/returns/*` routes require `Authorization: Bearer <token>`.

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/health` | Health check (`{"status":"ok"}`) |
| `POST` | `/api/auth/register` | Create account (`full_name`, `email`, `password`) -> returns JWT + user |
| `POST` | `/api/auth/login` | Login (`email`, `password`) -> returns JWT + user |
| `GET` | `/api/auth/me` | Get authenticated user profile |
| `POST` | `/api/paye/calculate` | Stateless PAYE breakdown for a given `gross_salary` |
| `GET` | `/api/returns` | List user's returns; supports `?status=Draft\|Submitted` and `?search=<name_or_pin>` |
| `GET` | `/api/returns/:id` | Get a single return (scoped to owner) |
| `POST` | `/api/returns` | Create a `Draft` return (server calculates all PAYE fields) |
| `PUT` | `/api/returns/:id` | Update a `Draft` return (rejects `Submitted` returns with `409 Conflict`) |
| `DELETE` | `/api/returns/:id` | Delete a `Draft` return (rejects `Submitted` returns with `409 Conflict`) |
| `POST` | `/api/returns/:id/submit` | Validate & lock return as `Submitted` (read-only) + optional Resend receipt |

### Quick `curl` API Test Flow
```bash
# 1. Calculate PAYE (expect PAYE = 15503.60 for 85,000)
curl -X POST http://localhost:3000/api/paye/calculate \
  -H "Content-Type: application/json" \
  -d '{"gross_salary": 85000}'

# 2. Register & capture token
curl -X POST http://localhost:3000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"full_name":"Jane Doe","email":"jane@example.com","password":"password123"}'
```

---

## Step-by-Step Guide to Testing the App

1. **Register / Log In:** Open the app and register a new account (or log in). Each user only sees their own returns.
2. **Create a Return (3-Step Wizard):**
   - **Step 1 (Taxpayer Details):** Enter Full Name, KRA PIN (try an invalid PIN like `12345` to see inline validation, then a valid one like `A123456789B`), and Tax Month.
   - **Step 2 (Gross Salary):** Enter `85000` to see the live preview, or tap **Save as Draft** to verify saving at any step.
   - **Step 3 (Summary):** Review the server-calculated breakdown (`NSSF: 4,320.00`, `SHIF: 2,337.50`, `Housing Levy: 1,275.00`, `Taxable Pay: 77,067.50`, `Tax Before Relief: 17,903.60`, `Personal Relief: 2,400.00`, `PAYE Due: 15,503.60`).
3. **Search & Filter:** On the Returns List screen, search by name or KRA PIN and toggle between **All**, **Draft**, and **Submitted** chips.
4. **Offline Drafts & Auto-Sync:** Turn off Wi-Fi/mobile data on your device/emulator, create or edit a Draft (it saves locally with an *Offline / Pending Sync* badge), then turn connectivity back on and watch it sync automatically.
5. **Submit & Read-Only Lock:** Submit a return from Step 3. Reopen it from the list to verify it is read-only (edit and delete actions are disabled/rejected).
6. **Export / Share PDF:** Tap **Export / Share PDF** on the summary or detail screen to generate and share the formatted KES return summary.

---

## Assumptions

- KRA PIN format follows `^[AP]\d{9}[A-Z]$` (11 characters: `A` or `P`, 9 digits, 1 uppercase letter).
- Tax rules follow the simplified monthly rates provided in the assessment specification (`config/taxRules.js`), not live statutory KRA tables.
- All monetary amounts are in Kenyan Shillings (KES) and rounded half-up to 2 decimal places.
- Drafts can be saved at Step 1 with `gross_salary = 0`, while submitting a return requires `gross_salary > 0`, a valid KRA PIN, full name, and tax month.

---

## What I Would Do With More Time

- Add **SQLite / Drift** on Flutter for structured offline storage and pagination on large return histories.
- Add **email verification / password reset OTPs** via Resend and **refresh tokens** for longer sessions.
- Add **multi-month analytics** (annual PAYE & statutory deduction charts) and **Docker Compose** for one-command local backend + Postgres setup.
- Add **GitHub Actions CI** to run `npm test` and `flutter test` automatically on every push.

---

## How I Worked

- **Architecture & Planning:** Designed the API contract, `decimal.js` calculation rules, and folder structure first before generating code.
- **AI Tools Used:** Used AI assistance to scaffold boilerplate (Express routes/controllers, Flutter Riverpod providers, and Jest/Widget test suites) and to debug Neon TCP vs. serverless HTTPS connectivity.
- **Verification:** Manually reviewed all calculation formulas against the 4 specification test vectors and band boundaries, verified encryption/auth flows, and ran `npm test` and `flutter test` end-to-end.