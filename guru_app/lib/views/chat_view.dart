import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

class GuruChatView extends StatefulWidget {
  final UserModel user;
  const GuruChatView({super.key, required this.user});

  @override
  State<GuruChatView> createState() => _GuruChatViewState();
}

class _GuruChatViewState extends State<GuruChatView> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<ChatCubit>().markAsRead(currentUserId: widget.user.id);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage({String? quickReplyText}) {
    final text = quickReplyText ?? _textController.text.trim();
    if (text.isEmpty) return;

    context.read<ChatCubit>().sendTyping(widget.user.id, false);

    context.read<ChatCubit>().sendMessage(
          chatId: 'chat_dk_aarav',
          senderId: widget.user.id,
          receiverId: widget.user.assignedTrainerId ?? 'trainer_aarav',
          text: text,
        );

    _textController.clear();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundImage: NetworkImage(
                'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=200',
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Aarav (Lead Trainer)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                BlocBuilder<ChatCubit, ChatState>(
                  builder: (context, state) {
                    final isTrainerTyping = state.typingUsers['trainer_aarav'] ?? false;
                    if (isTrainerTyping) {
                      return const Text(
                        'typing...',
                        style: TextStyle(fontSize: 12, color: AppColors.guruPrimary, fontWeight: FontWeight.w600),
                      );
                    }
                    return const Text('Online • Trainer', style: TextStyle(fontSize: 12, color: AppColors.textMuted));
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Camera Toolbar Icon with Badge for active calls
          BlocBuilder<CallCubit, CallState>(
            builder: (context, callState) {
              final activeApprovedReq = callState.callRequests.firstWhere(
                (r) => r.isApproved && r.memberId == widget.user.id,
                orElse: () => CallRequestModel(
                  id: '',
                  memberId: '',
                  trainerId: '',
                  requestedAt: DateTime.now(),
                  scheduledFor: DateTime.now(),
                  note: '',
                  status: '',
                ),
              );

              final hasActiveApproved = activeApprovedReq.id.isNotEmpty;

              return IconButton(
                icon: Badge(
                  isLabelVisible: hasActiveApproved,
                  child: const Icon(Icons.videocam_outlined, color: AppColors.guruPrimary),
                ),
                onPressed: () {
                  if (hasActiveApproved) {
                    launchRtcVideoCall(
                      context,
                      userId: widget.user.id,
                      userName: widget.user.name,
                      role: 'member',
                      peerName: 'Aarav (Lead Trainer)',
                      request: activeApprovedReq,
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No approved upcoming 100ms call yet.')),
                    );
                  }
                },
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Message List
          Expanded(
            child: BlocConsumer<ChatCubit, ChatState>(
              listener: (context, state) {
                _scrollToBottom();
              },
              builder: (context, state) {
                if (state.messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text(
                          'No messages yet. Start the conversation.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 15),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => _sendMessage(quickReplyText: 'Hi Coach 👋'),
                          icon: const Icon(Icons.waving_hand, size: 18),
                          label: const Text('Say hi'),
                        ),
                      ],
                    ),
                  );
                }

                final isTrainerTyping = state.typingUsers['trainer_aarav'] ?? false;

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(top: 12, bottom: 12),
                  itemCount: state.messages.length + (isTrainerTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == state.messages.length) {
                      return const TypingBubbleWidget(senderName: 'Aarav');
                    }
                    final message = state.messages[index];
                    final isMe = message.senderId == widget.user.id;
                    return ChatBubble(message: message, isMe: isMe);
                  },
                );
              },
            ),
          ),

          // Quick Reply Chips
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ChatService.quickReplies.map((reply) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    backgroundColor: AppColors.surfaceVariant,
                    label: Text(reply, style: const TextStyle(fontSize: 13)),
                    onPressed: () => _sendMessage(quickReplyText: reply),
                  ),
                );
              }).toList(),
            ),
          ),

          // Sticky Input Bar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, -1),
                )
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.image_outlined, color: AppColors.textSecondary),
                  onPressed: () {
                    // Send dummy attachment
                    context.read<ChatCubit>().sendMessage(
                          chatId: 'chat_dk_aarav',
                          senderId: widget.user.id,
                          receiverId: 'trainer_aarav',
                          text: 'Check out my macro meal prep! 🥗',
                          attachmentUrl: 'https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&q=80&w=400',
                        );
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    minLines: 1,
                    maxLines: 3,
                    onChanged: (val) {
                      context.read<ChatCubit>().sendTyping(widget.user.id, val.trim().isNotEmpty);
                    },
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.guruPrimary),
                  icon: const Icon(Icons.send, color: Colors.white, size: 20),
                  onPressed: () => _sendMessage(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
