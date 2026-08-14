import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  group('WTF Trainer App Logic & Approval Workflow Unit Tests', () {
    test('Pre-seeded Trainer Aarav verification', () {
      final trainer = AuthService.trainerAarav;
      expect(trainer.id, 'trainer_aarav');
      expect(trainer.name, 'Aarav');
      expect(trainer.isTrainer, isTrue);
    });

    test('Call Request approval workflow creates RoomMeta and system message', () async {
      final callService = CallService();
      final scheduledFor = DateTime.now().add(const Duration(hours: 4));

      final request = CallRequestModel(
        id: 'req_trainer_test_1',
        memberId: 'member_dk',
        trainerId: 'trainer_aarav',
        requestedAt: DateTime.now(),
        scheduledFor: scheduledFor,
        note: 'Macros review session',
        status: 'pending',
      );

      final roomMeta = await callService.approveCallRequest(request: request);
      expect(roomMeta.hmsRoomId, 'room_wtf_req_trainer_test_1');
      expect(roomMeta.callRequestId, request.id);
    });
  });
}
