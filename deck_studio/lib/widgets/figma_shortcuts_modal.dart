import 'package:flutter/material.dart';

/// Official Figma Windows Keyboard Shortcuts Cheat Sheet Modal (Ctrl + Shift + ?)
class FigmaShortcutsModal extends StatelessWidget {
  const FigmaShortcutsModal({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 820,
        height: 600,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
                border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  const Icon(Icons.keyboard_rounded, color: Color(0xFF38BDF8), size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Figma 공식 단축키 가이드 (Windows 표준 100% 동일)',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'help.figma.com 공식 단축키 규격을 그대로 적용했습니다. (열기/닫기: Ctrl + Shift + ?)',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.count(
                padding: const EdgeInsets.all(20),
                crossAxisCount: 2,
                childAspectRatio: 1.55,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildGroup('1. 도구 (Tools)', [
                    ('V', '선택 / 이동 (Move)'),
                    ('F', '프레임 / 새 화면 추가 (Frame)'),
                    ('R', '사각형 추가 (Rectangle)'),
                    ('O', '원형 추가 (Ellipse)'),
                    ('L', '선 / 구분선 추가 (Line)'),
                    ('T', '텍스트 추가 (Text)'),
                    ('H', '손바닥 이동 툴 (Hand)'),
                    ('Shift + I', '컴포넌트 라이브러리 열기'),
                  ]),
                  _buildGroup('2. 보기 & 줌 (View & Zoom)', [
                    ('Ctrl + + / -', '확대 / 축소 (Zoom In/Out)'),
                    ('Shift + 0', '100% 실제 크기 (Zoom 100%)'),
                    ('Shift + 1', '화면에 맞추기 (Zoom to Fit)'),
                    ('Shift + 2', '선택 영역 확대 (Zoom Selection)'),
                    (r'Ctrl + \', 'UI 패널 숨기기/보이기 (집중 모드)'),
                    ('Shift + R', '눈금자 표시/숨기기 (Rulers)'),
                    ('Shift + G', '레이아웃 그리드 토글'),
                  ]),
                  _buildGroup('3. 편집 & 선택 (Edit & Layers)', [
                    ('Ctrl + Z / Ctrl + Y', '실행 취소 / 다시 실행'),
                    ('Ctrl + C / V / X / D', '복사 / 붙여넣기 / 잘라내기 / 복제'),
                    ('Ctrl + Alt + C / V', '스타일 속성 복사 / 붙여넣기'),
                    ('Ctrl + A / Esc', '전체 선택 / 선택 해제'),
                    ('Ctrl + G / Ctrl+Shift+G', '그룹 묶기 / 그룹 풀기'),
                    ('Shift + A', 'Auto Layout 묶기 / 토글'),
                    ('Ctrl + Shift + H / L', '레이어 숨기기 / 잠금 토글'),
                    ('방향키 / Shift+방향키', '1px / 10px 미세 이동'),
                  ]),
                  _buildGroup('4. 정렬 · 텍스트 · 컴포넌트', [
                    ('Alt + A / H / D', '좌 / 가로중앙 / 우 정렬'),
                    ('Alt + W / V / S', '상 / 세로중앙 / 하 정렬'),
                    ('Ctrl + ] / [', '앞으로 / 뒤로 1단계 이동'),
                    ('Ctrl + Shift + ] / [', '맨 앞으로 / 맨 뒤로 이동'),
                    ('Ctrl + B', '텍스트 굵게 (Bold) 토글'),
                    ('Ctrl + Shift + > / <', '폰트 크기 +2px / -2px'),
                    ('Ctrl + Alt + K / B', '컴포넌트 생성 / 인스턴스 분해'),
                    ('Ctrl + S', '원본 Flutter 코드 저장 (자동 백업)'),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroup(String title, List<(String, String)> items) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2229),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2E333D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, idx) {
                final (keyStr, desc) = items[idx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(desc, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11), overflow: TextOverflow.ellipsis),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                        child: Text(
                          keyStr,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
