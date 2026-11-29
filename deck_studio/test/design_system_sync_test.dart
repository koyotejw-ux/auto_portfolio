import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/design_system_sync_service.dart';

void main() {
  test('Auto Design System Extract, Global Token Apply with Individual Override, and Independent DS History Rollback', () {
    final tempDir = Directory.systemTemp.createTempSync('deck_studio_ds_test_');
    try {
      final btn1 = DeckElement(
        id: 'b1',
        type: ElementType.shape,
        name: '버튼 1',
        x: 20,
        y: 100,
        width: 200,
        height: 48,
        boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0051FF), borderRadius: 12),
        props: {'isButton': true, 'title': '확인'},
      );
      final btn2 = DeckElement(
        id: 'b2',
        type: ElementType.shape,
        name: '버튼 2 (개별 수정 보호)',
        x: 20,
        y: 180,
        width: 200,
        height: 48,
        boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFFFF0055), borderRadius: 24),
        props: {'isButton': true, 'title': '삭제', 'overrideToken': true},
      );
      final btn3 = DeckElement(
        id: 'b3',
        type: ElementType.shape,
        name: '버튼 3',
        x: 20,
        y: 260,
        width: 200,
        height: 48,
        boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0051FF), borderRadius: 12),
        props: {'isButton': true, 'title': '다음'},
      );

      final project = PortfolioProject(
        title: 'DS Test',
        author: 'Tester',
        slides: [
          DeckSlide(id: 's1', title: 'Screen 1', pageNumber: 1, elements: [btn1, btn2, btn3]),
        ],
      );

      // 1. One-click Auto Extract & Component Registration
      final extractRes = DesignSystemSyncService.autoExtractAndRegister(project, projectRoot: tempDir.path);
      expect(extractRes.masterComponentsCount, equals(1));
      expect(extractRes.linkedInstancesCount, equals(2));
      expect(btn1.isComponent, isTrue);
      expect(btn3.componentId, equals(btn1.id));

      // 2. Modify Design Tokens & Apply Globally
      final tokens = extractRes.tokens;
      tokens.primaryColor = const Color(0xFF10B981);
      tokens.buttonBorderRadius = 20.0;
      tokens.fontFamily = 'Inter';

      final applyRes = DesignSystemSyncService.applyTokensToProject(
        project: project,
        tokens: tokens,
        projectRoot: tempDir.path,
        syncToFlutterCode: false,
      );

      expect(applyRes.updatedElementsCount, equals(2)); // btn1 & btn3 updated
      expect(applyRes.skippedOverridesCount, equals(1)); // btn2 protected!
      expect(btn1.boxStyle.backgroundColor, equals(const Color(0xFF10B981)));
      expect(btn3.boxStyle.borderRadius, equals(20.0));
      expect(btn2.boxStyle.backgroundColor, equals(const Color(0xFFFF0055))); // untouched!

      // 3. Independent Design System History Rollback
      final dsSnaps = DesignSystemSyncService.listDesignSystemSnapshots(projectRoot: tempDir.path);
      expect(dsSnaps.length, equals(1));

      final restored = DesignSystemSyncService.restoreDesignSystemSnapshot(dsSnaps.first);
      final restoredProj = restored['project'] as PortfolioProject?;
      expect(restoredProj, isNotNull);
      expect(restoredProj!.slides.first.elements.first.boxStyle.backgroundColor, equals(const Color(0xFF0051FF)));

      // 4. Company / Global Figma Token Naming Rules & W3C JSON / Flutter Dart Export
      tokens.namingRule = TokenNamingRule(preset: TokenNamingPreset.figmaSemantic);
      expect(DesignSystemSyncService.buildNamedTokensMap(tokens).containsKey('color/brand/primary'), isTrue);

      tokens.namingRule = TokenNamingRule(preset: TokenNamingPreset.material3);
      expect(DesignSystemSyncService.buildNamedTokensMap(tokens).containsKey('md.sys.color.primary'), isTrue);

      tokens.namingRule = TokenNamingRule(preset: TokenNamingPreset.tossTds);
      expect(DesignSystemSyncService.buildNamedTokensMap(tokens).containsKey('tds.color.primary'), isTrue);

      tokens.namingRule = TokenNamingRule(preset: TokenNamingPreset.custom, customPrefix: 'acme', separator: '-');
      expect(DesignSystemSyncService.buildNamedTokensMap(tokens).containsKey('acme-color-primary'), isTrue);

      final w3cJson = DesignSystemSyncService.exportW3cTokensJson(tokens);
      expect(w3cJson, contains('acme-color-primary'));
      expect(w3cJson, contains(r'$value'));

      final dartCode = DesignSystemSyncService.exportFlutterTokensDart(tokens);
      expect(dartCode, contains('class AppDesignTokens'));
      expect(dartCode, contains('acme-color-primary'));

      // 5. Layer Naming Rule Batch Rename & Per-Component Figma Paste-Ready SVG / Plugin Script
      final layerRule = LayerNamingRule(preset: LayerNamingPreset.atomicDesign);
      final renamedCount = DesignSystemSyncService.applyLayerNamingRuleToProject(project, layerRule);
      expect(renamedCount, equals(3));
      expect(btn1.name, equals('Atoms/Button/Primary/01'));

      final customLayerRule = LayerNamingRule(preset: LayerNamingPreset.custom, customPrefix: 'KAKAO', separator: '_');
      DesignSystemSyncService.applyLayerNamingRuleToProject(project, customLayerRule);
      expect(btn1.name, equals('KAKAO_Button_Primary_01'));

      final svg = DesignSystemSyncService.exportComponentToFigmaSvg(btn1, rule: customLayerRule);
      expect(svg, contains('<svg '));
      expect(svg, contains('id="KAKAO_Button_Primary_01"'));

      final figmaScript = DesignSystemSyncService.exportComponentToFigmaPluginScript(btn1, rule: customLayerRule);
      expect(figmaScript, contains('figma.createComponent()'));
      expect(figmaScript, contains("comp.name = 'KAKAO_Button_Primary_01'"));

      // 6. Figma Design System JSON Import (W3C & Tokens Studio nested) + Custom Token Add/Edit/Delete
      const figmaJsonSample = '''
      {
        "color": {
          "brand": { "primary": { "\$value": "#FF3B30", "\$type": "color" } },
          "status": { "warning": { "value": "#F59E0B", "type": "color" } }
        },
        "radius": {
          "card": { "\$value": "24px", "\$type": "dimension" }
        }
      }
      ''';
      final importedCount = DesignSystemSyncService.importFromFigmaJson(figmaJsonSample, tokens);
      expect(importedCount, equals(3));
      expect(tokens.primaryColor, equals(const Color(0xFFFF3B30)));
      expect(tokens.cardBorderRadius, equals(24.0));
      expect(tokens.customTokens.any((t) => t.name == 'color/status/warning' && t.value == '#F59E0B'), isTrue);

      // Edit & Delete custom token
      final warnTok = tokens.customTokens.firstWhere((t) => t.name == 'color/status/warning');
      warnTok.value = '#FBBF24';
      expect(DesignSystemSyncService.exportW3cTokensJson(tokens), contains('#FBBF24'));
      tokens.customTokens.removeWhere((t) => t.id == warnTok.id);
      expect(tokens.customTokens.any((t) => t.name == 'color/status/warning'), isFalse);
    } finally {
      tempDir.deleteSync(recursive: true);
    }
  });
}
