import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';
import 'chat_view.dart';
import 'schedule_call_view.dart';

class GuruHomeView extends StatelessWidget {
  final UserModel user;
  const GuruHomeView({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('WTF Guru Dashboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            RoleBadge(role: user.role, name: user.name),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt, size: 20),
            tooltip: 'Reset Onboarding (Testing)',
            onPressed: () {
              context.read<AuthCubit>().resetOnboarding(isTrainerApp: false);
            },
          ),
        ],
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
          // If in active RTC room, display full 100ms room view!
          if (callState.inCall && callState.activeRoomMeta != null) {
            return RtcVideoRoomScreen(
              roomId: callState.activeRoomMeta!.hmsRoomId,
              userName: user.name,
              role: 'member',
              peerName: 'Aarav (Lead Trainer)',
              onCallEnded: (startedAt, endedAt) {
                context.read<CallCubit>().endCall();

                // Auto write session log
                context.read<SessionLogCubit>().addCompletedLog(
                      memberId: user.id,
                      trainerId: user.assignedTrainerId ?? 'trainer_aarav',
                      startedAt: startedAt,
                      endedAt: endedAt,
                    );

                // Show rating sheet
                RatingBottomSheet.show(
                  context,
                  isTrainer: false,
                  onSubmit: (rating, notes) {
                    final logs = context.read<SessionLogCubit>().state.logs;
                    if (logs.isNotEmpty) {
                      context.read<SessionLogCubit>().submitMemberRating(
                            logId: logs.first.id,
                            rating: rating,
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
                    // Member Header Card
                    _buildMemberProfileCard(),
                    const SizedBox(height: 24),

                    const Text(
                      'Core Modules',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),

                    // Card 1: Chat with Trainer
                    _buildModuleCard(
                      context: context,
                      title: 'Chat with Trainer',
                      subtitle: 'Direct 1-on-1 messaging & quick replies',
                      icon: Icons.chat_bubble,
                      color: AppColors.guruPrimary,
                      badgeWidget: BlocBuilder<ChatCubit, ChatState>(
                        builder: (context, chatState) {
                          final unreadCount = chatState.messages
                              .where((m) => m.receiverId == user.id && !m.isRead)
                              .length;
                          if (unreadCount == 0) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.trainerPrimary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$unreadCount new',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          );
                        },
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => GuruChatView(user: user)),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Card 2: Schedule Call (100ms)
                    _buildModuleCard(
                      context: context,
                      title: 'Schedule Call',
                      subtitle: 'Book 100ms HD video sessions with Aarav',
                      icon: Icons.video_call,
                      color: AppColors.info,
                      badgeWidget: BlocBuilder<CallCubit, CallState>(
                        builder: (context, state) {
                          final pendingCount = state.callRequests.where((r) => r.isPending && r.memberId == user.id).length;
                          final approvedCount = state.callRequests.where((r) => r.isApproved && r.memberId == user.id).length;
                          if (approvedCount > 0) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('Call Approved', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            );
                          }
                          if (pendingCount > 0) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.warning,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('Pending', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ScheduleCallView(user: user)),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Card 3: My Sessions
                    _buildModuleCard(
                      context: context,
                      title: 'My Sessions',
                      subtitle: 'Review session logs, ratings & trainer notes',
                      icon: Icons.history_edu,
                      color: Colors.purple,
                      badgeWidget: BlocBuilder<SessionLogCubit, SessionLogState>(
                        builder: (context, logState) {
                          return Text(
                            '${logState.logs.length} logged',
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.bold),
                          );
                        },
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => SessionLogsView(user: user)),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // Floating DevPanel Button
              const DevPanelFab(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMemberProfileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.guruPrimary, Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.guruPrimary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundImage: NetworkImage(
              user.avatarUrl ?? 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&q=80&w=200',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Member: ${user.name}',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Assigned Trainer: Aarav (Lead)',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Widget badgeWidget,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const Spacer(),
                        badgeWidget,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
