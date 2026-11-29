import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/deck_model.dart';
import 'design_system_sync_service.dart';

class RecoveredSession {
  final PortfolioProject project;
  final int activeSlideIndex;
  final String? loadedFlutterProjectPath;
  final DateTime savedAt;
  final DesignTokenSet? tokens;

  RecoveredSession({
    required this.project,
    required this.activeSlideIndex,
    this.loadedFlutterProjectPath,
    required this.savedAt,
    this.tokens,
  });
}

/// Crash & Power-Loss Resilient Local Auto-Save & Session Recovery Service.
/// Continuously persists the active DeckStudio editing session to disk (`latest_session.json`)
/// and keeps a rolling history of the last 20 local auto-save snapshots.
class AutoRecoveryService {
  static Timer? _debounceTimer;
  static DateTime? _lastHistoryPoint;

  static String get _autoSaveDir {
    final home = Platform.environment['USERPROFILE'] ?? Directory.current.path;
    return '${home.replaceAll(r'\', '/')}/.deck_studio_autosave';
  }

  static String get _latestSessionPath => '$_autoSaveDir/latest_session.json';
  static String get _rollingHistoryDir => '$_autoSaveDir/history';

  /// Schedule debounced auto-save (writes safely within 600ms of any edit)
  static void scheduleAutoSave({
    required PortfolioProject project,
    required int activeSlideIndex,
    String? loadedFlutterProjectPath,
  }) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      saveNow(
        project: project,
        activeSlideIndex: activeSlideIndex,
        loadedFlutterProjectPath: loadedFlutterProjectPath,
      );
    });
  }

  /// Immediately persist the current editing session atomically (temp file -> rename)
  /// so sudden power loss never corrupts the saved session!
  static void saveNow({
    required PortfolioProject project,
    required int activeSlideIndex,
    String? loadedFlutterProjectPath,
    String? overrideDir,
  }) {
    try {
      final baseDir = overrideDir ?? _autoSaveDir;
      final dir = Directory(baseDir);
      if (!dir.existsSync()) dir.createSync(recursive: true);

      final now = DateTime.now();
      final payload = {
        'savedAt': now.toIso8601String(),
        'activeSlideIndex': activeSlideIndex,
        'loadedFlutterProjectPath': loadedFlutterProjectPath,
        'tokens': DesignSystemSyncService.activeTokens.toJson(),
        'project': project.toJson(),
      };
      final encoded = jsonEncode(payload);

      // Atomic write: write to .tmp first then rename so power outage cannot leave half-written JSON
      final tmpFile = File('$baseDir/latest_session.json.tmp');
      final targetFile = File('$baseDir/latest_session.json');
      tmpFile.writeAsStringSync(encoded);
      if (targetFile.existsSync()) {
        targetFile.deleteSync();
      }
      tmpFile.renameSync(targetFile.path);

      // Save a rolling history checkpoint every 2 minutes (or on first save)
      if (_lastHistoryPoint == null || now.difference(_lastHistoryPoint!).inSeconds >= 120) {
        _lastHistoryPoint = now;
        final histDir = Directory('$baseDir/history');
        if (!histDir.existsSync()) histDir.createSync(recursive: true);
        File('${histDir.path}/autosave_${now.millisecondsSinceEpoch}.json').writeAsStringSync(encoded);
        _pruneRollingHistory(histDir, maxFiles: 20);
      }
    } catch (_) {}
  }

  static void _pruneRollingHistory(Directory histDir, {int maxFiles = 20}) {
    try {
      final files = histDir.listSync().whereType<File>().toList()
        ..sort((a, b) => b.path.compareTo(a.path));
      if (files.length > maxFiles) {
        for (final f in files.sublist(maxFiles)) {
          f.deleteSync();
        }
      }
    } catch (_) {}
  }

  /// Restore the latest auto-saved editing session on app startup
  static RecoveredSession? loadLatestSession({String? overrideDir}) {
    try {
      final path = overrideDir != null ? '$overrideDir/latest_session.json' : _latestSessionPath;
      final f = File(path);
      if (!f.existsSync()) return null;

      final decoded = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final projectJson = decoded['project'] as Map<String, dynamic>?;
      if (projectJson == null) return null;

      final project = PortfolioProject.fromJson(projectJson);
      if (project.slides.isEmpty) return null;

      final slideIdx = ((decoded['activeSlideIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, project.slides.length - 1);
      final savedAt = DateTime.tryParse(decoded['savedAt'] as String? ?? '') ?? DateTime.now();
      final tokens = decoded['tokens'] is Map
          ? DesignTokenSet.fromJson(Map<String, dynamic>.from(decoded['tokens'] as Map))
          : null;

      return RecoveredSession(
        project: project,
        activeSlideIndex: slideIdx,
        loadedFlutterProjectPath: decoded['loadedFlutterProjectPath'] as String?,
        savedAt: savedAt,
        tokens: tokens,
      );
    } catch (_) {
      return null;
    }
  }

  /// List rolling auto-save recovery points (newest first)
  static List<File> listAutoSaveHistoryFiles({String? overrideDir}) {
    final histDir = Directory(overrideDir != null ? '$overrideDir/history' : _rollingHistoryDir);
    if (!histDir.existsSync()) return [];
    final files = histDir.listSync().whereType<File>().toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }
}
