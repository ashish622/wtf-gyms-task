import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/session_log_model.dart';
import '../services/log_service.dart';

class SessionLogState extends Equatable {
  final List<SessionLogModel> logs;
  final String activeFilter; // 'All' | 'Last 7 days' | 'This Month'
  final bool isLoading;

  const SessionLogState({
    required this.logs,
    required this.activeFilter,
    this.isLoading = false,
  });

  factory SessionLogState.initial() {
    return const SessionLogState(
      logs: [],
      activeFilter: 'All',
      isLoading: false,
    );
  }

  SessionLogState copyWith({
    List<SessionLogModel>? logs,
    String? activeFilter,
    bool? isLoading,
  }) {
    return SessionLogState(
      logs: logs ?? this.logs,
      activeFilter: activeFilter ?? this.activeFilter,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [logs, activeFilter, isLoading];
}

class SessionLogCubit extends Cubit<SessionLogState> {
  final LogService _logService = LogService();
  StreamSubscription? _logSub;

  SessionLogCubit() : super(SessionLogState.initial());

  void init() {
    _updateLogs();
    _logSub = _logService.sessionLogStream.listen((_) {
      _updateLogs();
    });
  }

  void setFilter(String filterChip) {
    emit(state.copyWith(activeFilter: filterChip));
    _updateLogs();
  }

  void _updateLogs() {
    final filtered = _logService.getFilteredLogs(state.activeFilter);
    emit(state.copyWith(logs: filtered));
  }

  Future<SessionLogModel> addCompletedLog({
    required String memberId,
    required String trainerId,
    required DateTime startedAt,
    required DateTime endedAt,
    int? rating,
    String? trainerNotes,
    String? memberNotes,
  }) async {
    final log = await _logService.createSessionLog(
      memberId: memberId,
      trainerId: trainerId,
      startedAt: startedAt,
      endedAt: endedAt,
      rating: rating,
      trainerNotes: trainerNotes,
      memberNotes: memberNotes,
    );
    _updateLogs();
    return log;
  }

  Future<void> submitMemberRating({
    required String logId,
    required int rating,
    String? notes,
  }) async {
    await _logService.updateLogRating(
      logId: logId,
      rating: rating,
      memberNotes: notes,
    );
    _updateLogs();
  }

  Future<void> submitTrainerNotes({
    required String logId,
    required String notes,
  }) async {
    await _logService.updateTrainerNotes(
      logId: logId,
      trainerNotes: notes,
    );
    _updateLogs();
  }

  String getExportSummary(SessionLogModel log) {
    return _logService.buildExportSummary(log);
  }

  @override
  Future<void> close() {
    _logSub?.cancel();
    return super.close();
  }
}
