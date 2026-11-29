import 'package:flutter/material.dart';
import '../models/deck_model.dart';

class ElementLibraryModal extends StatefulWidget {
  final ValueChanged<ElementType> onSelectType;
  final ValueChanged<DeckElement>? onAddCustomElement;

  const ElementLibraryModal({
    super.key,
    required this.onSelectType,
    this.onAddCustomElement,
  });

  @override
  State<ElementLibraryModal> createState() => _ElementLibraryModalState();
}

class _ElementLibraryModalState extends State<ElementLibraryModal> {
  int _tabIndex = 0; // 0: 기본 모바일 UI 컴포넌트, 1: 포트폴리오/차트 위젯

  void _insertPreset(DeckElement elem) {
    if (widget.onAddCustomElement != null) {
      widget.onAddCustomElement!(elem);
      Navigator.pop(context);
    } else {
      widget.onSelectType(elem.type);
      Navigator.pop(context);
    }
  }

  List<_UiPresetItem> _buildBasicUiPresets() {
    final ts = DateTime.now().microsecondsSinceEpoch;
    return [
      _UiPresetItem(
        title: '텍스트 (Text)',
        desc: '편집 가능한 제목 / 본문 / 라벨 텍스트',
        icon: Icons.text_fields_rounded,
        color: const Color(0xFF38BDF8),
        build: () => DeckElement(
          id: 'ui_text_$ts',
          type: ElementType.text,
          name: '텍스트 라벨',
          x: 180,
          y: 220,
          width: 240,
          height: 36,
          textStyle: DeckTextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
          props: {'title': '새 텍스트 입력'},
        ),
      ),
      _UiPresetItem(
        title: 'CTA 프라이머리 버튼',
        desc: '그라데이션 / 브랜드 컬러 메인 액션 버튼',
        icon: Icons.smart_button_rounded,
        color: const Color(0xFF0051FF),
        build: () => DeckElement(
          id: 'ui_btn_cta_$ts',
          type: ElementType.shape,
          name: 'CTA 버튼',
          x: 165,
          y: 300,
          width: 340,
          height: 48,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF0051FF),
            borderRadius: 14,
            borderWidth: 0,
            padding: 12,
            hasShadow: true,
          ),
          textStyle: DeckTextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
          props: {
            'isButton': true,
            'title': '시작하기',
            'btnIcon': 'arrow_forward_ios_rounded',
            'gradientColors': ['#FF0055FF', '#FF7928CA'],
          },
        ),
      ),
      _UiPresetItem(
        title: '아웃라인 보조 버튼',
        desc: '투명 배경 + 테두리 세컨더리 버튼',
        icon: Icons.crop_16_9_rounded,
        color: const Color(0xFF94A3B8),
        build: () => DeckElement(
          id: 'ui_btn_outline_$ts',
          type: ElementType.shape,
          name: '보조 버튼',
          x: 165,
          y: 360,
          width: 340,
          height: 46,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1A212E),
            borderColor: const Color(0xFF3B82F6),
            borderWidth: 1.5,
            borderRadius: 14,
            padding: 12,
          ),
          textStyle: DeckTextStyle(color: const Color(0xFF60A5FA), fontSize: 13.5, fontWeight: FontWeight.w700),
          props: {'isButton': true, 'title': '취소 / 닫기'},
        ),
      ),
      _UiPresetItem(
        title: '아이콘 버튼 / 배지 아이콘',
        desc: 'Material 60+ 아이콘 교체 가능한 원형/라운드 아이콘',
        icon: Icons.star_rounded,
        color: const Color(0xFFF59E0B),
        build: () => DeckElement(
          id: 'ui_icon_$ts',
          type: ElementType.shape,
          name: '아이콘',
          x: 200,
          y: 260,
          width: 48,
          height: 48,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1E293B),
            borderColor: const Color(0xFF334155),
            borderWidth: 1.2,
            borderRadius: 14,
            padding: 8,
          ),
          textStyle: DeckTextStyle(color: const Color(0xFF38BDF8), fontSize: 24),
          props: {'icon': 'star_rounded', 'title': ''},
        ),
      ),
      _UiPresetItem(
        title: 'UI 카드 컨테이너 (Card)',
        desc: '제목·설명·2열 키-값 행이 포함된 모바일 카드',
        icon: Icons.credit_card_rounded,
        color: const Color(0xFF8B5CF6),
        build: () => DeckElement(
          id: 'ui_card_$ts',
          type: ElementType.shape,
          name: 'UI 정보 카드',
          x: 165,
          y: 200,
          width: 340,
          height: 150,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1A212E),
            borderColor: const Color(0xFF2B3648),
            borderWidth: 1.2,
            borderRadius: 20,
            padding: 16,
            hasShadow: true,
          ),
          textStyle: DeckTextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
          props: {
            'isCard': true,
            'cardIcon': 'account_balance_wallet_rounded',
            'accentColor': '#FF0051FF',
            'title': '포트폴리오 요약 카드',
            'subtitle': '핵심 지표를 한눈에 확인하세요',
            'rows': [
              {'label': '현재 평가액', 'value': '12,450,000 원', 'valueColor': '#FF38BDF8'},
              {'label': '수익률', 'value': '+14.2%', 'valueColor': '#FF10B981'},
            ],
          },
        ),
      ),
      _UiPresetItem(
        title: '입력창 (TextField)',
        desc: '검색 / 숫자 / 텍스트 입력 폼 박스',
        icon: Icons.input_rounded,
        color: const Color(0xFF10B981),
        build: () => DeckElement(
          id: 'ui_input_$ts',
          type: ElementType.shape,
          name: '입력창 (TextField)',
          x: 165,
          y: 280,
          width: 340,
          height: 48,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF0F172A),
            borderColor: const Color(0xFF334155),
            borderWidth: 1.2,
            borderRadius: 12,
            padding: 14,
          ),
          textStyle: DeckTextStyle(color: const Color(0xFF94A3B8), fontSize: 13),
          props: {'title': '내용을 입력하세요...'},
        ),
      ),
      _UiPresetItem(
        title: '상태 배지 / 필 칩 (Badge)',
        desc: 'NEW, PRO, CORE, 상태 태그 칩',
        icon: Icons.label_rounded,
        color: const Color(0xFFEC4899),
        build: () => DeckElement(
          id: 'ui_badge_$ts',
          type: ElementType.badge,
          name: '상태 배지',
          x: 200,
          y: 200,
          width: 96,
          height: 28,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF0051FF),
            borderRadius: 16,
            borderWidth: 0,
            padding: 8,
          ),
          textStyle: DeckTextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
          props: {'badge': 'PRO VIP'},
        ),
      ),
      _UiPresetItem(
        title: 'Auto Layout 프레임 (가로/세로 묶음)',
        desc: '자식 요소를 자동 정렬하는 Figma Auto Layout 컨테이너',
        icon: Icons.view_quilt_rounded,
        color: const Color(0xFF06B6D4),
        build: () => DeckElement(
          id: 'ui_autolayout_$ts',
          type: ElementType.group,
          name: 'Auto Layout 프레임',
          x: 165,
          y: 220,
          width: 340,
          height: 120,
          autoLayoutDirection: AutoLayoutDirection.horizontal,
          autoLayoutSpacing: 12,
          autoLayoutPadding: 12,
          autoLayoutAlignment: AutoLayoutAlignment.center,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1A212E),
            borderColor: const Color(0xFF38BDF8),
            borderWidth: 1.2,
            borderRadius: 16,
            padding: 12,
          ),
          props: {},
          children: [
            DeckElement(
              id: 'al_child_1_$ts',
              type: ElementType.shape,
              name: '버튼 1',
              x: 12,
              y: 12,
              width: 145,
              height: 44,
              boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0051FF), borderRadius: 12, borderWidth: 0),
              textStyle: DeckTextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
              props: {'isButton': true, 'title': '확인'},
            ),
            DeckElement(
              id: 'al_child_2_$ts',
              type: ElementType.shape,
              name: '버튼 2',
              x: 169,
              y: 12,
              width: 145,
              height: 44,
              boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF27272A), borderRadius: 12, borderWidth: 1, borderColor: const Color(0xFF3F3F46)),
              textStyle: DeckTextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
              props: {'isButton': true, 'title': '취소'},
            ),
          ],
        ),
      ),
      _UiPresetItem(
        title: '모바일 앱바 / 헤더 (AppBar)',
        desc: '좌측 아이콘 + 제목 + 우측 액션 버튼 헤더 바',
        icon: Icons.web_asset_rounded,
        color: const Color(0xFF6366F1),
        build: () => DeckElement(
          id: 'ui_appbar_$ts',
          type: ElementType.shape,
          name: '모바일 앱바',
          x: 160,
          y: 100,
          width: 350,
          height: 52,
          boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF141923), borderRadius: 12, borderWidth: 0),
          textStyle: DeckTextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
          props: {
            'isHeaderBar': true,
            'title': '내 화면 타이틀',
            'subtitle': '서브 타이틀',
            'leadingIcon': 'arrow_back_ios_rounded',
            'actions': ['notifications_rounded', 'settings_rounded'],
          },
        ),
      ),
      _UiPresetItem(
        title: '하단 네비게이션 바 (BottomBar)',
        desc: '4개 탭 아이콘 + 라벨 모바일 바텀 탭바',
        icon: Icons.dock_rounded,
        color: const Color(0xFF14B8A6),
        build: () => DeckElement(
          id: 'ui_bottombar_$ts',
          type: ElementType.shape,
          name: '하단 탭바',
          x: 145,
          y: 800,
          width: 380,
          height: 60,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1A212E),
            borderColor: const Color(0xFF2B3648),
            borderWidth: 1,
            borderRadius: 20,
          ),
          textStyle: DeckTextStyle(color: const Color(0xFF94A3B8), fontSize: 10),
          props: {
            'isBottomBar': true,
            'accentColor': '#FF0051FF',
            'tabs': [
              {'icon': 'home_rounded', 'label': '홈'},
              {'icon': 'analytics_rounded', 'label': '분석'},
              {'icon': 'history_rounded', 'label': '기록'},
              {'icon': 'settings_rounded', 'label': '설정'},
            ],
          },
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final uiPresets = _buildBasicUiPresets();

    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 760,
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
                  const Icon(Icons.widgets_rounded, color: Color(0xFF38BDF8), size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UI 컴포넌트 & 모듈 라이브러리',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '텍스트, 버튼, 아이콘, 카드, 입력창, Auto Layout 프레임 등을 클릭 한 번으로 캔버스에 추가합니다.',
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

            // Category Tabs
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: const Color(0xFF141418),
              child: Row(
                children: [
                  _buildTabChip(0, '📱 기본 모바일 UI 컴포넌트 (${uiPresets.length})'),
                  const SizedBox(width: 8),
                  _buildTabChip(1, '📊 포트폴리오 / 차트 / 플로우차트 (8)'),
                ],
              ),
            ),

            // Grid Body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: _tabIndex == 0
                    ? GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2.7,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: uiPresets.length,
                        itemBuilder: (context, idx) {
                          final p = uiPresets[idx];
                          return InkWell(
                            onTap: () => _insertPreset(p.build()),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1F2229),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF2E333D)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: p.color.withOpacity(0.16),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(p.icon, color: p.color, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          p.title,
                                          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          p.desc,
                                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : GridView.count(
                        crossAxisCount: 2,
                        childAspectRatio: 2.6,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        children: [
                          _buildLegacyCard(context, '헤더 인디케이터 (Header)', '케이스 스터디 뱃지 및 메타데이터 상단 바', Icons.title, ElementType.header, const Color(0xFF0052FF)),
                          _buildLegacyCard(context, '핵심 헤드라인 (Text)', '2색 볼드 타이틀 및 UX 설명 카피', Icons.text_fields, ElementType.text, const Color(0xFF06B6D4)),
                          _buildLegacyCard(context, 'UX 플로우차트 (Flowchart)', '단계별 다이어그램 및 사용자 여정', Icons.account_tree_outlined, ElementType.flowchart, const Color(0xFF10B981)),
                          _buildLegacyCard(context, '디자인 시스템 토큰', '컬러 팔레트 및 타이포그래피 스케일', Icons.palette_outlined, ElementType.designTokens, const Color(0xFF8B5CF6)),
                          _buildLegacyCard(context, '목업 프레임 (Mockup)', '스마트폰/태블릿 디바이스 프레임', Icons.phone_android, ElementType.mockupPlaceholder, const Color(0xFFF59E0B)),
                          _buildLegacyCard(context, '도넛 차트 (Donut Chart)', '완성도 백분율 게이지 및 통계 칩', Icons.donut_large, ElementType.donutChart, const Color(0xFFEC4899)),
                          _buildLegacyCard(context, '규격 요약 스트립 (KPI)', '하단 4열 성과 지표 바', Icons.view_column_outlined, ElementType.kpiStrip, const Color(0xFF0284C7)),
                          _buildLegacyCard(context, '통계 카드 (Stat Card)', '하이라이트 수치 및 요약 박스', Icons.analytics_outlined, ElementType.statCard, const Color(0xFF6366F1)),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabChip(int idx, String label) {
    final active = _tabIndex == idx;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0052FF) : const Color(0xFF1F2229),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? const Color(0xFF38BDF8) : const Color(0xFF2E333D)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF94A3B8),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildLegacyCard(BuildContext context, String title, String desc, IconData icon, ElementType type, Color color) {
    return InkWell(
      onTap: () {
        widget.onSelectType(type);
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2229),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2E333D)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800), maxLines: 1),
                  const SizedBox(height: 3),
                  Text(desc, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5), maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UiPresetItem {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final DeckElement Function() build;

  _UiPresetItem({
    required this.title,
    required this.desc,
    required this.icon,
    required this.color,
    required this.build,
  });
}
