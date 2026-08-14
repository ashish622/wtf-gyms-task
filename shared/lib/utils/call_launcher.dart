import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/call_request_model.dart';
import '../cubits/call_cubit.dart';
import '../cubits/session_log_cubit.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../widgets/pre_join_modal.dart';
import '../widgets/rtc_video_grid.dart';
import '../widgets/rating_bottom_sheet.dart';

void launchRtcVideoCall(
  BuildContext context, {
  required String userId,
  required String userName,
  required String role,
  required String peerName,
  required CallRequestModel request,
  bool bypassTimeCheck = false,
}) {
  final now = DateTime.now();

  // 1. Pending Request Warning
  if (request.isPending) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Call requested. Waiting for trainer approval.'),
        backgroundColor: AppColors.warning,
      ),
    );
    return;
  }

  // 2. Declined Request Warning
  if (request.isDeclined) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Call request declined. Reason: ${request.declineReason ?? "Not specified"}'),
        backgroundColor: AppColors.error,
      ),
    );
    return;
  }

  // 3. Time Window Check (10 mins before until 2 hours after scheduled time)
  final windowStart = request.scheduledFor.subtract(const Duration(minutes: 10));
  final windowEnd = request.scheduledFor.add(const Duration(hours: 2));
  final isWithinWindow = now.isAfter(windowStart) && now.isBefore(windowEnd);

  if (!isWithinWindow && !bypassTimeCheck) {
    final formattedTime = DateFormatter.formatFullDateTime(request.scheduledFor);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.schedule, color: AppColors.warning),
            SizedBox(width: 8),
            Text('Upcoming Scheduled Call'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Call approved for $formattedTime.',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            const Text(
              'The 100ms video call room automatically activates 10 minutes before your scheduled slot time.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK, Wait for Slot'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.info),
            onPressed: () {
              Navigator.pop(dialogContext);
              launchRtcVideoCall(
                context,
                userId: userId,
                userName: userName,
                role: role,
                peerName: peerName,
                request: request,
                bypassTimeCheck: true,
              );
            },
            icon: const Icon(Icons.flash_on, size: 16),
            label: const Text('Join Now (Test Mode)'),
          ),
        ],
      ),
    );
    return;
  }

  // 4. Open Pre-Join Device Check modal & launch 100ms Room
  PreJoinDeviceCheckModal.show(
    context,
    userName: userName,
    role: role,
    onJoin: () async {
      final callCubit = context.read<CallCubit>();
      final sessionLogCubit = context.read<SessionLogCubit>();

      await callCubit.prepareAndJoinCall(
        userId: userId,
        role: role,
        request: request,
      );

      if (context.mounted && callCubit.state.inCall && callCubit.state.activeRoomMeta != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (roomContext) => RtcVideoRoomScreen(
              roomId: callCubit.state.activeRoomMeta!.hmsRoomId,
              authToken: callCubit.state.activeToken,
              userName: userName,
              role: role,
              peerName: peerName,
              onCallEnded: (startedAt, endedAt) async {
                Navigator.pop(roomContext);
                callCubit.endCall();

                // Save session log automatically
                final log = await sessionLogCubit.addCompletedLog(
                  memberId: request.memberId,
                  trainerId: request.trainerId,
                  startedAt: startedAt,
                  endedAt: endedAt,
                );

                // Show post-call rating / notes sheet
                if (context.mounted) {
                  RatingBottomSheet.show(
                    context,
                    isTrainer: role == 'trainer',
                    onSubmit: (rating, notes) {
                      if (role == 'trainer') {
                        sessionLogCubit.submitTrainerNotes(
                          logId: log.id,
                          notes: notes,
                        );
                      } else {
                        sessionLogCubit.submitMemberRating(
                          logId: log.id,
                          rating: rating,
                          notes: notes,
                        );
                      }
                    },
                  );
                }
              },
            ),
          ),
        );
      }
    },
  );
}
