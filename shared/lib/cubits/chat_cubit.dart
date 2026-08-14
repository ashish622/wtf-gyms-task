import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../services/sync_service.dart';

class ChatState extends Equatable {
  final List<MessageModel> messages;
  final Map<String, bool> typingUsers;
  final bool isLoading;
  final String? error;

  const ChatState({
    required this.messages,
    required this.typingUsers,
    this.isLoading = false,
    this.error,
  });

  factory ChatState.initial() {
    return const ChatState(
      messages: [],
      typingUsers: {},
      isLoading: false,
    );
  }

  ChatState copyWith({
    List<MessageModel>? messages,
    Map<String, bool>? typingUsers,
    bool? isLoading,
    String? error,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      typingUsers: typingUsers ?? this.typingUsers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  @override
  List<Object?> get props => [messages, typingUsers, isLoading, error];
}

class ChatCubit extends Cubit<ChatState> {
  final ChatService _chatService = ChatService();
  final SyncService _syncService = SyncService();
  StreamSubscription? _messageSub;
  StreamSubscription? _typingSub;
  Timer? _typingTimer;

  ChatCubit() : super(ChatState.initial());

  void init() {
    _syncService.seedInitialData();
    emit(state.copyWith(messages: _chatService.messages));

    _messageSub = _chatService.messageStream.listen((msgList) {
      emit(state.copyWith(messages: msgList));
    });

    _typingSub = _chatService.typingStream.listen((typingMap) {
      emit(state.copyWith(typingUsers: typingMap));
    });
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String text,
    String? attachmentUrl,
  }) async {
    try {
      _typingTimer?.cancel();
      sendTyping(senderId, false);

      await _chatService.sendMessage(
        chatId: chatId,
        senderId: senderId,
        receiverId: receiverId,
        text: text,
        attachmentUrl: attachmentUrl,
      );
    } catch (e) {
      emit(state.copyWith(error: 'Failed to send message: ${e.toString()}'));
    }
  }

  void markAsRead({required String currentUserId}) {
    final unreadIds = state.messages
        .where((m) => m.receiverId == currentUserId && !m.isRead)
        .map((m) => m.id)
        .toList();
    if (unreadIds.isNotEmpty) {
      _chatService.markAsRead(messageIds: unreadIds, readerId: currentUserId);
    }
  }

  void sendTyping(String userId, bool isTyping) {
    _typingTimer?.cancel();
    _chatService.sendTyping(userId, isTyping);

    if (isTyping) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        _chatService.sendTyping(userId, false);
      });
    }
  }

  @override
  Future<void> close() {
    _typingTimer?.cancel();
    _messageSub?.cancel();
    _typingSub?.cancel();
    return super.close();
  }
}
