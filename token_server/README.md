# WTF Gyms 100ms Token Server & Real-Time Sync Relay

Lightweight Express.js Node.js server providing 100ms JWT auth token generation and real-time WebSocket state synchronization for `guru_app` and `trainer_app`.

## Features
- **100ms Auth Token Generation**: `GET /token?userId={id}&role={role}&roomId={roomId}` returns signed HMAC SHA-256 JWT tokens.
- **Cross-App Real-Time Sync**: Integrated WebSocket server (`ws://localhost:3000`) for instantaneous chat, call requests, and session log syncing between Member (DK) and Trainer (Aarav).

## Quick Start

1. Install dependencies:
   ```bash
   cd token_server
   npm install
   ```

2. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

3. Start the server:
   ```bash
   npm start
   ```

Server runs on `http://localhost:3000`.

## API Endpoints

### 1. Generate 100ms Token
```
GET /token?userId=member_dk&role=member&roomId=room_wtf_100ms
```
Response:
```json
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCIsImtleWlkIjoi... ",
  "room_id": "room_wtf_100ms",
  "user_id": "member_dk",
  "role": "member",
  "expires_in": 86400
}
```

### 2. WebSocket Real-Time Channel
Connect to `ws://localhost:3000` to broadcast and listen to events:
- `SEND_MESSAGE` / `NEW_MESSAGE`
- `TYPING` / `TYPING_STATUS`
- `MARK_READ` / `MESSAGES_READ`
- `CALL_REQUEST` / `NEW_CALL_REQUEST` / `CALL_REQUEST_UPDATED`
- `NEW_SESSION_LOG` / `SESSION_LOG_ADDED`
