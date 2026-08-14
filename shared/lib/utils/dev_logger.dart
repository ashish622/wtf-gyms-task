import 'dart:async';
import 'package:flutter/foundation.dart';

class LogEntry {
  final DateTime timestamp;
  final String tag; // '[CHAT]', '[RTC]', '[SCHEDULE]', '[AUTH]'
  final String message;
  final String? error;

  LogEntry({
    required this.tag,
    required this.message,
    this.error,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    final timeStr = "${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}";
    return "[$timeStr] $tag $message ${error != null ? 'ERR: $error' : ''}";
  }
}

class DevLogger {
  static final List<LogEntry> _logs = [];
  static final _controller = StreamController<List<LogEntry>>.broadcast();

  static Stream<List<LogEntry>> get logStream => _controller.stream;
  static List<LogEntry> get logs => List.unmodifiable(_logs.reversed);

  static void log(String tag, String message, {String? error}) {
    final entry = LogEntry(tag: tag, message: message, error: error);
    _logs.add(entry);
    if (_logs.length > 50) {
      _logs.removeAt(0);
    }
    if (kDebugMode) {
      print(entry.toString());
    }
    _controller.add(List.unmodifiable(_logs.reversed));
  }

  static void chat(String msg, {String? error}) => log('[CHAT]', msg, error: error);
  static void rtc(String msg, {String? error}) => log('[RTC]', msg, error: error);
  static void schedule(String msg, {String? error}) => log('[SCHEDULE]', msg, error: error);
  static void auth(String msg, {String? error}) => log('[AUTH]', msg, error: error);

  static void clear() {
    _logs.clear();
    _controller.add([]);
  }
}
