import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import '../utils/flutter_project_parser.dart';
import '../utils/version_history_service.dart';

class VersionHistoryModal extends StatefulWidget {
  final PortfolioProject currentProject;
  final String? projectRoot;
  final ValueChanged<PortfolioProject> onRestored;

  const VersionHistoryModal({
    super.key,
    required this.currentProject,
    this.projectRoot,
    required this.onRestored,
  });

  @override
  State<VersionHistoryModal> createState() => _VersionHistoryModalState();
}

class _VersionHistoryModalState extends State<VersionHistoryModal> {
  final TextEditingController _labelCtrl = TextEditingController();
  List<VersionSnapshot> _snapshots = [];
  String? _resolvedRoot;

  @override
  void initState() {
    super.initState();
    _resolvedRoot = widget.projectRoot ?? _inferProjectRoot();
    _refreshList();
  }

  String? _inferProjectRoot() {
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

  void _refreshList() {
    setState(() {
      _snapshots = VersionHistoryService.listSnapshots(projectRoot: _resolvedRoot);
    });
  }

  void _createManualCheckpoint() {
    final label = _labelCtrl.text.trim().isEmpty
        ? '수동 체크포인트 (${_formatTime(DateTime.now())})'
        : _labelCtrl.text.trim();

    // Collect all source files referenced in current project
    final filesToBackup = <String>{};
    for (final slide in widget.currentProject.slides) {
      for (final el in slide.elements) {
        final fp = el.props['sourceFilePath'] as String?;
        if (fp != null && File(fp).existsSync()) {
          filesToBackup.add(fp);
        }
      }
    }
    // Also back up l10n & theme color files if project root exists
    if (_resolvedRoot != null) {
      final libDir = Directory('$_resolvedRoot/lib');
      if (libDir.existsSync()) {
        for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
          if (entity is File) {
            final lp = entity.path.replaceAll(r'\', '/').toLowerCase();
            if (lp.contains('l10n') || lp.contains('app_colors') || lp.endsWith('.arb')) {
              filesToBackup.add(entity.path);
            }
          }
        }
      }
    }

    VersionHistoryService.createSnapshot(
      project: widget.currentProject,
      projectRoot: _resolvedRoot,
      label: label,
      summary: '캔버스 ${widget.currentProject.slides.length}개 화면 + 원본 소스 ${filesToBackup.length}개 파일 스냅샷 저장',
      filesToBackup: filesToBackup.toList(),
    );

    _labelCtrl.clear();
    _refreshList();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ 로컬 버전 체크포인트 [$label] 저장 완료!'),
        backgroundColor: const Color(0xFF10B981),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _restore(VersionSnapshot snap) {
    final res = VersionHistoryService.restoreSnapshot(
      snapshot: snap,
      currentProject: widget.currentProject,
    );
    if (res.restoredProject != null) {
      widget.onRestored(res.restoredProject!);
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '⏪ [${snap.label}] 버전으로 원복 완료! (원본 Flutter 파일 ${res.restoredSourceFilesCount}개 복원됨)',
        ),
        backgroundColor: const Color(0xFF3B82F6),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final y = dt.year.toString();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min:$s';
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyPath = VersionHistoryService.getHistoryRoot(_resolvedRoot);

    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 720,
        height: 580,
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
                      color: const Color(0xFF3B82F6).withOpacity(0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.history_rounded, color: Color(0xFF60A5FA), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '로컬 버전 히스토리 & 원복 (Figma History)',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '저장 위치: $historyPath',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5, fontFamily: 'monospace'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Create Manual Checkpoint Bar
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: Color(0xFF141418),
                border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _labelCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: '버전 메모 입력 (예: v1.0 메인 색상 변경 전 백업)',
                        hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        filled: true,
                        fillColor: const Color(0xFF1F2229),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFF334155)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFF334155)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _createManualCheckpoint,
                    icon: const Icon(Icons.bookmark_add_rounded, size: 15),
                    label: const Text('현재 상태 저장', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0052FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),

            // Timeline List
            Expanded(
              child: _snapshots.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.history_toggle_off_rounded, color: Color(0xFF475569), size: 42),
                          SizedBox(height: 10),
                          Text(
                            '아직 저장된 로컬 버전 히스토리가 없습니다.',
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '[Flutter에 저장] 시 자동 백업되거나, 위에서 수동으로 체크포인트를 저장할 수 있습니다.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _snapshots.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final snap = _snapshots[idx];
                        final isLatest = idx == 0;
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F2229),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isLatest ? const Color(0xFF3B82F6).withOpacity(0.5) : const Color(0xFF2E333D),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isLatest ? const Color(0xFF10B981) : const Color(0xFF60A5FA),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            snap.label,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0F172A),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '원본 파일 ${snap.backedUpFiles.length}개 백업',
                                            style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 10, fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _formatDateTime(snap.timestamp),
                                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontFamily: 'monospace'),
                                    ),
                                    if (snap.summary.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        snap.summary,
                                        style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: () => _restore(snap),
                                icon: const Icon(Icons.restore_rounded, size: 15),
                                label: const Text('이 버전으로 원복', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF60A5FA),
                                  side: const BorderSide(color: Color(0xFF3B82F6)),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: '스냅샷 삭제',
                                icon: const Icon(Icons.delete_outline_rounded, size: 17, color: Color(0xFF64748B)),
                                onPressed: () {
                                  VersionHistoryService.deleteSnapshot(snap);
                                  _refreshList();
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
