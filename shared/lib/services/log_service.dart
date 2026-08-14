import 'package:uuid/uuid.dart';
import '../models/session_log_model.dart';
import '../utils/dev_logger.dart';
import 'sync_service.dart';

class LogService {
  final SyncService _syncService = SyncService();
  final Uuid _uuid = const Uuid();

  Stream<List<SessionLogModel>> get sessionLogStream => _syncService.sessionLogStream;
  List<SessionLogModel> get sessionLogs => _syncService.sessionLogs;

  Future<SessionLogModel> createSessionLog({
    required String memberId,
    required String trainerId,
    required DateTime startedAt,
    required DateTime endedAt,
    int? rating,
    String? trainerNotes,
    String? memberNotes,
  }) async {
    final durationSec = endedAt.difference(startedAt).inSeconds;
    final log = SessionLogModel(
      id: 'log_${_uuid.v4().substring(0, 8)}',
      memberId: memberId,
      trainerId: trainerId,
      startedAt: startedAt,
      endedAt: endedAt,
      durationSec: durationSec < 1 ? 1 : durationSec,
      rating: rating,
      trainerNotes: trainerNotes,
      memberNotes: memberNotes,
    );

    DevLogger.rtc('Creating session log ${log.id}, duration: ${log.durationSec}s');
    await _syncService.addSessionLog(log);
    return log;
  }

  Future<void> updateLogRating({
    required String logId,
    required int rating,
    String? memberNotes,
  }) async {
    final index = _syncService.sessionLogs.indexWhere((l) => l.id == logId);
    if (index != -1) {
      final updated = _syncService.sessionLogs[index].copyWith(
        rating: rating,
        memberNotes: memberNotes ?? _syncService.sessionLogs[index].memberNotes,
      );
      DevLogger.rtc('Updated log $logId rating: $rating');
      await _syncService.addSessionLog(updated);
    }
  }

  Future<void> updateTrainerNotes({
    required String logId,
    required String trainerNotes,
  }) async {
    final index = _syncService.sessionLogs.indexWhere((l) => l.id == logId);
    if (index != -1) {
      final updated = _syncService.sessionLogs[index].copyWith(
        trainerNotes: trainerNotes,
      );
      DevLogger.rtc('Updated log $logId trainer notes');
      await _syncService.addSessionLog(updated);
    }
  }

  List<SessionLogModel> getFilteredLogs(String filterChip) {
    final now = DateTime.now();
    final logs = List<SessionLogModel>.from(_syncService.sessionLogs)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    if (filterChip == 'Last 7 days') {
      final sevenDaysAgo = now.subtract(const Duration(days: 7));
      return logs.where((l) => l.startedAt.isAfter(sevenDaysAgo)).toList();
    } else if (filterChip == 'This Month') {
      final startOfMonth = DateTime(now.year, now.month, 1);
      return logs.where((l) => l.startedAt.isAfter(startOfMonth)).toList();
    }
    return logs;
  }

  String buildExportSummary(SessionLogModel log) {
    final buffer = StringBuffer();
    buffer.writeln('🏋️ WTF Gyms Session Summary');
    buffer.writeln('===========================');
    buffer.writeln('Date: ${log.startedAt.toLocal().toString().split('.').first}');
    buffer.writeln('Duration: ${log.durationSec ~/ 60}m ${log.durationSec % 60}s');
    if (log.rating != null) {
      buffer.writeln('Rating: ${log.rating}/5 Stars');
    }
    if (log.memberNotes != null && log.memberNotes!.isNotEmpty) {
      buffer.writeln('Member Notes: ${log.memberNotes}');
    }
    if (log.trainerNotes != null && log.trainerNotes!.isNotEmpty) {
      buffer.writeln('Trainer Notes: ${log.trainerNotes}');
    }
    return buffer.toString();
  }
}
