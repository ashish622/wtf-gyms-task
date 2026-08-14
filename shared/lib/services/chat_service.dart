import 'dart:async';

import 'package:uuid/uuid.dart';
import '../models/message_model.dart';
import '../utils/dev_logger.dart';
import 'sync_service.dart';

class ChatService {
  final SyncService _syncService = SyncService();
  final Uuid _uuid = const Uuid();

  Stream<List<MessageModel>> get messageStream => _syncService.messageStream;
  Stream<Map<String, bool>> get typingStream => _syncService.typingStream;

  List<MessageModel> get messages => _syncService.messages;

  static const List<String> quickReplies = [
    "Got it 👍",
    "Can we talk at 6?",
    "Share plan?",
    "Thanks Coach! 🔥",
  ];

  Future<MessageModel> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String text,
    String? attachmentUrl,
  }) async {
    final message = MessageModel(
      id: 'msg_${_uuid.v4().substring(0, 8)}',
      chatId: chatId,
      senderId: senderId,
      receiverId: receiverId,
      text: text,
      createdAt: DateTime.now(),
      status: 'sent',
      attachmentUrl: attachmentUrl,
    );

    DevLogger.chat('Sending message from $senderId: "$text"');
    await _syncService.sendMessage(message);

    // Simulate peer typing indicator after sending
    _simulatePeerTyping(receiverId);

    return message;
  }

  void markAsRead({required List<String> messageIds, required String readerId}) {
    if (messageIds.isEmpty) return;
    _syncService.markMessagesAsRead(messageIds, readerId);
  }

  void sendTyping(String userId, bool isTyping) {
    _syncService.sendTypingStatus(userId, isTyping);
  }

  void _simulatePeerTyping(String peerId) {
    Timer(const Duration(milliseconds: 400), () {
      _syncService.sendTypingStatus(peerId, true);
    });
    Timer(const Duration(milliseconds: 1200), () {
      _syncService.sendTypingStatus(peerId, false);
    });
  }
}
