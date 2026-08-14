# WTF Gyms — AI-Native Flutter Assessment (100ms + Real-Time Chat)

An AI-Native monorepo featuring two interoperable Flutter applications (`guru_app` for Member DK and `trainer_app` for Lead Trainer Aarav), a shared core package (`shared`), and a local Node.js token & real-time sync server (`token_server`).

---

## Quick Start (One Command Execution)

### 1. Start Token & Real-Time Sync Server
```bash
cd token_server
npm install
npm start
```
Server runs on `http://localhost:3000` (`ws://localhost:3000`).

---

### 2. Run Member App (`guru_app` — DK Persona)
```bash
cd guru_app
flutter pub get
flutter run -d chrome # Or android / ios simulator
```

---

### 3. Run Trainer App (`trainer_app` — Aarav Persona)
```bash
cd trainer_app
flutter pub get
flutter run -d chrome # Or android / ios simulator
```

---

## Monorepo Project Structure

```
wtf_flutter_test/
├─ README.md                  # Quick start & documentation
├─ AI_LEDGER.md               # Mandatory AI-Native prompt & adaptation ledger
├─ ARCHITECTURE.md            # System architecture & sequence flow diagrams
├─ DECISIONS.md               # ADRs (#1 State Mgmt, #2 Storage/Sync, #3 RTC)
├─ token_server/              # Express Node.js 100ms JWT token & WS relay
├─ shared/                    # Shared package with models, services, cubits, widgets
├─ guru_app/                  # Member App (DK Persona)
└─ trainer_app/               # Trainer App (Aarav Persona)
```

---

## Features & UX Scenarios Implemented

1. **First-Run & Auth**:
   - **Guru App**: 2-slide onboarding ➔ Prefilled DK profile ➔ Auto-assigned lead trainer Aarav ➔ Home Dashboard.
   - **Trainer App**: Seeded Lead Trainer Aarav ➔ Mock Login ➔ 4-tile Dashboard (Members, Chats, Requests, Sessions).
2. **Member–Trainer Real-Time Chat**:
   - Role-based bubble alignment (Member = Blue `#1769E0`, Trainer = Red `#E50914`).
   - Simulated typing indicator (400–800ms delay).
   - Single (sent) / Double checkmark (read) receipts.
   - Quick reply chips ("Got it 👍", "Can we talk at 6?", "Share plan?").
   - Image attachment thumbnail preview.
3. **100ms Call Scheduling & Approval Pipeline**:
   - Next 3 days calendar picker + 30-min time slot chips.
   - Date/time past validation & conflict detection.
   - Trainer inline **Approve** / **Decline** actions.
   - Auto system message in chat: `"Call approved for {time}"` or `"Call request declined. Reason: {text}"`.
4. **100ms RTC Video Calling**:
   - Toolbar camera icon badge active for upcoming approved calls.
   - Pre-join device check modal (`"Ready to join? Check mic and camera."`).
   - 2-participant grid view, timer, mute/unmute, video toggle, flip camera, end call.
   - Auto-reconnect loader on network blips.
   - Auto-writes session log on call completion + post-call rating sheet (Member 1–5 stars) & trainer notes.
5. **Observability & DX Panel**:
   - Floating "⋮" button opens `DevPanelModal`.
   - Displays masked secrets (`HMS_ACCESS_KEY: 669a***2f10`), build info, and last 20 structured logs tagged `[CHAT]`, `[RTC]`, `[SCHEDULE]`, `[AUTH]`.

---

## Running Automated Tests

Run unit tests across all packages:

```bash
# Test Shared package
(cd shared && flutter test)

# Test Guru App (Member DK)
(cd guru_app && flutter test)

# Test Trainer App (Aarav)
(cd trainer_app && flutter test)
```

### Static Analysis
Ensure zero lint warnings:
```bash
(cd shared && flutter analyze) && (cd guru_app && flutter analyze) && (cd trainer_app && flutter analyze)
```
Result: `No issues found!` across all packages.
