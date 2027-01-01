import 'dart:async';
import 'dart:convert';
import 'dart:io';

enum HotReloadState { stopped, starting, running, reloading, error }

/// Manages a live `flutter run` background process for the target project,
/// allowing instant 1-second Hot Reload (`r`) / Hot Restart (`R`) right after
/// canvas edits or AI multi-file patches.
class FlutterHotReloadService {
  FlutterHotReloadService._();
  static final FlutterHotReloadService instance = FlutterHotReloadService._();

  Process? _process;
  String? _activeProjectRoot;
  String _activeDevice = 'windows';
  HotReloadState _state = HotReloadState.stopped;
  final List<String> _logs = [];
  final StreamController<HotReloadState> _stateCtrl = StreamController<HotReloadState>.broadcast();
  final StreamController<String> _logCtrl = StreamController<String>.broadcast();

  HotReloadState get state => _state;
  String? get activeProjectRoot => _activeProjectRoot;
  String get activeDevice => _activeDevice;
  bool get isRunning => _process != null && (_state == HotReloadState.running || _state == HotReloadState.reloading);
  List<String> get recentLogs => List.unmodifiable(_logs);
  Stream<HotReloadState> get stateStream => _stateCtrl.stream;
  Stream<String> get logStream => _logCtrl.stream;

  void _setState(HotReloadState next) {
    _state = next;
    if (!_stateCtrl.isClosed) _stateCtrl.add(next);
  }

  void _appendLog(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return;
    _logs.add(trimmed);
    if (_logs.length > 120) _logs.removeAt(0);
    if (!_logCtrl.isClosed) _logCtrl.add(trimmed);
  }

  /// Start a live `flutter run -d <device>` session in [projectRoot].
  Future<bool> start({
    required String projectRoot,
    String device = 'windows',
  }) async {
    if (!File('$projectRoot/pubspec.yaml').existsSync()) {
      _appendLog('❌ pubspec.yaml을 찾을 수 없습니다: $projectRoot');
      _setState(HotReloadState.error);
      return false;
    }

    await stop();
    _activeProjectRoot = projectRoot;
    _activeDevice = device;
    _logs.clear();
    _setState(HotReloadState.starting);
    _appendLog('🚀 flutter run -d $device 시작 중... ($projectRoot)');

    try {
      final proc = await Process.start(
        'flutter',
        ['run', '-d', device],
        workingDirectory: projectRoot,
        runInShell: true,
      );
      _process = proc;

      proc.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
        _appendLog(line);
        if (line.contains('Flutter run key commands') ||
            line.contains('To hot reload') ||
            line.contains('Syncing files to device')) {
          _setState(HotReloadState.running);
        } else if (line.contains('Reloaded') || line.contains('Restarted')) {
          _setState(HotReloadState.running);
        }
      });

      proc.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
        _appendLog('[stderr] $line');
      });

      unawaited(proc.exitCode.then((code) {
        _appendLog('⏹ flutter run 종료 (exitCode: $code)');
        _process = null;
        _setState(HotReloadState.stopped);
      }));

      return true;
    } catch (e) {
      _appendLog('❌ flutter run 실행 실패: $e');
      _setState(HotReloadState.error);
      return false;
    }
  }

  /// Trigger instant Hot Reload (`r`) on the running target app.
  bool hotReload() {
    if (_process == null) return false;
    try {
      _setState(HotReloadState.reloading);
      _process!.stdin.writeln('r');
      _appendLog('⚡ Hot Reload (r) 전송 완료');
      return true;
    } catch (e) {
      _appendLog('⚠️ Hot Reload 전송 실패: $e');
      return false;
    }
  }

  /// Trigger Hot Restart (`R`) on the running target app.
  bool hotRestart() {
    if (_process == null) return false;
    try {
      _setState(HotReloadState.reloading);
      _process!.stdin.writeln('R');
      _appendLog('🔄 Hot Restart (R) 전송 완료');
      return true;
    } catch (e) {
      _appendLog('⚠️ Hot Restart 전송 실패: $e');
      return false;
    }
  }

  /// Stop the running target app cleanly.
  Future<void> stop() async {
    final proc = _process;
    _process = null;
    if (proc != null) {
      try {
        proc.stdin.writeln('q');
        await Future<void>.delayed(const Duration(milliseconds: 200));
        proc.kill();
      } catch (_) {}
    }
    _setState(HotReloadState.stopped);
  }
}
