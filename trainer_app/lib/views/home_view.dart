import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';
import 'members_view.dart';
import 'chat_view.dart';
import 'requests_view.dart';

class TrainerHomeView extends StatelessWidget {
  final UserModel user;
  const TrainerHomeView({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('WTF Trainer Dashboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            RoleBadge(role: user.role, name: user.name),
          ],
        ),
      ),
      body: BlocConsumer<CallCubit, CallState>(
        listener: (context, state) {
          if (state.error != null && state.error!.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error!), backgroundColor: AppColors.error),
            );
            context.read<CallCubit>().clearError();
          }
        },
        builder: (context, callState) {
          if (callState.inCall && callState.activeRoomMeta != null) {
            return RtcVideoRoomScreen(
              roomId: callState.activeRoomMeta!.hmsRoomId,
              userName: user.name,
              role: 'trainer',
              peerName: 'Member DK',
              onCallEnded: (startedAt, endedAt) {
                context.read<CallCubit>().endCall();

                // Auto write session log
                context.read<SessionLogCubit>().addCompletedLog(
                      memberId: 'member_dk',
                      trainerId: user.id,
                      startedAt: startedAt,
                      endedAt: endedAt,
                    );

                // Show trainer post-call sheet
                RatingBottomSheet.show(
                  context,
                  isTrainer: true,
                  onSubmit: (rating, notes) {
                    final logs = context.read<SessionLogCubit>().state.logs;
                    if (logs.isNotEmpty) {
                      context.read<SessionLogCubit>().submitTrainerNotes(
                            logId: logs.first.id,
                            notes: notes,
                          );
                    }
                  },
                );
              },
            );
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Trainer Banner Card
                    _buildTrainerBannerCard(),
                    const SizedBox(height: 24),

                    const Text(
                      'Management Modules',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),

                    // Grid of 4 Tiles (Members, Chats, Requests, Sessions)
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        // Tile 1: Members
                        _buildTile(
                          context: context,
                          title: 'Members',
                          subtitle: '2 Active',
                          icon: Icons.people_alt,
                          color: Colors.blue,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TrainerMembersView(user: user)),
                            );
                          },
                        ),

                        // Tile 2: Chats
                        _buildTile(
                          context: context,
                          title: 'Chats',
                          subtitle: 'Member Messages',
                          icon: Icons.chat,
                          color: AppColors.trainerPrimary,
                          badgeWidget: BlocBuilder<ChatCubit, ChatState>(
                            builder: (context, chatState) {
                              final unreadCount = chatState.messages
                                  .where((m) => m.receiverId == user.id && !m.isRead)
                                  .length;
                              if (unreadCount == 0) return const SizedBox.shrink();
                              return Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.trainerPrimary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '$unreadCount',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              );
                            },
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TrainerChatView(user: user)),
                            );
                          },
                        ),

                        // Tile 3: Requests
                        _buildTile(
                          context: context,
                          title: 'Requests',
                          subtitle: 'Call Approvals',
                          icon: Icons.video_call,
                          color: AppColors.warning,
                          badgeWidget: BlocBuilder<CallCubit, CallState>(
                            builder: (context, callState) {
                              final pendingCount = callState.callRequests.where((r) => r.isPending).length;
                              if (pendingCount == 0) return const SizedBox.shrink();
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.warning,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$pendingCount new',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              );
                            },
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TrainerRequestsView(user: user)),
                            );
                          },
                        ),

                        // Tile 4: Sessions
                        _buildTile(
                          context: context,
                          title: 'Sessions',
                          subtitle: 'Logs & Ratings',
                          icon: Icons.history_edu,
                          color: Colors.purple,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => SessionLogsView(user: user)),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const DevPanelFab(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTrainerBannerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.trainerPrimary, Color(0xFFB91C1C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.trainerPrimary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundImage: NetworkImage(user.avatarUrl!),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lead Trainer: ${user.name}',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                const Text(
                  'WTF Gyms Lead Personal Trainer',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    Widget? badgeWidget,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const Spacer(),
                  ?badgeWidget,
                ],
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
