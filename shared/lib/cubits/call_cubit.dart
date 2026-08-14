import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/call_request_model.dart';
import '../models/room_meta_model.dart';
import '../services/call_service.dart';

class CallState extends Equatable {
  final List<CallRequestModel> callRequests;
  final RoomMetaModel? activeRoomMeta;
  final String? activeToken;
  final bool isJoining;
  final bool inCall;
  final String? error;

  const CallState({
    required this.callRequests,
    this.activeRoomMeta,
    this.activeToken,
    this.isJoining = false,
    this.inCall = false,
    this.error,
  });

  factory CallState.initial() {
    return const CallState(
      callRequests: [],
      activeRoomMeta: null,
      activeToken: null,
      isJoining: false,
      inCall: false,
    );
  }

  CallState copyWith({
    List<CallRequestModel>? callRequests,
    RoomMetaModel? activeRoomMeta,
    String? activeToken,
    bool? isJoining,
    bool? inCall,
    String? error,
  }) {
    return CallState(
      callRequests: callRequests ?? this.callRequests,
      activeRoomMeta: activeRoomMeta ?? this.activeRoomMeta,
      activeToken: activeToken ?? this.activeToken,
      isJoining: isJoining ?? this.isJoining,
      inCall: inCall ?? this.inCall,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        callRequests,
        activeRoomMeta,
        activeToken,
        isJoining,
        inCall,
        error,
      ];
}

class CallCubit extends Cubit<CallState> {
  final CallService _callService = CallService();
  StreamSubscription? _requestSub;

  CallCubit() : super(CallState.initial());

  void init() {
    emit(state.copyWith(callRequests: _callService.callRequests));
    _requestSub = _callService.callRequestStream.listen((reqList) {
      emit(state.copyWith(callRequests: reqList));
    });
  }

  Future<bool> createCallRequest({
    required String memberId,
    required String trainerId,
    required DateTime scheduledFor,
    required String note,
  }) async {
    try {
      await _callService.createCallRequest(
        memberId: memberId,
        trainerId: trainerId,
        scheduledFor: scheduledFor,
        note: note,
      );
      return true;
    } catch (e) {
      emit(state.copyWith(error: e.toString().replaceAll('Exception: ', '')));
      return false;
    }
  }

  Future<void> approveRequest(CallRequestModel request) async {
    try {
      final roomMeta = await _callService.approveCallRequest(request: request);
      emit(state.copyWith(activeRoomMeta: roomMeta));
    } catch (e) {
      emit(state.copyWith(error: 'Failed to approve request: $e'));
    }
  }

  Future<void> declineRequest(CallRequestModel request, String reason) async {
    try {
      await _callService.declineCallRequest(request: request, reason: reason);
    } catch (e) {
      emit(state.copyWith(error: 'Failed to decline request: $e'));
    }
  }

  Future<void> prepareAndJoinCall({
    required String userId,
    required String role,
    required CallRequestModel request,
  }) async {
    emit(state.copyWith(isJoining: true, error: null));
    try {
      final roomId = 'room_wtf_${request.id}';
      final token = await _callService.fetch100msToken(
        userId: userId,
        role: role,
        roomId: roomId,
      );
      final roomMeta = RoomMetaModel(
        id: 'rm_${request.id}',
        callRequestId: request.id,
        hmsRoomId: roomId,
      );
      emit(state.copyWith(
        activeRoomMeta: roomMeta,
        activeToken: token,
        isJoining: false,
        inCall: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        isJoining: false,
        error: 'Failed to join video call: $e',
      ));
    }
  }

  void endCall() {
    emit(state.copyWith(
      inCall: false,
      activeRoomMeta: null,
      activeToken: null,
      isJoining: false,
    ));
  }

  void clearError() {
    emit(state.copyWith(error: null));
  }

  @override
  Future<void> close() {
    _requestSub?.cancel();
    return super.close();
  }
}
