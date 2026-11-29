import 'dart:convert';
import 'dart:io';
import '../models/deck_model.dart';

class VersionSnapshot {
  final String id;
  final DateTime timestamp;
  final String label;
  final String summary;
  final String? projectRoot;
  final String snapshotDirPath;
  final Map<String, String> backedUpFiles; // originalAbsPath -> backupFileName

  VersionSnapshot({
    required this.id,
    required this.timestamp,
    required this.label,
    required this.summary,
    this.projectRoot,
    required this.snapshotDirPath,
    required this.backedUpFiles,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'label': label,
        'summary': summary,
        'projectRoot': projectRoot,
        'backedUpFiles': backedUpFiles,
      };

  factory VersionSnapshot.fromJson(Map<String, dynamic> json, String dirPath) {
    final rawMap = (json['backedUpFiles'] as Map? ?? {});
    return VersionSnapshot(
      id: json['id'] as String,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
      label: json['label'] as String? ?? '스냅샷',
      summary: json['summary'] as String? ?? '',
      projectRoot: json['projectRoot'] as String?,
      snapshotDirPath: dirPath,
      backedUpFiles: rawMap.map((k, v) => MapEntry(k.toString(), v.toString())),
    );
  }
}

class RestoreResult {
  final PortfolioProject? restoredProject;
  final int restoredSourceFilesCount;

  RestoreResult({
    required this.restoredProject,
    required this.restoredSourceFilesCount,
  });
}

/// Figma-style local persistent Version History & Rollback Service.
/// Stores both canvas DeckStudio JSON and exact copies of modified Flutter source files
/// in `<projectRoot>/.deck_studio_history/` (or local fallback directory).
class VersionHistoryService {
  static String getHistoryRoot(String? projectRoot) {
    if (projectRoot != null && projectRoot.isNotEmpty && Directory(projectRoot).existsSync()) {
      return '${projectRoot.replaceAll(r'\', '/')}/.deck_studio_history';
    }
    final home = Platform.environment['USERPROFILE'] ?? Directory.current.path;
    return '${home.replaceAll(r'\', '/')}/.deck_studio_history';
  }

  /// Create a persistent local snapshot of the current DeckStudio canvas + Flutter source files
  static VersionSnapshot createSnapshot({
    required PortfolioProject project,
    String? projectRoot,
    required String label,
    String summary = '',
    List<String> filesToBackup = const [],
  }) {
    final now = DateTime.now();
    final id = 'v_${now.millisecondsSinceEpoch}';
    final historyRoot = getHistoryRoot(projectRoot);
    final snapDirPath = '$historyRoot/$id';
    final snapDir = Directory(snapDirPath);
    snapDir.createSync(recursive: true);

    // 1. Save full DeckStudio canvas state JSON
    final deckJsonFile = File('$snapDirPath/deck_state.json');
    deckJsonFile.writeAsStringSync(jsonEncode(project.toJson()));

    // 2. Back up actual Flutter source files (dart, l10n, arb, theme)
    final backedUpMap = <String, String>{};
    final filesDir = Directory('$snapDirPath/files');
    final uniquePaths = filesToBackup.toSet();

    int idx = 0;
    for (final origPath in uniquePaths) {
      final origFile = File(origPath);
      if (!origFile.existsSync()) continue;
      if (!filesDir.existsSync()) filesDir.createSync(recursive: true);
      final baseName = origFile.uri.pathSegments.last;
      final backupName = '${idx}_$baseName';
      origFile.copySync('${filesDir.path}/$backupName');
      backedUpMap[origPath.replaceAll(r'\', '/')] = backupName;
      idx++;
    }

    final snapshot = VersionSnapshot(
      id: id,
      timestamp: now,
      label: label,
      summary: summary,
      projectRoot: projectRoot,
      snapshotDirPath: snapDirPath,
      backedUpFiles: backedUpMap,
    );

    // 3. Save metadata manifest
    File('$snapDirPath/meta.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(snapshot.toJson()),
    );

    return snapshot;
  }

  /// List all local version snapshots sorted newest-first
  static List<VersionSnapshot> listSnapshots({String? projectRoot}) {
    final historyRoot = getHistoryRoot(projectRoot);
    final rootDir = Directory(historyRoot);
    if (!rootDir.existsSync()) return [];

    final snapshots = <VersionSnapshot>[];
    for (final entity in rootDir.listSync(followLinks: false)) {
      if (entity is Directory) {
        final metaFile = File('${entity.path}/meta.json');
        if (!metaFile.existsSync()) continue;
        try {
          final decoded = jsonDecode(metaFile.readAsStringSync()) as Map<String, dynamic>;
          snapshots.add(VersionSnapshot.fromJson(decoded, entity.path.replaceAll(r'\', '/')));
        } catch (_) {}
      }
    }

    snapshots.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return snapshots;
  }

  /// Restore both the DeckStudio canvas state and all backed-up Flutter source files
  static RestoreResult restoreSnapshot({
    required VersionSnapshot snapshot,
    required PortfolioProject currentProject,
  }) {
    // 1. Safety backup of current state before rolling back
    createSnapshot(
      project: currentProject,
      projectRoot: snapshot.projectRoot,
      label: '원복 직전 자동 안전 백업',
      summary: '${snapshot.label} 시점으로 되돌리기 직전 상태 자동 보존',
      filesToBackup: snapshot.backedUpFiles.keys.toList(),
    );

    // 2. Restore backed-up Flutter source files to their original paths
    int restoredFiles = 0;
    for (final entry in snapshot.backedUpFiles.entries) {
      final origPath = entry.key;
      final backupFile = File('${snapshot.snapshotDirPath}/files/${entry.value}');
      if (backupFile.existsSync()) {
        final targetFile = File(origPath);
        if (!targetFile.parent.existsSync()) {
          targetFile.parent.createSync(recursive: true);
        }
        backupFile.copySync(origPath);
        restoredFiles++;
      }
    }

    // 3. Restore DeckStudio PortfolioProject JSON
    PortfolioProject? restoredProject;
    final deckJsonFile = File('${snapshot.snapshotDirPath}/deck_state.json');
    if (deckJsonFile.existsSync()) {
      try {
        final decoded = jsonDecode(deckJsonFile.readAsStringSync()) as Map<String, dynamic>;
        restoredProject = PortfolioProject.fromJson(decoded);
      } catch (_) {}
    }

    return RestoreResult(
      restoredProject: restoredProject,
      restoredSourceFilesCount: restoredFiles,
    );
  }

  /// Delete a specific snapshot directory
  static void deleteSnapshot(VersionSnapshot snapshot) {
    final dir = Directory(snapshot.snapshotDirPath);
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  }
}
