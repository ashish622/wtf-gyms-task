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

/// Finds the nearest approved session relative to [now].
///
/// Rules:
/// - Session must be approved (`request.isApproved`).
/// - If scheduled in the past, it must NOT be older than 30 minutes (`now.difference(req.scheduledFor).inMinutes <= 30`).
/// - Among all eligible sessions, the one with the smallest absolute time difference to [now] is returned.
CallRequestModel? findNearestApprovedSession(List<CallRequestModel> requests, {DateTime? now}) {
  final currentTime = now ?? DateTime.now();

  final eligible = requests.where((req) {
    if (!req.isApproved) return false;
    if (req.scheduledFor.isAfter(currentTime)) {
      return true;
    } else {
      final passedMinutes = currentTime.difference(req.scheduledFor).inMinutes;
      return passedMinutes <= 30;
    }
  }).toList();

  if (eligible.isEmpty) return null;

  eligible.sort((a, b) {
    final diffA = (a.scheduledFor.difference(currentTime).inSeconds).abs();
    final diffB = (b.scheduledFor.difference(currentTime).inSeconds).abs();
    return diffA.compareTo(diffB);
  });

  return eligible.first;
}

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

  // Find nearest approved session if multiple exist
  final allRequests = context.read<CallCubit>().state.callRequests;
  final nearestApproved = findNearestApprovedSession(allRequests, now: now);
  final targetRequest = nearestApproved ?? request;

  // 1. Pending Request Warning
  if (targetRequest.isPending) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Call requested. Waiting for trainer approval.'),
        backgroundColor: AppColors.warning,
      ),
    );
    return;
  }

  // 2. Declined Request Warning
  if (targetRequest.isDeclined) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Call request declined. Reason: ${targetRequest.declineReason ?? "Not specified"}'),
        backgroundColor: AppColors.error,
      ),
    );
    return;
  }

  // 3. Time Window Check (30 mins past grace period & 10 mins pre-join)
  final isWithin30MinsPast = now.isAfter(targetRequest.scheduledFor) &&
      now.difference(targetRequest.scheduledFor).inMinutes <= 30;
  final isWithin10MinsBefore = now.isBefore(targetRequest.scheduledFor) &&
      targetRequest.scheduledFor.difference(now).inMinutes <= 10;
  final isWithinWindow = isWithin30MinsPast || isWithin10MinsBefore;

  if (!isWithinWindow && !bypassTimeCheck) {
    final formattedTime = DateFormatter.formatFullDateTime(targetRequest.scheduledFor);
    final isExpired = now.isAfter(targetRequest.scheduledFor) &&
        now.difference(targetRequest.scheduledFor).inMinutes > 30;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(isExpired ? Icons.history_toggle_off : Icons.schedule,
                color: isExpired ? AppColors.error : AppColors.warning),
            const SizedBox(width: 8),
            Text(isExpired ? 'Session Expired' : 'Upcoming Scheduled Call'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Call scheduled for $formattedTime.',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Text(
              isExpired
                  ? 'This scheduled session passed more than 30 minutes ago. You can still join using Test Mode below.'
                  : 'The 100ms video call room automatically activates 10 minutes before your scheduled slot time.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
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
                request: targetRequest,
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
        request: targetRequest,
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
                  memberId: targetRequest.memberId,
                  trainerId: targetRequest.trainerId,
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
