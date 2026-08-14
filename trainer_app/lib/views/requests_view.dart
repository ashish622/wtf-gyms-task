import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

class TrainerRequestsView extends StatefulWidget {
  final UserModel user;
  const TrainerRequestsView({super.key, required this.user});

  @override
  State<TrainerRequestsView> createState() => _TrainerRequestsViewState();
}

class _TrainerRequestsViewState extends State<TrainerRequestsView> {
  final TextEditingController _declineReasonController = TextEditingController();

  @override
  void dispose() {
    _declineReasonController.dispose();
    super.dispose();
  }

  void _showDeclineModal(BuildContext context, CallRequestModel request) {
    _declineReasonController.text = 'Schedule conflict, please pick another slot.';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Decline Call Request',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Provide a reason to inform Member DK.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _declineReasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Decline Reason',
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      onPressed: () {
                        context.read<CallCubit>().declineRequest(
                              request,
                              _declineReasonController.text.trim(),
                            );
                        Navigator.pop(context);
                      },
                      child: const Text('Confirm Decline'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('100ms Call Requests'),
      ),
      body: BlocBuilder<CallCubit, CallState>(
        builder: (context, state) {
          if (state.callRequests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.video_call_outlined, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text(
                    'No pending requests.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.callRequests.length,
            itemBuilder: (context, index) {
              final req = state.callRequests[index];
              return _buildRequestTile(context, req);
            },
          );
        },
      ),
    );
  }

  Widget _buildRequestTile(BuildContext context, CallRequestModel req) {
    Color statusColor = AppColors.warning;
    if (req.isApproved) statusColor = AppColors.success;
    if (req.isDeclined) statusColor = AppColors.error;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundImage: NetworkImage(
                    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&q=80&w=200',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Member: DK',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        DateFormatter.formatFullDateTime(req.scheduledFor),
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    req.status.toUpperCase(),
                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text(
              'DK Note: "${req.note}"',
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            ),

            if (req.isPending) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      onPressed: () => _showDeclineModal(context, req),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                      onPressed: () {
                        context.read<CallCubit>().approveRequest(req);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Approved call! System message sent into chat.')),
                        );
                      },
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ],

            if (req.isApproved) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.trainerPrimary),
                  onPressed: () {
                    PreJoinDeviceCheckModal.show(
                      context,
                      userName: widget.user.name,
                      role: 'trainer',
                      onJoin: () {
                        context.read<CallCubit>().prepareAndJoinCall(
                              userId: widget.user.id,
                              role: 'trainer',
                              request: req,
                            );
                      },
                    );
                  },
                  icon: const Icon(Icons.videocam, size: 18),
                  label: const Text('Join 100ms Call'),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
