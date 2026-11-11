import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CrashLogEntry {
  const CrashLogEntry({
    required this.time,
    required this.source,
    required this.message,
    required this.stack,
  });

  final String time;
  final String source;
  final String message;
  final String stack;

  Map<String, String> toStored() {
    return {
      'time': time,
      'source': source,
      'message': message,
      'stack': stack,
    };
  }

  static CrashLogEntry? fromStored(dynamic value) {
    if (value is! Map) return null;
    final map = Map<String, dynamic>.from(value);
    return CrashLogEntry(
      time: map['time']?.toString() ?? '',
      source: map['source']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      stack: map['stack']?.toString() ?? '',
    );
  }
}

class CrashLogStore {
  CrashLogStore(this._box);

  static const _key = 'entries';
  static const maxEntries = 50;
  final Box<dynamic> _box;

  List<CrashLogEntry> read() {
    final raw = _box.get(_key);
    if (raw is! List) return const [];
    return raw
        .map(CrashLogEntry.fromStored)
        .whereType<CrashLogEntry>()
        .toList(growable: false);
  }

  Future<void> add(CrashLogEntry entry) async {
    final entries = [entry, ...read()].take(maxEntries).toList();
    await _box.put(_key, entries.map((item) => item.toStored()).toList());
  }

  Future<void> clear() => _box.delete(_key);
}

class CrashReporter {
  CrashReporter(this.store);

  static CrashReporter? instance;
  static const _nativeChannel =
      MethodChannel('com.mediasaber.dockerCopilot/native');
  static bool _remoteEnabled = false;

  final CrashLogStore store;
  Future<void> _writeChain = Future.value();

  int get count => store.read().length;
  List<CrashLogEntry> get entries => store.read();

  static void install(CrashLogStore store) {
    final reporter = CrashReporter(store);
    instance = reporter;

    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      previousOnError?.call(details);
      if (previousOnError == null) FlutterError.presentError(details);
      unawaited(
        reporter.record(
          source: 'FlutterError',
          error: details.exceptionAsString(),
          stack: details.stack,
        ),
      );
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(
        reporter.record(
          source: 'PlatformDispatcher',
          error: error.toString(),
          stack: stack,
        ),
      );
      return false;
    };
  }

  Future<void> record({
    required String source,
    required String error,
    StackTrace? stack,
  }) {
    final message = sanitizeCrashText(error, maxLength: 4000);
    final stackText =
        sanitizeCrashText(stack?.toString() ?? '', maxLength: 12000);
    final entry = CrashLogEntry(
      time: DateTime.now().toUtc().toIso8601String(),
      source: source,
      message: message,
      stack: stackText,
    );
    _writeChain = _writeChain.then((_) => store.add(entry)).catchError((_) {});
    if (_remoteEnabled) {
      unawaited(
        _nativeChannel.invokeMethod<void>('kReportCrash', {
          'source': source,
          'message': message,
          'stack': stackText,
        }).catchError((_) {}),
      );
    }
    return _writeChain;
  }

  static Future<void> enableRemoteReporting() async {
    if (_remoteEnabled) return;
    try {
      await _nativeChannel.invokeMethod<void>('kInitCrashReporting');
      _remoteEnabled = true;
    } catch (_) {
      _remoteEnabled = false;
    }
  }

  Future<void> clear() => store.clear();
}

String sanitizeCrashText(String raw, {int maxLength = 4000}) {
  var text = raw.replaceAllMapped(
    RegExp(
      r'^(\s*authorization\s*:\s*)(?:bearer\s+)?[^\r\n]+',
      caseSensitive: false,
      multiLine: true,
    ),
    (match) => '${match[1]}<redacted>',
  );
  text = text.replaceAllMapped(
    RegExp(
      r'(security[-_ ]?key|token|password)(\s*[:=]\s*)[^\s,;]+',
      caseSensitive: false,
    ),
    (match) => '${match[1]}${match[2]}<redacted>',
  );
  if (text.length > maxLength) {
    text = '${text.substring(0, maxLength)}…';
  }
  return text;
}
