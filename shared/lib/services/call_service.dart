import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/call_request_model.dart';
import '../models/room_meta_model.dart';
import '../utils/dev_logger.dart';
import 'sync_service.dart';
import 'chat_service.dart';

class CallService {
  final SyncService _syncService = SyncService();
  final ChatService _chatService = ChatService();
  final Uuid _uuid = const Uuid();

  Stream<List<CallRequestModel>> get callRequestStream => _syncService.callRequestStream;
  List<CallRequestModel> get callRequests => _syncService.callRequests;

  // Validate date/time and check for slot conflicts
  String? validateSlot({required DateTime scheduledFor}) {
    final now = DateTime.now();
    if (scheduledFor.isBefore(now)) {
      return 'Cannot schedule a call in the past.';
    }

    // Check if slot is already approved
    final existingApproved = _syncService.callRequests.any((req) =>
        req.isApproved &&
        req.scheduledFor.year == scheduledFor.year &&
        req.scheduledFor.month == scheduledFor.month &&
        req.scheduledFor.day == scheduledFor.day &&
        req.scheduledFor.hour == scheduledFor.hour &&
        req.scheduledFor.minute == scheduledFor.minute);

    if (existingApproved) {
      return 'This time slot is already booked and approved.';
    }

    return null;
  }

  Future<CallRequestModel> createCallRequest({
    required String memberId,
    required String trainerId,
    required DateTime scheduledFor,
    required String note,
  }) async {
    final validationError = validateSlot(scheduledFor: scheduledFor);
    if (validationError != null) {
      throw Exception(validationError);
    }

    final request = CallRequestModel(
      id: 'req_${_uuid.v4().substring(0, 8)}',
      memberId: memberId,
      trainerId: trainerId,
      requestedAt: DateTime.now(),
      scheduledFor: scheduledFor,
      note: note,
      status: 'pending',
    );

    DevLogger.schedule('Created call request ${request.id} for ${request.scheduledFor}');
    await _syncService.addCallRequest(request);
    return request;
  }

  Future<RoomMetaModel> approveCallRequest({
    required CallRequestModel request,
  }) async {
    final approvedRequest = request.copyWith(status: 'approved');
    await _syncService.updateCallRequest(approvedRequest);

    final roomMeta = RoomMetaModel(
      id: 'rm_${_uuid.v4().substring(0, 8)}',
      callRequestId: request.id,
      hmsRoomId: 'room_wtf_${request.id}',
    );

    final formattedTime = DateFormat('h:mm a').format(request.scheduledFor);
    DevLogger.schedule('Approved call request ${request.id}, room ${roomMeta.hmsRoomId}');

    // Send system message into chat
    await _chatService.sendMessage(
      chatId: 'chat_dk_aarav',
      senderId: request.trainerId,
      receiverId: request.memberId,
      text: 'Call approved for $formattedTime.',
    );

    return roomMeta;
  }

  Future<void> declineCallRequest({
    required CallRequestModel request,
    required String reason,
  }) async {
    final declinedRequest = request.copyWith(
      status: 'declined',
      declineReason: reason,
    );

    DevLogger.schedule('Declined call request ${request.id}: $reason');
    await _syncService.updateCallRequest(declinedRequest);

    await _chatService.sendMessage(
      chatId: 'chat_dk_aarav',
      senderId: request.trainerId,
      receiverId: request.memberId,
      text: 'Call request declined. Reason: $reason',
    );
  }

  // Fetch 100ms Auth Token from token_server
  Future<String> fetch100msToken({
    required String userId,
    required String role,
    required String roomId,
  }) async {
    final url = Uri.parse('${_syncService.baseUrl}/token?userId=$userId&role=$role&roomId=$roomId');
    DevLogger.rtc('Fetching 100ms token for user=$userId, role=$role');

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'] as String;
        DevLogger.rtc('Successfully fetched 100ms token: ${token.substring(0, 15)}...');
        return token;
      } else {
        throw Exception('Token server returned ${response.statusCode}');
      }
    } catch (e) {
      DevLogger.rtc('Token server request failed, generating client fallback token', error: e.toString());
      // Return dev fallback token format
      return 'mock_100ms_jwt_token_${userId}_${role}_${DateTime.now().millisecondsSinceEpoch}';
    }
  }
}
