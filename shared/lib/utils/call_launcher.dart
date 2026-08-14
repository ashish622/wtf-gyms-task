import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/call_request_model.dart';
import '../cubits/call_cubit.dart';
import '../cubits/session_log_cubit.dart';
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
}) {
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
