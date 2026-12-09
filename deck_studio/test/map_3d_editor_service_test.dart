import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/map_3d_editor_service.dart';

void main() {
  group('Map3DEditorService', () {
    test('parses chapters.json and preserves unknown extra fields on round-trip', () {
      const sampleJson = '''
{
  "schemaVersion": 1,
  "updatedAt": "2026-12-01",
  "customRootMeta": "keep-me",
  "chapters": [
    {
      "id": "ch1_mist_ridge",
      "index": 1,
      "titleKo": "챕터 1 · 안개 절벽",
      "titleEn": "Chapter 1 · Mist Cliff",
      "themeColor": "#0EA5E9",
      "skyPreset": "alpine_mist",
      "unlockCost": 0,
      "customChapterFlag": true,
      "stages": [
        {
          "id": "ch1_s1",
          "stageNumber": 1,
          "nameKo": "1층 · 산기슭",
          "nameEn": "Tier 1 · Foothill",
          "roadWidthMeters": 3.4,
          "lengthMeters": 260,
          "maxSlopeDeg": 12,
          "difficulty": 1,
          "rewardCoins": 150,
          "hazards": ["sheer_drop_right"],
          "checkpoints": 1,
          "customStageTag": "alpha",
          "waypoints": [[0, 0, 0], [0, 2, 55], [14, 7, 120]]
        }
      ]
    }
  ]
}
''';

      final doc = Map3DEditorService.loadFromJsonString(sampleJson);
      expect(doc.chapters.length, 1);
      expect(doc.chapters.first.stages.length, 1);
      final stage = doc.chapters.first.stages.first;
      expect(stage.waypoints.length, 3);
      expect(stage.waypoints[2].x, 14.0);
      expect(stage.waypoints[2].y, 7.0);
      expect(stage.waypoints[2].z, 120.0);

      final reEncoded = Map3DEditorService.encodePrettyJson(doc);
      final reparsed = Map3DEditorService.loadFromJsonString(reEncoded);
      expect(reparsed.extraFields['customRootMeta'], 'keep-me');
      expect(reparsed.chapters.first.extraFields['customChapterFlag'], true);
      expect(reparsed.chapters.first.stages.first.extraFields['customStageTag'], 'alpha');

      // Environment density & custom props round-trip
      stage.environment.treeDensity = 0.35;
      stage.environment.showWarningPosts = false;
      stage.props.add(Map3DProp(id: 'p1', kind: 'pine_tree', x: 10, y: 2, z: 50, scale: 1.5, yawDeg: 45));
      final envReparsed = Map3DEditorService.loadFromJsonString(
        Map3DEditorService.encodePrettyJson(doc),
      );
      final envStage = envReparsed.chapters.first.stages.first;
      expect(envStage.environment.treeDensity, closeTo(0.35, 0.01));
      expect(envStage.environment.showWarningPosts, isFalse);
      expect(envStage.props.length, 1);
      expect(envStage.props.first.kind, 'pine_tree');
      expect(envStage.props.first.scale, closeTo(1.5, 0.01));
    });

    test('computes accurate 3D length, max slope, Catmull-Rom spline, and height smoothing', () {
      final wps = [
        Map3DWaypoint(0, 0, 0),
        Map3DWaypoint(0, 10, 10),
        Map3DWaypoint(0, 0, 20),
      ];
      final length = Map3DEditorService.computeTotalLength(wps);
      expect(length, closeTo(28.284, 0.05));

      final maxSlope = Map3DEditorService.computeMaxSlopeDeg(wps);
      expect(maxSlope, closeTo(45.0, 0.05));

      final mid = Map3DEditorService.evalCatmullRom(wps, 0, 0.5);
      expect(mid.z, closeTo(4.375, 0.01));
      expect(mid.y, greaterThan(4.0));

      Map3DEditorService.smoothHeights(wps);
      expect(wps[1].y, closeTo(5.0, 0.01));
    });

    test('loads real cliff_edge_drive chapters.json if present on disk', () {
      final realFile = File(r'D:\097.flutter_project\cliff_edge_drive\assets\maps\chapters.json');
      if (!realFile.existsSync()) return;

      final doc = Map3DEditorService.loadFromFile(realFile.path);
      expect(doc.chapters, isNotEmpty);
      expect(doc.chapters.first.stages, isNotEmpty);
      expect(doc.chapters.first.stages.first.waypoints.length, greaterThanOrEqualTo(2));
    });
  });
}
