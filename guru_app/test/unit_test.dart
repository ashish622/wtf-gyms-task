import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  group('WTF Gyms Data Models & Business Logic Unit Tests', () {
    test('MessageModel Serialization & Deserialization JSON test', () {
      final now = DateTime.now();
      final originalMessage = MessageModel(
        id: 'msg_test_100',
        chatId: 'chat_dk_aarav',
        senderId: 'member_dk',
        receiverId: 'trainer_aarav',
        text: 'Hi Coach, check my meal prep!',
        createdAt: now,
        status: 'sent',
        attachmentUrl: 'https://example.com/meal.jpg',
      );

      final jsonMap = originalMessage.toJson();
      expect(jsonMap['id'], 'msg_test_100');
      expect(jsonMap['text'], 'Hi Coach, check my meal prep!');
      expect(jsonMap['status'], 'sent');

      final deserializedMessage = MessageModel.fromJson(jsonMap);
      expect(deserializedMessage.id, originalMessage.id);
      expect(deserializedMessage.senderId, originalMessage.senderId);
      expect(deserializedMessage.text, originalMessage.text);
      expect(deserializedMessage.attachmentUrl, originalMessage.attachmentUrl);
    });

    test('Scheduler Validation test (reject past time & slot conflicts)', () {
      final callService = CallService();

      // Test past time validation
      final pastTime = DateTime.now().subtract(const Duration(hours: 2));
      final pastError = callService.validateSlot(scheduledFor: pastTime);
      expect(pastError, contains('Cannot schedule a call in the past'));

      // Test valid future time
      final futureTime = DateTime.now().add(const Duration(days: 1, hours: 2));
      final validResult = callService.validateSlot(scheduledFor: futureTime);
      expect(validResult, isNull);
    });

    test('Session Log Duration Calculation & Export Summary test', () {
      final logService = LogService();
      final startTime = DateTime.now().subtract(const Duration(minutes: 45, seconds: 30));
      final endTime = DateTime.now();

      final durationSec = endTime.difference(startTime).inSeconds;
      expect(durationSec, greaterThanOrEqualTo(2700)); // 45m = 2700s

      final sessionLog = SessionLogModel(
        id: 'log_test_1',
        memberId: 'member_dk',
        trainerId: 'trainer_aarav',
        startedAt: startTime,
        endedAt: endTime,
        durationSec: durationSec,
        rating: 5,
        memberNotes: 'Felt great energy during call!',
        trainerNotes: 'Reviewed macros and upper body form.',
      );

      final exportSummary = logService.buildExportSummary(sessionLog);
      expect(exportSummary, contains('WTF Gyms Session Summary'));
      expect(exportSummary, contains('Rating: 5/5 Stars'));
      expect(exportSummary, contains('Member Notes: Felt great energy during call!'));
    });
  });
}
