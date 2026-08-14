import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/message_model.dart';
import '../models/call_request_model.dart';
import '../models/session_log_model.dart';
import '../utils/dev_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  WebSocketChannel? _channel;
  bool _isConnected = false;

  final _messageStreamController = StreamController<List<MessageModel>>.broadcast();
  final _callRequestStreamController = StreamController<List<CallRequestModel>>.broadcast();
  final _sessionLogStreamController = StreamController<List<SessionLogModel>>.broadcast();
  final _typingStreamController = StreamController<Map<String, bool>>.broadcast();
  final _rtcMediaStreamController = StreamController<Map<String, Map<String, bool>>>.broadcast();
  final _rtcPeerEventStreamController = StreamController<Map<String, dynamic>>.broadcast();

  List<MessageModel> _messages = [];
  List<CallRequestModel> _callRequests = [];
  List<SessionLogModel> _sessionLogs = [];
  final Map<String, bool> _typingUsers = {};
  final Map<String, Map<String, bool>> _rtcMediaStates = {};
  final Map<String, Map<String, dynamic>> _activeRtcPeersByRoom = {};

  bool isPeerActiveInRoom(String roomId, String peerId) {
    final roomPeers = _activeRtcPeersByRoom[roomId];
    if (roomPeers == null) return false;
    return roomPeers.containsKey(peerId);
  }

  bool isPeerActiveAnywhere(String peerId) {
    for (final roomPeers in _activeRtcPeersByRoom.values) {
      if (roomPeers.containsKey(peerId)) return true;
    }
    return false;
  }

  Stream<List<MessageModel>> get messageStream => _messageStreamController.stream;
  Stream<List<CallRequestModel>> get callRequestStream => _callRequestStreamController.stream;
  Stream<List<SessionLogModel>> get sessionLogStream => _sessionLogStreamController.stream;
  Stream<Map<String, bool>> get typingStream => _typingStreamController.stream;
  Stream<Map<String, Map<String, bool>>> get rtcMediaStream => _rtcMediaStreamController.stream;
  Stream<Map<String, dynamic>> get rtcPeerEventStream => _rtcPeerEventStreamController.stream;

  List<MessageModel> get messages => List.unmodifiable(_messages);
  List<CallRequestModel> get callRequests => List.unmodifiable(_callRequests);
  List<SessionLogModel> get sessionLogs => List.unmodifiable(_sessionLogs);

  String? _customHost;

  String get serverHost => _customHost ?? _defaultHost;

  String get _defaultHost {
    // Current Mac LAN IP for real physical iOS & Android devices, desktop, and web on local network
    return '172.31.34.71';
  }

  void setCustomHost(String host) {
    if (host.trim().isNotEmpty) {
      _customHost = host.trim();
      DevLogger.auth('Updated server host to: $_customHost');
      _connectWebSocket();
    }
  }

  String get baseUrl => 'http://$serverHost:3000';
  String get wsUrl => 'ws://$serverHost:3000';

  Future<void> init() async {
    await _loadFromLocalCache();
    _connectWebSocket();
  }

  void _connectWebSocket() {
    try {
      final uri = Uri.parse(wsUrl);
      _channel = WebSocketChannel.connect(uri);
      _isConnected = true;
      DevLogger.auth('Connected to real-time local sync relay at $wsUrl');

      _channel!.stream.listen(
        (data) {
          _handleServerMessage(data.toString());
        },
        onError: (err) {
          _isConnected = false;
          DevLogger.auth('WebSocket error: $err');
          _scheduleReconnect();
        },
        onDone: () {
          _isConnected = false;
          DevLogger.auth('WebSocket connection closed');
          _scheduleReconnect();
        },
      );
    } catch (e) {
      _isConnected = false;
      DevLogger.auth('Failed to connect WebSocket: $e');
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    Timer(const Duration(seconds: 3), () {
      if (!_isConnected) {
        _connectWebSocket();
      }
    });
  }

  void _handleServerMessage(String rawData) {
    try {
      final data = jsonDecode(rawData) as Map<String, dynamic>;
      final type = data['type'] as String?;
      final payload = data['payload'];

      if (type == 'INIT_STATE' && payload != null) {
        if (payload['messages'] != null) {
          final list = (payload['messages'] as List).map((e) => MessageModel.fromJson(e)).toList();
          if (list.isNotEmpty) {
            _messages = list;
            _notifyMessages();
          }
        }
        if (payload['callRequests'] != null) {
          final list = (payload['callRequests'] as List).map((e) => CallRequestModel.fromJson(e)).toList();
          if (list.isNotEmpty) {
            _callRequests = list;
            _notifyCallRequests();
          }
        }
        if (payload['sessionLogs'] != null) {
          final list = (payload['sessionLogs'] as List).map((e) => SessionLogModel.fromJson(e)).toList();
          if (list.isNotEmpty) {
            _sessionLogs = list;
            _notifySessionLogs();
          }
        }
        if (payload['activeRtcPeers'] != null) {
          final peersMap = payload['activeRtcPeers'] as Map<String, dynamic>;
          peersMap.forEach((roomId, roomPeersData) {
            if (roomPeersData is Map) {
              _activeRtcPeersByRoom[roomId] = Map<String, dynamic>.from(roomPeersData);
            }
          });
        }
      } else if (type == 'NEW_MESSAGE' && payload != null) {
        final msg = MessageModel.fromJson(payload);
        final index = _messages.indexWhere((m) => m.id == msg.id);
        if (index != -1) {
          _messages[index] = msg;
        } else {
          _messages.add(msg);
        }
        // Auto-clear typing indicator for sender upon message delivery
        _typingUsers[msg.senderId] = false;
        _typingStreamController.add(Map.unmodifiable(_typingUsers));
        DevLogger.chat('Received message from ${msg.senderId}: "${msg.text}"');
        _notifyMessages();
      } else if (type == 'MESSAGES_READ' && payload != null) {
        final List messageIds = payload['messageIds'] ?? [];
        bool changed = false;
        for (var i = 0; i < _messages.length; i++) {
          if (messageIds.contains(_messages[i].id)) {
            _messages[i] = _messages[i].copyWith(status: 'read');
            changed = true;
          }
        }
        if (changed) {
          DevLogger.chat('Marked messages read: $messageIds');
          _notifyMessages();
        }
      } else if (type == 'TYPING_STATUS' && payload != null) {
        final userId = payload['userId'] as String;
        final isTyping = payload['isTyping'] as bool;
        _typingUsers[userId] = isTyping;
        _typingStreamController.add(Map.unmodifiable(_typingUsers));
      } else if (type == 'NEW_CALL_REQUEST' && payload != null) {
        final req = CallRequestModel.fromJson(payload);
        final index = _callRequests.indexWhere((r) => r.id == req.id);
        if (index != -1) {
          _callRequests[index] = req;
        } else {
          _callRequests.add(req);
        }
        DevLogger.schedule('New call request added: ${req.id}');
        _notifyCallRequests();
      } else if (type == 'CALL_REQUEST_UPDATED' && payload != null) {
        final req = CallRequestModel.fromJson(payload);
        final index = _callRequests.indexWhere((r) => r.id == req.id);
        if (index != -1) {
          _callRequests[index] = req;
        } else {
          _callRequests.add(req);
        }
        DevLogger.schedule('Call request updated: ${req.id} (${req.status})');
        _notifyCallRequests();
      } else if (type == 'SESSION_LOG_ADDED' && payload != null) {
        final log = SessionLogModel.fromJson(payload);
        final index = _sessionLogs.indexWhere((l) => l.id == log.id);
        if (index != -1) {
          _sessionLogs[index] = log;
        } else {
          _sessionLogs.add(log);
        }
        DevLogger.rtc('Session log added: ${log.id} (${log.durationSec}s)');
        _notifySessionLogs();
      } else if (type == 'RTC_MEDIA_STATE_UPDATED' && payload != null) {
        final userId = payload['userId'] as String;
        final isMuted = payload['isMuted'] as bool;
        final isVideoOff = payload['isVideoOff'] as bool;
        _rtcMediaStates[userId] = {'isMuted': isMuted, 'isVideoOff': isVideoOff};
        _rtcMediaStreamController.add(Map.unmodifiable(_rtcMediaStates));
        DevLogger.rtc('Peer media state updated for $userId: muted=$isMuted, videoOff=$isVideoOff');
      } else if ((type == 'RTC_PEER_JOINED' || type == 'RTC_PEER_LEFT') && payload != null) {
        final roomId = payload['roomId'] as String?;
        final userId = payload['userId'] as String?;
        if (roomId != null && userId != null) {
          if (type == 'RTC_PEER_JOINED') {
            _activeRtcPeersByRoom.putIfAbsent(roomId, () => {})[userId] = payload;
          } else {
            _activeRtcPeersByRoom[roomId]?.remove(userId);
          }
        }
        _rtcPeerEventStreamController.add({
          'event': type,
          'payload': payload,
        });
        DevLogger.rtc('RTC Peer Event ($type): ${payload['userName']} (${payload['userId']})');
      }
    } catch (e) {
      DevLogger.auth('Error handling server WS message', error: e.toString());
    }
  }

  void sendRtcMediaState({required String userId, required bool isMuted, required bool isVideoOff}) {
    _rtcMediaStates[userId] = {'isMuted': isMuted, 'isVideoOff': isVideoOff};
    _rtcMediaStreamController.add(Map.unmodifiable(_rtcMediaStates));
    _sendWs('RTC_MEDIA_STATE', {'userId': userId, 'isMuted': isMuted, 'isVideoOff': isVideoOff});
  }

  void sendRtcPeerJoined({
    required String userId,
    required String userName,
    required String role,
    required String roomId,
  }) {
    _sendWs('RTC_PEER_JOINED', {
      'userId': userId,
      'userName': userName,
      'role': role,
      'roomId': roomId,
    });
  }

  void sendRtcPeerLeft({
    required String userId,
    required String userName,
    required String role,
    required String roomId,
  }) {
    _sendWs('RTC_PEER_LEFT', {
      'userId': userId,
      'userName': userName,
      'role': role,
      'roomId': roomId,
    });
  }

  void _sendWs(String type, Map<String, dynamic> payload) {
    final data = jsonEncode({'type': type, 'payload': payload});
    if (_isConnected && _channel != null) {
      _channel!.sink.add(data);
    } else {
      // Send via HTTP REST fallback if WS disconnected
      _sendHttpFallback(type, payload);
    }
  }

  Future<void> _sendHttpFallback(String type, Map<String, dynamic> payload) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/api/sync/broadcast'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'type': type, 'payload': payload}),
      );
    } catch (e) {
      DevLogger.auth('HTTP broadcast fallback error', error: e.toString());
    }
  }

  // Messaging operations
  Future<void> sendMessage(MessageModel message) async {
    final index = _messages.indexWhere((m) => m.id == message.id);
    if (index != -1) {
      _messages[index] = message;
    } else {
      _messages.add(message);
    }
    _notifyMessages();
    _sendWs('SEND_MESSAGE', message.toJson());
  }

  Future<void> markMessagesAsRead(List<String> messageIds, String readerId) async {
    bool changed = false;
    for (var i = 0; i < _messages.length; i++) {
      if (messageIds.contains(_messages[i].id) && _messages[i].status != 'read') {
        _messages[i] = _messages[i].copyWith(status: 'read');
        changed = true;
      }
    }
    if (changed) {
      _notifyMessages();
      _sendWs('MARK_READ', {'messageIds': messageIds, 'readerId': readerId});
    }
  }

  void sendTypingStatus(String userId, bool isTyping) {
    _typingUsers[userId] = isTyping;
    _typingStreamController.add(Map.unmodifiable(_typingUsers));
    _sendWs('TYPING', {'userId': userId, 'isTyping': isTyping});
  }

  // Call request operations
  Future<void> addCallRequest(CallRequestModel request) async {
    _callRequests.add(request);
    _notifyCallRequests();
    _sendWs('CALL_REQUEST', request.toJson());
  }

  Future<void> updateCallRequest(CallRequestModel request) async {
    final index = _callRequests.indexWhere((r) => r.id == request.id);
    if (index != -1) {
      _callRequests[index] = request;
    } else {
      _callRequests.add(request);
    }
    _notifyCallRequests();
    _sendWs('UPDATE_CALL_REQUEST', request.toJson());
  }

  // Session Log operations
  Future<void> addSessionLog(SessionLogModel log) async {
    final index = _sessionLogs.indexWhere((l) => l.id == log.id);
    if (index != -1) {
      _sessionLogs[index] = log;
    } else {
      _sessionLogs.add(log);
    }
    _notifySessionLogs();
    _sendWs('NEW_SESSION_LOG', log.toJson());
  }

  // Helper notification & persistence methods
  void _notifyMessages() {
    _messageStreamController.add(List.unmodifiable(_messages));
    _saveToLocalCache('cached_messages', _messages.map((m) => m.toJson()).toList());
  }

  void _notifyCallRequests() {
    _callRequestStreamController.add(List.unmodifiable(_callRequests));
    _saveToLocalCache('cached_call_requests', _callRequests.map((r) => r.toJson()).toList());
  }

  void _notifySessionLogs() {
    _sessionLogStreamController.add(List.unmodifiable(_sessionLogs));
    _saveToLocalCache('cached_session_logs', _sessionLogs.map((l) => l.toJson()).toList());
  }

  Future<void> _saveToLocalCache(String key, List<Map<String, dynamic>> jsonList) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(jsonList));
    } catch (_) {}
  }

  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final msgStr = prefs.getString('cached_messages');
      if (msgStr != null) {
        final list = jsonDecode(msgStr) as List;
        _messages = list.map((e) => MessageModel.fromJson(e)).toList();
        _notifyMessages();
      }
      final reqStr = prefs.getString('cached_call_requests');
      if (reqStr != null) {
        final list = jsonDecode(reqStr) as List;
        _callRequests = list.map((e) => CallRequestModel.fromJson(e)).toList();
        _notifyCallRequests();
      }
      final logStr = prefs.getString('cached_session_logs');
      if (logStr != null) {
        final list = jsonDecode(logStr) as List;
        _sessionLogs = list.map((e) => SessionLogModel.fromJson(e)).toList();
        _notifySessionLogs();
      }
    } catch (_) {}
  }

  Future<void> clearAllCaches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}

    _messages.clear();
    _callRequests.clear();
    _sessionLogs.clear();
    _typingUsers.clear();

    _messageStreamController.add([]);
    _callRequestStreamController.add([]);
    _sessionLogStreamController.add([]);
    _typingStreamController.add({});

    try {
      await http.post(Uri.parse('$baseUrl/api/sync/clear'));
      DevLogger.auth('Cleared all local device and backend server sync state caches.');
    } catch (e) {
      DevLogger.auth('Cleared local device caches.');
    }
  }

  // Seed default data for test personas
  void seedInitialData() {
    if (_messages.isEmpty) {
      _messages = [
        MessageModel(
          id: 'msg_seed_1',
          chatId: 'chat_dk_aarav',
          senderId: 'trainer_aarav',
          receiverId: 'member_dk',
          text: 'Welcome to WTF Gyms, DK! Let me know if you need any macro tweaks today.',
          createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
          status: 'read',
        ),
      ];
      _notifyMessages();
    }
  }
}
