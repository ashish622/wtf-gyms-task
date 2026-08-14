const express = require('express');
const cors = require('cors');
const jwt = require('jsonwebtoken');
const http = require('http');
const WebSocket = require('ws');
require('dotenv').config();

const app = express();
const server = http.createServer(app);
const wss = new WebSocket.Server({ server });

const PORT = process.env.PORT || 3000;
const HMS_APP_ACCESS_KEY = process.env.HMS_APP_ACCESS_KEY || '669a1b92c4b81c2d9a3b2f10';
const HMS_APP_SECRET = process.env.HMS_APP_SECRET || 'dev_secret_key_wtf_gyms_100ms_assessment';

app.use(cors());
app.use(express.json());

// In-memory sync storage for real-time relay across apps
const syncState = {
  messages: [],
  callRequests: [],
  sessionLogs: [],
  typing: {},
  activeRtcPeers: {}
};

// Connected WebSocket clients
const clients = new Set();

wss.on('connection', (ws) => {
  clients.add(ws);
  console.log('[WS] Client connected. Total clients:', clients.size);

  // Send current state on connect
  ws.send(JSON.stringify({ type: 'INIT_STATE', payload: syncState }));

  ws.on('message', (data) => {
    try {
      const message = JSON.parse(data.toString());
      console.log('[WS] Received:', message.type);

      if (message.type === 'SEND_MESSAGE') {
        syncState.messages.push(message.payload);
        broadcast({ type: 'NEW_MESSAGE', payload: message.payload });
      } else if (message.type === 'MARK_READ') {
        const { messageIds, readerId } = message.payload;
        syncState.messages.forEach(m => {
          if (messageIds.includes(m.id)) {
            m.status = 'read';
          }
        });
        broadcast({ type: 'MESSAGES_READ', payload: { messageIds, readerId } });
      } else if (message.type === 'TYPING') {
        syncState.typing[message.payload.userId] = message.payload.isTyping;
        broadcast({ type: 'TYPING_STATUS', payload: message.payload });
      } else if (message.type === 'CALL_REQUEST') {
        syncState.callRequests.push(message.payload);
        broadcast({ type: 'NEW_CALL_REQUEST', payload: message.payload });
      } else if (message.type === 'UPDATE_CALL_REQUEST') {
        const index = syncState.callRequests.findIndex(r => r.id === message.payload.id);
        if (index !== -1) {
          syncState.callRequests[index] = { ...syncState.callRequests[index], ...message.payload };
        }
        broadcast({ type: 'CALL_REQUEST_UPDATED', payload: message.payload });
      } else if (message.type === 'NEW_SESSION_LOG') {
        syncState.sessionLogs.push(message.payload);
        broadcast({ type: 'SESSION_LOG_ADDED', payload: message.payload });
      } else if (message.type === 'RTC_MEDIA_STATE') {
        broadcast({ type: 'RTC_MEDIA_STATE_UPDATED', payload: message.payload });
      } else if (message.type === 'RTC_PEER_JOINED') {
        const { roomId, userId } = message.payload;
        if (!syncState.activeRtcPeers[roomId]) {
          syncState.activeRtcPeers[roomId] = {};
        }
        syncState.activeRtcPeers[roomId][userId] = message.payload;
        console.log(`[WS] Peer joined RTC room ${roomId}: ${message.payload.userName} (${userId})`);
        broadcast({ type: 'RTC_PEER_JOINED', payload: message.payload });
      } else if (message.type === 'RTC_PEER_LEFT') {
        const { roomId, userId } = message.payload;
        if (syncState.activeRtcPeers[roomId]) {
          delete syncState.activeRtcPeers[roomId][userId];
        }
        console.log(`[WS] Peer left RTC room ${roomId}: ${message.payload.userName} (${userId})`);
        broadcast({ type: 'RTC_PEER_LEFT', payload: message.payload });
      }
    } catch (e) {
      console.error('[WS] Error processing message:', e.message);
    }
  });

  ws.on('close', () => {
    clients.delete(ws);
    console.log('[WS] Client disconnected. Remaining:', clients.size);
  });
});

function broadcast(data) {
  const json = JSON.stringify(data);
  for (const client of clients) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(json);
    }
  }
}

// 100ms Auth Token Generator Endpoint
app.get('/token', (req, res) => {
  const { userId, role, roomId } = req.query;

  if (!userId || !role) {
    return res.status(400).json({ error: 'userId and role parameters are required' });
  }

  const room = roomId || 'room_wtf_dev_default';
  const now = Math.floor(Date.now() / 1000);
  const exp = now + 24 * 3600; // Valid for 24 hours

  const payload = {
    access_key: HMS_APP_ACCESS_KEY,
    type: 'app',
    version: 2,
    role: role,
    room_id: room,
    user_id: userId,
    iat: now,
    nbf: now,
    exp: exp,
    jti: 'jwt_' + Math.random().toString(36).substring(2, 11)
  };

  try {
    const token = jwt.sign(payload, HMS_APP_SECRET, {
      algorithm: 'HS256',
      header: {
        typ: 'JWT',
        alg: 'HS256'
      }
    });

    console.log(`[TOKEN] Generated token for user=${userId}, role=${role}, room=${room}`);

    res.json({
      token,
      room_id: room,
      user_id: userId,
      role: role,
      expires_in: 86400
    });
  } catch (err) {
    console.error('[TOKEN] Error generating token:', err);
    res.status(500).json({ error: 'Failed to generate 100ms token' });
  }
});

// REST fallback APIs for local sync
app.get('/api/sync', (req, res) => {
  res.json(syncState);
});

app.post('/api/sync/broadcast', (req, res) => {
  const { type, payload } = req.body;
  broadcast({ type, payload });
  res.json({ success: true });
});

app.post('/api/sync/clear', (req, res) => {
  syncState.messages = [];
  syncState.callRequests = [];
  syncState.sessionLogs = [];
  syncState.typing = {};
  broadcast({ type: 'INIT_STATE', payload: syncState });
  console.log('[WS] Cleared all server sync state caches.');
  res.json({ success: true, message: 'All backend sync state caches cleared.' });
});

app.get('/', (req, res) => {
  res.json({
    status: 'online',
    service: 'WTF Gyms 100ms Token Server & Real-Time Relay',
    ws_clients: clients.size
  });
});

server.listen(PORT, '0.0.0.0', () => {
  const os = require('os');
  const interfaces = os.networkInterfaces();
  let lanIp = '172.31.34.71';
  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name] || []) {
      if (iface.family === 'IPv4' && !iface.internal) {
        lanIp = iface.address;
        break;
      }
    }
  }
  console.log(`🚀 Token Server & Real-Time Sync running on http://0.0.0.0:${PORT} (LAN: http://${lanIp}:${PORT})`);
});
