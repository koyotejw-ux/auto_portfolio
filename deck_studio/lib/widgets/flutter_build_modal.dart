import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import '../utils/flutter_project_parser.dart';

class FlutterBuildModal extends StatefulWidget {
  final PortfolioProject currentProject;
  final String? initialProjectPath;

  const FlutterBuildModal({
    super.key,
    required this.currentProject,
    this.initialProjectPath,
  });

  @override
  State<FlutterBuildModal> createState() => _FlutterBuildModalState();
}

enum BuildTargetType {
  apk('Android APK (Release)', ['build', 'apk', '--release'], 'build/app/outputs/flutter-apk', Icons.android_rounded, Color(0xFF10B981)),
  aab('Play Store AAB (Release)', ['build', 'appbundle', '--release'], 'build/app/outputs/bundle/release', Icons.shop_rounded, Color(0xFF3B82F6)),
  windows('Windows EXE (Release)', ['build', 'windows', '--release'], 'build/windows/x64/runner/Release', Icons.desktop_windows_rounded, Color(0xFF8B5CF6)),
  web('Web 배포판 (Release)', ['build', 'web', '--release'], 'build/web', Icons.language_rounded, Color(0xFF06B6D4));

  final String label;
  final List<String> args;
  final String outputRelPath;
  final IconData icon;
  final Color color;

  const BuildTargetType(this.label, this.args, this.outputRelPath, this.icon, this.color);
}

class _FlutterBuildModalState extends State<FlutterBuildModal> {
  String? _projectPath;
  BuildTargetType _selectedTarget = BuildTargetType.apk;
  bool _autoSaveBeforeBuild = true;
  bool _isBuilding = false;
  bool _buildSuccess = false;
  bool _buildFailed = false;
  final List<String> _logs = [];
  final ScrollController _logScroll = ScrollController();
  Process? _runningProcess;

  @override
  void initState() {
    super.initState();
    _projectPath = widget.initialProjectPath ?? _inferProjectPath();
  }

  String? _inferProjectPath() {
    for (final slide in widget.currentProject.slides) {
      for (final el in slide.elements) {
        final fp = el.props['sourceFilePath'] as String?;
        if (fp != null && File(fp).existsSync()) {
          return FlutterProjectParser.findProjectRoot(File(fp));
        }
      }
    }
    return null;
  }

  void _appendLog(String line) {
    if (!mounted) return;
    setState(() {
      _logs.add(line);
      if (_logs.length > 400) {
        _logs.removeAt(0);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_logScroll.hasClients) {
        _logScroll.jumpTo(_logScroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _pickProjectFolder() async {
    final dir = await FilePicker.getDirectoryPath(dialogTitle: '빌드할 Flutter 프로젝트 폴더 선택');
    if (dir != null) {
      setState(() => _projectPath = dir);
    }
  }

  Future<void> _startBuild() async {
    if (_projectPath == null || !Directory(_projectPath!).existsSync()) {
      _appendLog('❌ 유효한 Flutter 프로젝트 경로를 먼저 선택해주세요.');
      return;
    }

    setState(() {
      _isBuilding = true;
      _buildSuccess = false;
      _buildFailed = false;
      _logs.clear();
    });

    // 1. Auto-save canvas edits back to Dart / L10n files
    if (_autoSaveBeforeBuild) {
      _appendLog('💾 캔버스 편집 내용을 원본 Flutter 프로젝트 소스(.dart / l10n)에 자동 반영 중...');
      final modifiedCount = FlutterProjectParser.saveChangesToFlutterProject(widget.currentProject);
      _appendLog('✅ 소스 동기화 완료: $modifiedCount개 파일 업데이트됨.');
    }

    final target = _selectedTarget;
    _appendLog('🚀 빌드 시작: flutter ${target.args.join(' ')}');
    _appendLog('📁 작업 경로: $_projectPath');
    _appendLog('------------------------------------------------------------');

    try {
      _runningProcess = await Process.start(
        'flutter',
        target.args,
        workingDirectory: _projectPath,
        runInShell: true,
      );

      _runningProcess!.stdout.transform(utf8.decoder).listen((chunk) {
        for (final line in chunk.split('\n')) {
          if (line.trim().isNotEmpty) _appendLog(line.trimRight());
        }
      });

      _runningProcess!.stderr.transform(utf8.decoder).listen((chunk) {
        for (final line in chunk.split('\n')) {
          if (line.trim().isNotEmpty) _appendLog('[stderr] ${line.trimRight()}');
        }
      });

      final exitCode = await _runningProcess!.exitCode;
      if (!mounted) return;
      setState(() {
        _isBuilding = false;
        _buildSuccess = exitCode == 0;
        _buildFailed = exitCode != 0;
      });

      if (exitCode == 0) {
        _appendLog('------------------------------------------------------------');
        _appendLog('🎉 최종 빌드 성공! 출력 경로: $_projectPath/${target.outputRelPath}');
      } else {
        _appendLog('❌ 빌드 실패 (Exit Code: $exitCode)');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBuilding = false;
        _buildFailed = true;
      });
      _appendLog('❌ 빌드 실행 중 오류 발생: $e');
    }
  }

  void _openOutputFolder() {
    if (_projectPath == null) return;
    final outPath = '${_projectPath!.replaceAll('/', r'\')}\\${_selectedTarget.outputRelPath.replaceAll('/', r'\')}';
    if (Directory(outPath).existsSync()) {
      Process.run('explorer', [outPath]);
    } else {
      Process.run('explorer', [_projectPath!.replaceAll('/', r'\')]);
    }
  }

  @override
  void dispose() {
    _runningProcess?.kill();
    _logScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 780,
        height: 620,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
                border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFF10B981), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Flutter 원클릭 최종 빌드 센터',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '편집 내용을 원본 앱에 자동 저장하고 APK / AAB / Windows / Web 최종 배포본을 즉시 빌드합니다.',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: _isBuilding ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Project Path Selector
                    Row(
                      children: [
                        const Text('대상 프로젝트:', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF334155)),
                            ),
                            child: Text(
                              _projectPath ?? '프로젝트 폴더를 선택해주세요',
                              style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontFamily: 'monospace'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _isBuilding ? null : _pickProjectFolder,
                          icon: const Icon(Icons.folder_open_rounded, size: 15),
                          label: const Text('폴더 변경', style: TextStyle(fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF334155)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Build Target Grid
                    const Text('빌드 타겟 선택', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Row(
                      children: BuildTargetType.values.map((t) {
                        final selected = _selectedTarget == t;
                        return Expanded(
                          child: GestureDetector(
                            onTap: _isBuilding ? null : () => setState(() => _selectedTarget = t),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                              decoration: BoxDecoration(
                                color: selected ? t.color.withOpacity(0.16) : const Color(0xFF1F2229),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected ? t.color : const Color(0xFF2E333D),
                                  width: selected ? 1.8 : 1.0,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(t.icon, color: selected ? t.color : const Color(0xFF94A3B8), size: 22),
                                  const SizedBox(height: 6),
                                  Text(
                                    t.label,
                                    style: TextStyle(
                                      color: selected ? Colors.white : const Color(0xFFCBD5E1),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),

                    // Auto-save toggle
                    Row(
                      children: [
                        Checkbox(
                          value: _autoSaveBeforeBuild,
                          activeColor: const Color(0xFF10B981),
                          onChanged: _isBuilding ? null : (v) => setState(() => _autoSaveBeforeBuild = v ?? true),
                        ),
                        const Text(
                          '빌드 시작 전 캔버스 수정 사항을 원본 Flutter 코드(.dart / l10n)에 자동 저장',
                          style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Live Build Terminal
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('실시간 빌드 터미널 로그', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w700)),
                        if (_isBuilding)
                          const Row(
                            children: [
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF10B981)),
                              ),
                              SizedBox(width: 6),
                              Text('빌드 진행 중...', style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          )
                        else if (_buildSuccess)
                          const Text('✅ 빌드 완료!', style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.bold))
                        else if (_buildFailed)
                          const Text('❌ 빌드 실패', style: TextStyle(color: Color(0xFFEF4444), fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0A0D),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF27272A)),
                        ),
                        child: ListView.builder(
                          controller: _logScroll,
                          itemCount: _logs.isEmpty ? 1 : _logs.length,
                          itemBuilder: (context, idx) {
                            if (_logs.isEmpty) {
                              return const Text(
                                '하단의 [최종 빌드 시작] 버튼을 누르면 원본 앱 반영 후 실시간 빌드가 시작됩니다.',
                                style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5, fontFamily: 'monospace'),
                              );
                            }
                            final line = _logs[idx];
                            Color c = const Color(0xFFCBD5E1);
                            if (line.contains('❌') || line.contains('Error')) {
                              c = const Color(0xFFF87171);
                            } else if (line.contains('✅') || line.contains('🎉') || line.contains('Built ')) {
                              c = const Color(0xFF34D399);
                            } else if (line.contains('🚀') || line.contains('💾')) {
                              c = const Color(0xFF38BDF8);
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: SelectableText(
                                line,
                                style: TextStyle(color: c, fontSize: 11.5, fontFamily: 'monospace', height: 1.35),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
                border: Border(top: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_buildSuccess) ...[
                    OutlinedButton.icon(
                      onPressed: _openOutputFolder,
                      icon: const Icon(Icons.folder_special_rounded, size: 16, color: Color(0xFF10B981)),
                      label: const Text('빌드 결과 폴더 열기', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF10B981),
                        side: const BorderSide(color: Color(0xFF10B981)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  ElevatedButton.icon(
                    onPressed: _isBuilding ? null : _startBuild,
                    icon: Icon(_isBuilding ? Icons.hourglass_top_rounded : Icons.build_rounded, size: 16),
                    label: Text(
                      _isBuilding ? '빌드 진행 중...' : '${_selectedTarget.label} 최종 빌드 시작',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
