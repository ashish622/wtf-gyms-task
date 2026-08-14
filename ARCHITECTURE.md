# System Architecture & Monorepo Design

## 1. Monorepo Overview

The repository `wtf_flutter_test` is structured as a modular Flutter monorepo containing two client applications, a shared core package, and a local Node.js token & sync server.

```
wtf_flutter_test/
├─ README.md                  # Setup & execution instructions
├─ AI_LEDGER.md               # Mandatory AI-Native evidence ledger
├─ ARCHITECTURE.md            # System architecture document
├─ DECISIONS.md               # Architectural Decision Records (ADRs #1-#3)
├─ token_server/              # Node.js 100ms JWT token & local WebSocket sync relay
│  ├─ index.js
│  ├─ package.json
│  ├─ .env.example
│  └─ README.md
├─ shared/                    # Reusable Flutter package
│  ├─ pubspec.yaml
│  └─ lib/
│     ├─ models/              # UserModel, MessageModel, CallRequestModel, SessionLogModel, RoomMetaModel
│     ├─ services/            # SyncService, AuthService, ChatService, CallService, LogService
│     ├─ cubits/              # AuthCubit, ChatCubit, CallCubit, SessionLogCubit
│     ├─ utils/               # AppColors, AppTheme, DevLogger, DateFormatter
│     ├─ views/               # SessionLogsView
│     └─ widgets/             # DevPanelFab, RoleBadge, PrimaryButton, ChatBubble, PreJoinDeviceCheckModal, RtcVideoRoomScreen, RatingBottomSheet
├─ guru_app/                  # Member App (DK Persona)
│  ├─ lib/                    # Onboarding, Home, Chat, Scheduler, Call Pre-Join, Session Logs
│  ├─ test/                   # Unit test suite
│  └─ pubspec.yaml
└─ trainer_app/               # Trainer App (Aarav Persona)
   ├─ lib/                    # Login, Home, Members list, Chat, Requests, Session Logs
   ├─ test/                   # Unit test suite
   └─ pubspec.yaml
```

---

## 2. High-Level Data Flow Diagram

```mermaid
sequenceDiagram
    autonumber
    actor DK as Member (Guru App)
    participant GuruBloc as Guru ChatCubit / CallCubit
    participant Sync as Shared SyncService
    participant Server as Token Server (ws://localhost:3000)
    participant TrainerBloc as Trainer CallCubit / ChatCubit
    actor Aarav as Trainer (Trainer App)

    DK->>GuruBloc: Request Call ("today 6:00 PM", note: "Macros review")
    GuruBloc->>Sync: addCallRequest(CallRequest.pending)
    Sync->>Server: WebSocket WS_CALL_REQUEST
    Server->>Sync: Broadcast NEW_CALL_REQUEST
    Sync->>TrainerBloc: Emit updated callRequests
    Aarav->>TrainerBloc: Approve Request
    TrainerBloc->>Sync: updateCallRequest(CallRequest.approved)
    Sync->>Server: WebSocket UPDATE_CALL_REQUEST
    Server->>Sync: Broadcast CALL_REQUEST_UPDATED
    Sync->>GuruBloc: Emit updated callRequests + System Chat Message
    DK->>GuruBloc: Join Call (Pre-join check ok)
    Aarav->>TrainerBloc: Join Call (Pre-join check ok)
    GuruBloc->>Server: GET /token?userId=member_dk&role=member
    TrainerBloc->>Server: GET /token?userId=trainer_aarav&role=trainer
    Server-->>GuruBloc: Return 100ms JWT Token
    Server-->>TrainerBloc: Return 100ms JWT Token
    DK->>Aarav: 100ms RTC Video Call Session
    Aarav->>TrainerBloc: End Call
    TrainerBloc->>Sync: createSessionLog()
    Sync->>Server: Broadcast SESSION_LOG_ADDED
```

---

## 3. Key Subsystems & Quality Controls

### Observability & In-App DevPanel
Both apps include a floating "⋮" FAB that toggles the `DevPanel` modal. The DevPanel inspects:
- Masked environment secrets (`100ms Access Key: 669a***2f10`).
- Build system information (`WTF Gyms AI-Native v1.0.0 (Dart 3.12)`).
- The last 20 structured log entries tagged with `[CHAT]`, `[RTC]`, `[SCHEDULE]`, `[AUTH]`.
- Copyable logs & error action triggers.

### Linting & Zero-Warning Assurance
The entire codebase complies strictly with `flutter_lints`. Running `flutter analyze` across `shared`, `guru_app`, and `trainer_app` returns `No issues found!`.
