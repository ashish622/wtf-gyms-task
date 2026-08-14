import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

class TrainerChatView extends StatefulWidget {
  final UserModel user;
  const TrainerChatView({super.key, required this.user});

  @override
  State<TrainerChatView> createState() => _TrainerChatViewState();
}

class _TrainerChatViewState extends State<TrainerChatView> {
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
          receiverId: 'member_dk',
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
                'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&q=80&w=200',
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('DK (Member)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                BlocBuilder<ChatCubit, ChatState>(
                  builder: (context, state) {
                    final isMemberTyping = state.typingUsers['member_dk'] ?? false;
                    if (isMemberTyping) {
                      return const Text(
                        'typing...',
                        style: TextStyle(fontSize: 12, color: AppColors.trainerPrimary, fontWeight: FontWeight.w600),
                      );
                    }
                    return const Text('Online • Member', style: TextStyle(fontSize: 12, color: AppColors.textMuted));
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          BlocBuilder<CallCubit, CallState>(
            builder: (context, callState) {
              final activeApprovedReq = callState.callRequests.firstWhere(
                (r) => r.isApproved && r.trainerId == widget.user.id,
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
                  child: const Icon(Icons.videocam_outlined, color: AppColors.trainerPrimary),
                ),
                onPressed: () {
                  if (hasActiveApproved) {
                    launchRtcVideoCall(
                      context,
                      userId: widget.user.id,
                      userName: widget.user.name,
                      role: 'trainer',
                      peerName: 'Member DK',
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
                          onPressed: () => _sendMessage(quickReplyText: 'Hi DK 👋 Ready for your session?'),
                          icon: const Icon(Icons.waving_hand, size: 18),
                          label: const Text('Say hi'),
                        ),
                      ],
                    ),
                  );
                }

                final isMemberTyping = state.typingUsers['member_dk'] ?? false;

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(top: 12, bottom: 12),
                  itemCount: state.messages.length + (isMemberTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == state.messages.length) {
                      return const TypingBubbleWidget(senderName: 'DK');
                    }
                    final message = state.messages[index];
                    final isMe = message.senderId == widget.user.id;
                    return ChatBubble(message: message, isMe: isMe);
                  },
                );
              },
            ),
          ),

          // Quick Replies
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                "Got it 👍",
                "Workout plan updated! 💪",
                "Call approved for 6:00 PM",
                "Keep crushing it 🔥",
              ].map((reply) {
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

          // Input Bar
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
                    context.read<ChatCubit>().sendMessage(
                          chatId: 'chat_dk_aarav',
                          senderId: widget.user.id,
                          receiverId: 'member_dk',
                          text: 'Here is your updated workout split chart 🏋️‍♂️',
                          attachmentUrl: 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?auto=format&fit=crop&q=80&w=400',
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
                      hintText: 'Reply to DK...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.trainerPrimary),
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
