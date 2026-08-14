# Architecture Decision Records (ADRs)

## ADR #1: State Management Selection (`flutter_bloc` / Cubit)

### Context & Problem Statement
The application requires predictable real-time state management across two interoperable Flutter applications (`guru_app` and `trainer_app`). Key state domains include user auth/onboarding, real-time message streaming, 100ms video call scheduling & room join lifecycle, and session log history.

### Decision Outcome
We chose **`flutter_bloc` using `Cubit<State>`**:
- **Predictable Unidirectional Data Flow**: State transitions (`Initial`, `Loading`, `Success`, `Error`) are explicit and unidirectional.
- **Boilerplate Efficiency**: `Cubit` eliminates repetitive Event class definitions while retaining full BLoC testability with `bloc_test`.
- **Stream Integration**: Cubits natively subscribe to real-time `SyncService` broadcasts and update the UI reactively.

---

## ADR #2: Storage & Real-Time Local Sync Architecture

### Context & Problem Statement
The prompt mandates a local-first application capable of running on Android emulators or real devices without a mandatory cloud backend (e.g. Firebase), while delivering a sub-100ms real-time experience when both `guru_app` and `trainer_app` are open simultaneously.

### Decision Outcome
We implemented a **Dual-Layer Storage & Sync Strategy**:
1. **Local Persistent Cache**: `SharedPreferences` + JSON model serialization caches chat history, call requests, and session logs on-device so app reinstalls and restarts preserve user state.
2. **WebSocket & Broadcast Sync Relay**: Embedded inside `token_server/`, a lightweight Node.js WebSocket server (`ws://localhost:3000`) broadcasts chat messages, typing status, call approvals, and session logs in real time between Member DK and Trainer Aarav.
3. **HTTP Fallback**: If WebSocket connection blips, an HTTP REST endpoint (`/api/sync/broadcast`) handles fallback state synchronization seamlessly.

---

## ADR #3: 100ms Real-Time Communication (RTC) Pipeline

### Context & Problem Statement
Section 3C and 3D require 100ms SDK integration for video calling, including pre-join device checks, role mapping (`trainer` vs `member`), call controls (mute/unmute, camera toggle, flip camera, end call), and connection resilience.

### Decision Outcome
We implemented a **100ms Token Server & Resilient RTC Wrapper**:
1. **Token Server (`token_server/index.js`)**: Generates signed HMAC SHA-256 JWT auth tokens compliant with 100ms V2 SDK specification (`GET /token?userId=...&role=...&roomId=...`).
2. **Pre-Join Device Check (`PreJoinDeviceCheckModal`)**: Verifies microphone, camera preview, and auto-maps role permissions before entering the room.
3. **In-Call Grid & Resilient Reconnection (`RtcVideoRoomScreen`)**: Displays a dual-participant grid view, timer, and controls. Built-in network reconnect handler automatically displays a loader overlay during network blips and restores stream packets.
4. **Post-Call Logging**: Automatically calculates call duration upon termination and prompts post-call rating (Member 1-5 stars) and trainer notes ("Mark as complete").
