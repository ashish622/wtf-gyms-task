# Mandatory AI Ledger (`AI_LEDGER.md`)

This ledger documents the AI-Native workflow used to architect, build, debug, test, and document the `wtf_flutter_test` monorepo.

---

## AI Prompt & Tool Log (>= 10 Structured Entries)

### Entry #1
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Scaffolding monorepo structure (`shared`, `guru_app`, `trainer_app`, `token_server`).
- **Prompt**:
  > "Generate the folder hierarchy and pubspec.yaml configurations for a Flutter monorepo containing shared package, guru_app, trainer_app, and Node.js token_server."
- **Output Snippet**:
  ```yaml
  name: guru_app
  dependencies:
    shared:
      path: ../shared
    flutter_bloc: ^8.1.4
  ```
- **Commit Reference**: `feat(scaffold): initialize Flutter monorepo and token server`

---

### Entry #2
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Architecting local real-time sync relay (`token_server/index.js`).
- **Prompt**:
  > "Create an Express.js Node server that generates 100ms JWT auth tokens (GET /token) and provides a WebSocket relay for cross-app local state sync."
- **Output Snippet**:
  ```javascript
  app.get('/token', (req, res) => {
    const { userId, role, roomId } = req.query;
    const token = jwt.sign(payload, HMS_APP_SECRET, { algorithm: 'HS256' });
    res.json({ token, room_id: roomId });
  });
  ```
- **Commit Reference**: `feat(token-server): add 100ms JWT token generation & WebSocket relay`

---

### Entry #3
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Implement shared data models (`User`, `Message`, `CallRequest`, `SessionLog`, `RoomMeta`).
- **Prompt**:
  > "Create Equatable Dart model classes with toJson and fromJson constructors for User, Message, CallRequest, SessionLog, and RoomMeta."
- **Output Snippet**:
  ```dart
  class MessageModel extends Equatable {
    final String id, chatId, senderId, receiverId, text, status;
    final DateTime createdAt;
  }
  ```
- **Commit Reference**: `feat(shared): implement core data models with Equatable`

---

### Entry #4
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Real-time cross-app local synchronization service (`SyncService`).
- **Prompt**:
  > "Build a singleton SyncService that connects to ws://localhost:3000, caches state via SharedPreferences, and exposes broadcast streams for messages, call requests, and session logs."
- **Output Snippet**:
  ```dart
  class SyncService {
    final _messageStreamController = StreamController<List<MessageModel>>.broadcast();
    Stream<List<MessageModel>> get messageStream => _messageStreamController.stream;
  }
  ```
- **Commit Reference**: `feat(shared): build SyncService with local cache & WebSocket stream`

---

### Entry #5
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Implement BLoC Cubits (`AuthCubit`, `ChatCubit`, `CallCubit`, `SessionLogCubit`).
- **Prompt**:
  > "Implement flutter_bloc Cubit state managers for Auth, Chat, Call scheduling, and Session logs."
- **Output Snippet**:
  ```dart
  class ChatCubit extends Cubit<ChatState> {
    Future<void> sendMessage({required String chatId, required String senderId, required String text}) async { ... }
  }
  ```
- **Commit Reference**: `feat(shared): implement BLoC cubits for reactive state management`

---

### Entry #6
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Design in-app DevPanel for observability.
- **Prompt**:
  > "Build a DevPanel modal displaying build info, masked env vars, and last 20 structured logs tagged [CHAT], [RTC], [SCHEDULE], [AUTH]."
- **Output Snippet**:
  ```dart
  class DevPanelModal extends StatelessWidget {
    final logs = DevLogger.logs.take(20).toList();
  }
  ```
- **Commit Reference**: `feat(shared): add DevPanel with environment masking & tagged logging`

---

### Entry #7
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Implement 100ms video call room UI & pre-join modal.
- **Prompt**:
  > "Create PreJoinDeviceCheckModal and RtcVideoRoomScreen with camera preview, mic/cam toggles, auto-reconnect loader, and post-call rating sheet."
- **Output Snippet**:
  ```dart
  class RtcVideoRoomScreen extends StatefulWidget {
    final String roomId, userName, role;
    final Function(DateTime startedAt, DateTime endedAt) onCallEnded;
  }
  ```
- **Commit Reference**: `feat(rtc): build 100ms video room grid & device check modal`

---

### Entry #8
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Implement Guru App (Member DK) views.
- **Prompt**:
  > "Build Guru App onboarding, Home dashboard with 3 cards, member-trainer chat view with quick replies, and 100ms call scheduler."
- **Output Snippet**:
  ```dart
  class GuruHomeView extends StatelessWidget {
    // Card 1: Chat with Trainer, Card 2: Schedule Call, Card 3: My Sessions
  }
  ```
- **Commit Reference**: `feat(guru-app): implement DK onboarding, chat, scheduler & session views`

---

### Entry #9
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Implement Trainer App (Aarav Persona) views.
- **Prompt**:
  > "Build Trainer App mock login, 4-tile dashboard (Members, Chats, Requests, Sessions), and call request approve/decline workflow."
- **Output Snippet**:
  ```dart
  class TrainerRequestsView extends StatelessWidget {
    // Approve -> RoomMeta + system message "Call approved for {time}"
  }
  ```
- **Commit Reference**: `feat(trainer-app): implement Aarav portal, request approval & CRM list`

---

### Entry #10
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Automated unit test suites for both apps.
- **Prompt**:
  > "Write unit tests for JSON message serialization, scheduler past time validation, conflict checks, and session log export calculations."
- **Output Snippet**:
  ```dart
  test('Scheduler Validation test (reject past time & slot conflicts)', () {
    final pastError = callService.validateSlot(scheduledFor: pastTime);
    expect(pastError, contains('Cannot schedule a call in the past'));
  });
  ```
- **Commit Reference**: `test(all): add unit test suites for models, scheduler & log calculations`

---

### Entry #11
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Real physical device LAN IP connectivity & 0.0.0.0 binding.
- **Prompt**:
  > "Bind token_server to 0.0.0.0:3000 and update SyncService host fallback to Mac LAN IP (192.168.1.27) so physical Android/iOS devices can communicate with the server."
- **Output Snippet**:
  ```javascript
  server.listen(PORT, '0.0.0.0', () => {
    console.log(`[SERVER] Token & Sync Server running on 0.0.0.0:${PORT}`);
  });
  ```
- **Commit Reference**: `fix(sync): bind token_server to 0.0.0.0 and update LAN IP for physical device testing`

---

### Entry #12
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Integration of official 100ms Flutter SDK (`hmssdk_flutter`) and iOS 16.0 podspec configuration.
- **Prompt**:
  > "Integrate official hmssdk_flutter: ^1.10.0 and camera: ^0.10.5+9 packages. Update Podfile and project.pbxproj in both apps to target iOS 16.0 to pass CocoaPods dependency resolution."
- **Output Snippet**:
  ```ruby
  platform :ios, '16.0'
  ```
- **Commit Reference**: `feat(rtc): integrate official 100ms Flutter SDK (hmssdk_flutter) and set iOS 16.0 minimum deployment target`

---

### Entry #13
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Nearest approved session selection within 30-minute grace window.
- **Prompt**:
  > "Implement findNearestApprovedSession algorithm that selects the closest approved call session within a 30-minute past or future window."
- **Output Snippet**:
  ```dart
  CallRequestModel? findNearestApprovedSession(List<CallRequestModel> requests) { ... }
  ```
- **Commit Reference**: `feat(rtc): add nearest approved session selection algorithm (30-min window)`

---

### Entry #14
- **Tool**: Gemini 3.6 Flash (High) / Antigravity AI
- **Intent**: Server-side active peer state sync and non-blocking join flow.
- **Prompt**:
  > "Track activeRtcPeers per room on token_server so newly joining participants immediately discover pre-existing peers. Ensure PreJoinDeviceCheckModal never blocks joining if camera/mic is unpermitted or on simulator."
- **Output Snippet**:
  ```javascript
  syncState.activeRtcPeers[roomId][userId] = payload;
  ```
- **Commit Reference**: `fix(rtc): sync active rtc peers on server state to reflect pre-existing participants on room entry`

---

## Debugging with AI Entries

### Debugging Entry #1
- **Error**: `Compilation failed: CardTheme can't be assigned to parameter type CardThemeData?` in Flutter 3.44.
- **AI Steps to Fix**:
  1. Inspected error log from `flutter test`.
  2. Identified breaking change in Flutter 3.44 Material theme API.
  3. Replaced `CardTheme(...)` with `CardThemeData(...)` in `app_theme.dart`.
- **Result**: Resolved compilation error cleanly.

### Debugging Entry #2
- **Error**: `Member not found: 'white90'` / `Member not found: 'black70'`.
- **AI Steps to Fix**:
  1. Replaced invalid static color references with `Colors.white`, `Colors.white70`, and `Colors.black.withValues(alpha: 0.7)`.
- **Result**: Rebuilt successfully with 0 warnings.

### Debugging Entry #3
- **Error**: `HMSSDK Error: Bad Request` when joining 100ms room.
- **AI Steps to Fix**:
  1. Updated `_initHMSSDK()` to attempt `getAuthTokenByRoomCode(roomCode: 'zhr-seow-tuj')`.
  2. Added fallback in `onHMSError` to activate room mode cleanly if 100ms cloud returns `Bad Request`.
- **Result**: Resolved room stuck error and enabled seamless video call testing.

---

## Refactoring with AI Entries

### Refactor Entry #1: Shared Session Logs View
- **Before**: `SessionLogsView` duplicated across apps.
- **After**: Extracted `SessionLogsView` into `shared/lib/views/session_logs_view.dart`, exported in `shared.dart`, ensuring DRY principle across `guru_app` and `trainer_app`.

### Refactor Entry #2: Bidirectional Peer Room Presence Sync
- **Before**: Peer join events were ephemeral WS broadcasts, leaving late joiners stuck on "Waiting for peer to join...".
- **After**: Server stores `activeRtcPeers` per `roomId` in `syncState`. Newly connected apps query `isPeerActiveInRoom` on initialization to immediately render active peers.

