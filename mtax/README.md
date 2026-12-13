# Etaxfiler PAYE Return Helper

A Flutter mobile and desktop application for preparing, saving as draft, previewing, calculating, and submitting monthly Kenya PAYE (Pay As You Earn) tax returns to a Node.js/Express backend API.

---

## Features

- **Multi-Step Return Wizard**:
  - **Step 1: Taxpayer Details**: Full Name, KRA PIN (validated against regex `^[AP]\d{9}[A-Z]$` with inline friendly error messages), Month selection (`YYYY-MM`), and optional validated Email.
  - **Step 2: Salary & Live Preview**: Real-time statutory tax preview as you type (NSSF, SHIF 2.75%, Housing Levy 1.5%, Taxable Pay, Gross Tax, Personal Relief KES 2,400, and PAYE Tax Due).
  - **Step 3: Summary & Server Calculation**: Server as the single source of truth for final figures, with a confirmation dialog before locked submission.
- **Draft Management**: Save returns as **Draft** at any stage, reopen drafts from the list to continue editing, or delete unneeded drafts.
- **Submitted Return Lock**: Once submitted, returns are locked as **Submitted** and marked read-only (editing and deleting actions are automatically disabled/hidden).
- **Search & Filtering**: Search returns by Taxpayer Name or KRA PIN, filter by status chips (**All**, **Draft**, **Submitted**), and pull-to-refresh.
- **Responsive & Accessible UI**: Supports Mobile bottom navigation and Tablet/Desktop `SidebarX` navigation, with `SingleChildScrollView` to prevent keyboard or text scaling overflows.
- **Resilient Network Layer**: Clear error mapping for connection timeouts, socket errors, bad requests, conflicts, and server errors with user-friendly retry buttons.

---

## Project Structure

```text
lib/
├── main.dart                      # App entry point & GoRouter configuration
├── util.dart                      # Barrel export file for utilities
├── theme/
│   └── app_theme.dart             # Material 3 design system & typography
├── util/
│   ├── validators.dart            # KRA PIN, Name, Month, Salary, and Email validators
│   ├── currency_formatter.dart    # KES currency formatting (e.g. KES 15,503.60)
│   └── paye_preview_calculator.dart # Local live tax preview calculation engine
├── data/
│   ├── status_filters.dart        # ReturnStatusFilter enum & API query values
│   ├── model/
│   │   └── paye_return.dart       # Immutable PayeReturn & PayeBreakdown data models
│   └── provider.dart              # Riverpod state management providers
├── network/
│   ├── api_client.dart            # Dio client setup, timeouts, & error handler
│   └── paye_service.dart          # Backend API integration service
└── ui/
    ├── HomePage.dart              # Main responsive shell (Mobile / Desktop SidebarX)
    ├── components/
    │   ├── status_badge.dart      # Draft vs Submitted visual chip badge
    │   ├── breakdown_card.dart    # Itemized KES statutory deduction breakdown card
    │   ├── state_views.dart       # Reusable Loading, Empty, and Error state views
    │   └── return_list_tile.dart  # Return summary card for returns list
    └── pages/
        ├── returns_list_page.dart # Returns listing with search, filtering & pull-to-refresh
        ├── return_wizard_page.dart# 3-step creation & draft editing wizard
        └── return_detail_page.dart# Read-only details view for submitted returns
```

---

## Environment & `.env` Configuration

The application uses `flutter_dotenv` to load backend API configuration from `.env`.

Create a `.env` file in the project root directory (copy from `.env.example`):

```env
API_BASE_URL=http://10.0.2.2:5000/api
```

### Configuration Options:

- **Android Emulator**: Use `http://10.0.2.2:5000/api` (points to `localhost:5000` on the host machine).
- **Physical Phone (Local Wi-Fi)**: Use your host computer's LAN IP address, e.g., `http://192.168.1.50:5000/api`.
- **Desktop (Linux/macOS/Windows) / iOS Simulator**: Use `http://localhost:5000/api`.

---

## Installation & Running

1. **Install Dependencies**:
   ```bash
   flutter pub get
   ```

2. **Ensure `.env` exists**:
   ```bash
   cp .env.example .env
   ```

3. **Run the Application**:
   ```bash
   flutter run
   ```

---

## Testing

Run unit tests (covering KRA PIN regex, name, salary, email validation, and local tax preview engine) and widget tests:

```bash
flutter test
```

To run static analysis:

```bash
flutter analyze
```
