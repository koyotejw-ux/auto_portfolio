/* =========================================================
   CJW Portfolio Admin Custom PDF Builder Studio (Client-Side)
   Works 100% in browser on GitHub Pages & localhost via jsPDF + Canvas
   ========================================================= */
(function () {
  const STORAGE_KEY = 'cjw_custom_pdf_builder_v1';
  const ADMIN_PIN = '6276';
  const ADMIN_SESSION_KEY = 'cjw_admin_pin_verified_v1';

  const CATALOG = [
    {
      id: 'ht_wallpad',
      name: '현대HT 안드로이드 월패드',
      domain: '임베디드 OS · IoT',
      desc: '1군 건설사 차세대 스마트홈 월패드 OS 및 연동 모바일 앱',
      accent: '#F40044',
      accentLight: '#FB7185',
      pillBg: '#FFF1F4',
      defaultSlides: [1, 2, 3, 5, 6, 7, 10, 11, 12, 14],
      slides: [
        [1, '프로젝트 개요'], [2, '경쟁사 분석'], [3, '사용자 리서치 · 페르소나/여정'],
        [4, '멀티 디바이스 유스케이스'], [5, '정보 구조 (IA) 및 방문자 플로우'],
        [6, '멀티 스크린 와이어프레임'], [7, 'Adobe XD 디자인 시스템'],
        [8, '초기 런처 실행 플로우'], [9, '공통 시스템바 및 배경'],
        [10, '핵심 상용 UI · 소통/제어'], [11, '핵심 상용 UI · 냉난방/정보'],
        [12, '모바일 앱 연동 (imazu 2.0 · IoT)'], [13, '업그레이드 런처 확장'],
        [14, '건설사 B2B 확장 · 멀티 폼팩터 & UX개발팀 디렉팅'], [15, '성과 및 STAR 회고']
      ]
    },
    {
      id: 'aia_phase2',
      name: 'AIA+ 페이즈 2',
      domain: '금융 · 보험 규제 UX',
      desc: '고령자 친화 간편모드 보험·금융 모바일 서비스',
      accent: '#D31145',
      accentLight: '#FB7185',
      pillBg: '#FFF1F4',
      defaultSlides: [1, 2, 4, 5, 8, 10],
      slides: [
        [1, '프로젝트 개요'], [2, '문제 정의 및 규제 리서치'], [3, '경쟁사 벤치마킹'],
        [4, '핵심 인사이트 도출'], [5, '모드 전환 분기 플로우차트'], [6, '고령자 공식 화면설계서'],
        [7, 'Qi 디자인 시스템'], [8, '메인화면 일반 vs 고령자 비교'], [9, '납입·대출 일반 vs 고령자 비교'],
        [10, '보험료 납입 · 대출 상환 프로세스'], [11, '성과 및 회고'], [12, '라이브 프로토타입']
      ]
    },
    {
      id: 'mes_solution',
      name: 'SAM MES & ERP',
      domain: 'B2B · 스마트 팩토리',
      desc: '역할별 맞춤 화면 제공 MES·ERP 통합 생산관리 플랫폼',
      accent: '#0055FF',
      accentLight: '#60A5FA',
      pillBg: '#EFF6FF',
      defaultSlides: [1, 3, 4, 6, 7, 10],
      slides: [
        [1, '프로젝트 개요'], [2, '시장 분석 및 문제 정의'], [3, '핵심 UX 기획 · 역할별 MES+ERP 통합'],
        [4, '역할별 권한 IA · 수주~출하 플로우'], [5, '제조 5단계 UX 플로우차트'], [6, 'UI 와이어프레임 · 4대 핵심 화면 검증'],
        [7, 'B2B 멀티디바이스 디자인 시스템'], [13, '코드 기반 디자인 시스템 & 커스텀 위젯 빌더'],
        [8, '핵심 기능 · 생산 공정 스케줄러'], [9, '핵심 기능 · 품질 검사 & LOT 추적'],
        [10, 'PC·태블릿·모바일 상용 화면'], [14, '직무 권한별 4대 맞춤 대시보드'],
        [15, '견적·BOM 자동 산출 & 문서·결재 자동화'], [11, '비즈니스 임팩트 및 회고'], [12, '라이브 프로토타입 허브']
      ]
    },
    {
      id: 'land_platform',
      name: '토지개발 분석 플랫폼',
      domain: 'B2B · 프롭테크',
      desc: '지번 입력 원클릭 토지 규제·사업성 분석 웹·모바일',
      accent: '#059669',
      accentLight: '#34D399',
      pillBg: '#ECFDF5',
      defaultSlides: [1, 8, 11],
      slides: [
        [1, '프로젝트 개요'], [2, '문제 정의 및 리서치'], [3, '타깃 페르소나'],
        [4, '사용자 여정 및 인사이트'], [5, '정보 구조 (IA)'], [6, '와이어프레임 설계'],
        [7, '디자인 시스템 및 토큰'], [8, '핵심 기능 · GIS 토지 분석'], [9, '핵심 기능 · 시설 배치 및 공사비'],
        [10, '핵심 기능 · 운영비 및 수익성'], [11, '모바일 6대 핵심 화면'], [12, '성과 및 STAR 회고']
      ]
    },
    {
      id: 'zeropass',
      name: '체크앤페이',
      domain: '핀테크 · 수납 자동화',
      desc: '학원 원터치 출결 키오스크 및 수납 자동화 앱',
      accent: '#0D9488',
      accentLight: '#2DD4BF',
      pillBg: '#F0FDFA',
      defaultSlides: [1, 2, 4, 5, 10],
      slides: [
        [1, '프로젝트 개요'], [2, '시장 분석 및 문제 정의'], [3, '타깃 페르소나'],
        [4, '정보 구조 (IA)'], [5, '핵심 사용자 플로우'], [6, '와이어프레임 설계'],
        [7, '디자인 시스템'], [8, '핵심 기능 · 1초 출결 키오스크'], [9, '핵심 기능 · 스마트 수납 장부'],
        [10, '모바일 상용 화면'], [11, '비즈니스 임팩트 및 회고'], [12, '라이브 프로토타입 허브']
      ]
    },
    {
      id: 'ftmt',
      name: '포춘매치',
      domain: '라이프스타일 · 앱',
      desc: '오행 레이더 차트 기반 사주·궁합 라이프스타일 앱',
      accent: '#7C3AED',
      accentLight: '#FACC15',
      pillBg: '#F5F3FF',
      defaultSlides: [1, 7, 8, 10],
      slides: [
        [1, '프로젝트 개요'], [2, '시장 분석 및 문제 정의'], [3, '페르소나 및 여정'],
        [4, '정보 구조 (IA)'], [5, '핵심 사용자 플로우'], [6, '와이어프레임'],
        [7, '다크 모드 디자인 시스템'], [8, '데이터 시각화 · 오행 레이더'], [9, '핵심 기능 · 정밀 궁합 엔진'],
        [10, '모바일 상용 화면'], [11, '비즈니스 임팩트 및 회고'], [12, '라이브 프로토타입 허브']
      ]
    },
    {
      id: 'smart_dca',
      name: '스마트 물타기 계산기',
      domain: '금융 · AI 퀀트 앱',
      desc: 'AI 음성 입력 지원 주식 평단가·목표가 계산 앱',
      accent: '#0066FF',
      accentLight: '#60A5FA',
      pillBg: '#EFF6FF',
      defaultSlides: [1, 8, 10],
      slides: [
        [1, '프로젝트 개요'], [2, '사용자 리서치'], [3, '페르소나 및 여정'],
        [4, '정보 구조 (IA)'], [5, '사용자 플로우'], [6, '와이어프레임'],
        [7, '디자인 시스템'], [8, 'AI UX · 0.2초 음성 입력'], [9, '목표 평단가 역산 엔진'],
        [10, '모바일 상용 화면'], [11, '성과 및 회고'], [12, '라이브 프로토타입 허브']
      ]
    },
    {
      id: 'korea_history_quiz',
      name: '대한국사 (Korea History Quiz)',
      domain: '에듀테크 · 모바일 앱',
      desc: '한능검 심화 기출 풀이 및 오답 볼트 에듀테크 앱',
      accent: '#1D4ED8',
      accentLight: '#60A5FA',
      pillBg: '#EFF6FF',
      defaultSlides: [1, 7, 10],
      slides: Array.from({ length: 12 }, (_, i) => [i + 1, `슬라이드 ${String(i + 1).padStart(2, '0')}`])
    },
    {
      id: 'soulark_game',
      name: '소울아크 (SOULARK) 게임 UX/UI',
      domain: '게임 UX/UI · Unity3D',
      desc: '수집형 모바일 RPG 인게임 GUI·UX/UI 전담 및 Unity3D UGUI 프리팹 구축',
      accent: '#00C6FF',
      accentLight: '#38BDF8',
      pillBg: '#E0F2FE',
      defaultSlides: [1, 3, 4, 5, 6, 7],
      slides: [
        [1, '프로젝트 개요 (Hero Cover)'], [2, '프로젝트 개요 & 문제 정의'],
        [3, '정보 구조(IA) & 핵심 게임 루프'], [4, '게임 디자인 시스템'],
        [5, 'Unity3D UGUI & 프리팹 파이프라인'], [6, '핵심 UI · 전투 화면 (6대 화면)'],
        [7, '핵심 UI · 월드 & 보스 레이드 (6대 화면)'], [8, '핵심 UI · 메타 컨텐츠 (6대 화면)'],
        [9, '비즈니스 임팩트 & STAR 회고']
      ]
    },
    {
      id: 'nexon_game_uxui',
      name: '넥슨 & 엔도어즈 게임 UX/UI · 3D',
      domain: '게임 UX/UI · 3D · BI',
      desc: '영웅시대30 리브랜딩 · OX? OX! UGUI 모션 · B Project 3D · SRPG/BI',
      accent: '#00A8FF',
      accentLight: '#38BDF8',
      pillBg: '#E0F2FE',
      defaultSlides: [1, 3, 4, 6, 7, 9],
      slides: [
        [1, '프로젝트 개요 (Hero Cover)'], [2, '프로젝트 개요 & 멀티 장르 전략'],
        [3, '영웅시대30 디자인 시스템'], [4, '영웅시대30 리브랜딩 (Before → After)'],
        [5, '영웅시대30 리브랜딩 6대 화면'], [6, 'OX? OX! 디자인 시스템'],
        [7, 'OX? OX! 인터랙션 애니메이션 & UGUI'], [8, 'OX? OX! 6대 핵심 개발 화면'],
        [9, 'B Project 3D · 신규 SRPG · 프로야구 2K BI'], [10, '성과 지표 & STAR 회고']
      ]
    },
    {
      id: 'fifa_online3_app',
      name: '피파온라인3 모바일 컴패니언 앱',
      domain: '모바일 앱 · 게임 소셜',
      desc: '피파온라인3 원형 레이더 소셜 허브 및 5대 핵심 모바일 UX/UI',
      accent: '#14B8A6',
      accentLight: '#2DD4BF',
      pillBg: '#F0FDFA',
      defaultSlides: [1, 3, 4],
      slides: [
        [1, '프로젝트 개요 (Hero Cover)'], [2, '프로젝트 개요 & UX 아키텍처'],
        [3, '모바일 디자인 시스템'], [4, '핵심 5대 모바일 화면'], [5, '성과 지표 & STAR 회고']
      ]
    },
    {
      id: 'hero30_web',
      name: '영웅시대30 공식 포털 (Parallax 웹)',
      domain: '인터랙티브 웹 · 모션',
      desc: 'DATA 기반 Flash AS3.0 3-Layer Z축 Parallax Scroll 인터랙티브 웹',
      accent: '#F5A623',
      accentLight: '#FBBF24',
      pillBg: '#FFFBEB',
      defaultSlides: [1, 3],
      slides: [
        [1, '프로젝트 개요 (Hero Cover)'], [2, '인터랙티브 UX 전략 & 아키텍처'],
        [3, '3-Layer Parallax 레이어 분해'], [4, '성과 지표 & STAR 회고']
      ]
    },
    {
      id: 'nexon_promotion',
      name: '넥슨 글로벌 프로모션 (11대 IP)',
      domain: '게임 · 온·오프라인 프로모션',
      desc: '운영 웹·배너 프로세스부터 11대 게임 런칭·업데이트·랩핑 버스 프로모션 아카이브',
      accent: '#0068B3',
      accentLight: '#38BDF8',
      pillBg: '#EFF6FF',
      defaultSlides: [1, 2, 3, 12, 13, 14],
      slides: [
        [1, '01. 히어로 커버 (11대 IP)'],
        [2, '02. 운영 웹사이트 리뉴얼 프로세스'],
        [3, '03. 운영 프로모션 5단 계층 정의'],
        [4, '04. 영웅시대 메인 & 4대 캠페인'],
        [5, '05. 클로저스 CBT & 라이브 이벤트'],
        [6, '06. 엘소드 업데이트 & 한정 아바타'],
        [7, '07. 크레이지아케이드 12주년 & 능력시험'],
        [8, '08. 카트라이더 시즌 캠페인'],
        [9, '09. 바람의나라 서버통합 & 대격돌'],
        [10, '10. 테일즈위버 에피소드 & 10주년'],
        [11, '11. 피파온라인3 스포츠 & 결제 UI'],
        [12, '12. 에버플래닛 4대 이벤트 & 배너'],
        [13, '13. 삼국지를 품다 웹 & 랩핑 버스'],
        [14, '14. 군주 온라인 5대 캠페인'],
        [15, '15. 성과 & STAR 회고']
      ]
    },
    {
      id: 'nexon_closers',
      name: '넥슨 클로저스 웹 UX',
      domain: '게임 · 브랜드 사이트',
      desc: '클로저스 공식 브랜드 웹 및 커뮤니티 UX 리뉴얼',
      accent: '#7C3AED',
      accentLight: '#A78BFA',
      pillBg: '#F5F3FF',
      defaultSlides: [1, 4, 7],
      slides: Array.from({ length: 8 }, (_, i) => [i + 1, `슬라이드 ${String(i + 1).padStart(2, '0')}`])
    },
    {
      id: 'ynk_korea',
      name: 'YNK 코리아 서비스 UX/UI',
      domain: '게임 · 웹게임 · 포털',
      desc: '로한 시공의 탑(AS3.0·3D), 4대 게임 포털 리뉴얼, 스팅 플래시 미니게임 & 프로모션',
      accent: '#10B981',
      accentLight: '#34D399',
      pillBg: '#ECFDF5',
      defaultSlides: [1, 2, 3, 4, 5, 6],
      slides: [
        [1, '01. 히어로 커버 (4대 라이브 게임)'],
        [2, '02. 로한 시공의 탑 UI 시스템 정의'],
        [3, '03. AS3.0 인터랙션 & 3D 주사위 모션'],
        [4, '04. 로한 AS-IS→TO-BE & 4대 게임 포털'],
        [5, '05. 마이크로 티저 & 플래시 미니게임'],
        [6, '06. 전면 & 컨텐츠 프로모션 5종'],
        [7, '07. 성과 & STAR 회고']
      ]
    },
    {
      id: 'agency_web_3d',
      name: 'BM소프트 / CND UX/UI · 3D',
      domain: '에이전시 · 기업 웹 · 3D 인테리어',
      desc: 'WAPL e-Sports, 기업·브랜드 웹 12종, 인테리어 3D 투시도 4종 & 간판/WALL 광고',
      accent: '#6366F1',
      accentLight: '#38BDF8',
      pillBg: '#EEF2FF',
      defaultSlides: [1, 2, 3, 4],
      slides: [
        [1, '01. 히어로 커버 (BM소프트 / CND)'],
        [2, '02. e-Sports & 사업부 포털 6종'],
        [3, '03. 기업 · 브랜드 · 웹진 6종'],
        [4, '04. 3D 인테리어 4종 & 간판·WALL 광고'],
        [5, '05. 성과 & STAR 회고']
      ]
    }
  ];

  const PRESETS = {
    lead: {
      name: 'Jaewoong_Jung_Portfolio_2026.pdf',
      order: ['ht_wallpad', 'aia_phase2', 'mes_solution', 'land_platform', 'zeropass', 'ftmt', 'smart_dca'],
      enabled: ['ht_wallpad', 'aia_phase2', 'mes_solution', 'land_platform', 'zeropass', 'ftmt', 'smart_dca']
    },
    app: {
      name: 'Jaewoong_Jung_Portfolio_App_2026.pdf',
      order: ['zeropass', 'ftmt', 'smart_dca', 'mes_solution', 'aia_phase2', 'land_platform', 'ht_wallpad'],
      enabled: ['zeropass', 'ftmt', 'smart_dca', 'mes_solution', 'aia_phase2', 'land_platform', 'ht_wallpad']
    },
    all: {
      name: 'Jaewoong_Jung_Portfolio_Full_2026.pdf',
      order: CATALOG.map(p => p.id),
      enabled: CATALOG.map(p => p.id)
    }
  };

  let state = null;
  let expandedIds = new Set();
  let dragSrcIdx = null;

  function buildStateFromPreset(presetKey) {
    const preset = PRESETS[presetKey] || PRESETS.lead;
    const catMap = Object.fromEntries(CATALOG.map(c => [c.id, c]));
    const fullOrder = [...preset.order, ...CATALOG.map(c => c.id).filter(id => !preset.order.includes(id))];
    return {
      includeCover: true,
      includeIndex: true,
      unifyChrome: true,
      quality: '1600',
      filename: preset.name,
      projects: fullOrder.map(id => {
        const c = catMap[id];
        const isOn = preset.enabled.includes(id);
        return {
          id,
          enabled: isOn,
          slides: c.slides.map(([num, label]) => ({
            num,
            label,
            enabled: isOn ? c.defaultSlides.includes(num) : false
          }))
        };
      })
    };
  }

  function loadState() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && Array.isArray(parsed.projects) && parsed.projects.length === CATALOG.length) {
          return parsed;
        }
      }
    } catch (_) { }
    return buildStateFromPreset('lead');
  }

  function saveState() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (_) { }
  }

  function getCatalog(id) {
    return CATALOG.find(c => c.id === id);
  }

  function computePlan() {
    const items = [];
    let p = 1;
    if (state.includeCover) {
      items.push({ type: 'cover', page: p++, label: '표지 (CJW 다크 커버)' });
    }
    const indexSlot = state.includeIndex ? { type: 'index', page: p++, label: 'Case Studies 목차 (자동 생성)' } : null;
    if (indexSlot) items.push(indexSlot);

    const projectSummaries = [];
    let projSeq = 1;
    for (const proj of state.projects) {
      if (!proj.enabled) continue;
      const activeSlides = proj.slides.filter(s => s.enabled);
      if (activeSlides.length === 0) continue;
      const cat = getCatalog(proj.id);
      const startPage = p;
      const numStr = String(projSeq++).padStart(2, '0');
      for (const s of activeSlides) {
        items.push({
          type: 'slide',
          page: p++,
          projId: proj.id,
          projNum: numStr,
          projName: cat.name,
          projDomain: cat.domain,
          projDesc: cat.desc,
          accent: cat.accent,
          accentLight: cat.accentLight,
          pillBg: cat.pillBg,
          slideNum: s.num,
          slideLabel: s.label,
          src: `${proj.id}/behance_slides/slide_${String(s.num).padStart(2, '0')}.png`
        });
      }
      projectSummaries.push({
        num: numStr,
        id: proj.id,
        name: cat.name,
        desc: cat.desc,
        startPage,
        endPage: p - 1,
        count: activeSlides.length
      });
    }
    return { items, totalPages: items.length, projectSummaries };
  }

  function renderStudio() {
    const listEl = document.getElementById('pdfProjectsList');
    const summaryEl = document.getElementById('pdfSummaryList');
    const totalEl = document.getElementById('pdfTotalCount');
    const exportBtn = document.getElementById('pdfExportBtn');
    if (!listEl) return;

    const plan = computePlan();
    listEl.innerHTML = '';

    let activeOrder = 0;
    state.projects.forEach((proj, idx) => {
      const cat = getCatalog(proj.id);
      const selCount = proj.enabled ? proj.slides.filter(s => s.enabled).length : 0;
      const orderLabel = proj.enabled && selCount > 0 ? String(++activeOrder).padStart(2, '0') : '--';
      const isExpanded = expandedIds.has(proj.id);

      const card = document.createElement('div');
      card.className = `pdf-proj-card ${proj.enabled && selCount > 0 ? 'active' : ''}`;
      card.draggable = true;
      card.dataset.idx = idx;

      card.addEventListener('dragstart', e => {
        dragSrcIdx = idx;
        card.classList.add('dragging');
        e.dataTransfer.effectAllowed = 'move';
      });
      card.addEventListener('dragend', () => {
        card.classList.remove('dragging');
        document.querySelectorAll('.pdf-proj-card.drag-over').forEach(el => el.classList.remove('drag-over'));
      });
      card.addEventListener('dragover', e => {
        e.preventDefault();
        if (dragSrcIdx !== null && dragSrcIdx !== idx) card.classList.add('drag-over');
      });
      card.addEventListener('dragleave', () => card.classList.remove('drag-over'));
      card.addEventListener('drop', e => {
        e.preventDefault();
        card.classList.remove('drag-over');
        if (dragSrcIdx === null || dragSrcIdx === idx) return;
        const [moved] = state.projects.splice(dragSrcIdx, 1);
        state.projects.splice(idx, 0, moved);
        dragSrcIdx = null;
        saveState();
        renderStudio();
      });

      card.innerHTML = `
        <div class="pdf-proj-head">
          <span class="pdf-drag-handle" title="드래그하여 순서 변경">⋮⋮</span>
          <input type="checkbox" class="pdf-proj-check" ${proj.enabled ? 'checked' : ''} aria-label="${cat.name} 포함">
          <span class="pdf-proj-num">${orderLabel}</span>
          <div class="pdf-proj-info">
            <div class="pdf-proj-name">
              <span>${cat.name}</span>
              <span class="pdf-count-pill">${selCount} / ${proj.slides.length}p</span>
            </div>
            <div class="pdf-proj-desc">${cat.desc}</div>
          </div>
          <div class="pdf-proj-actions">
            <button type="button" class="pdf-icon-btn btn-up" title="위로 이동" ${idx === 0 ? 'disabled' : ''}>▲</button>
            <button type="button" class="pdf-icon-btn btn-down" title="아래로 이동" ${idx === state.projects.length - 1 ? 'disabled' : ''}>▼</button>
            <button type="button" class="pdf-icon-btn btn-expand">${isExpanded ? '접기 ▴' : '페이지 선택 ▾'}</button>
          </div>
        </div>
        <div class="pdf-slides-drawer ${isExpanded ? 'open' : ''}">
          <div class="pdf-drawer-tools">
            <span>슬라이드 개별 선택 및 순서 변경 (◀ / ▶)</span>
            <div class="pdf-drawer-btns">
              <button type="button" class="pdf-mini-btn btn-sel-core">추천만</button>
              <button type="button" class="pdf-mini-btn btn-sel-all">전체 선택</button>
              <button type="button" class="pdf-mini-btn btn-sel-none">해제</button>
            </div>
          </div>
          <div class="pdf-slides-grid"></div>
        </div>
      `;

      // Bind project events
      card.querySelector('.pdf-proj-check').addEventListener('change', e => {
        proj.enabled = e.target.checked;
        if (proj.enabled && proj.slides.every(s => !s.enabled)) {
          proj.slides.forEach(s => { s.enabled = cat.defaultSlides.includes(s.num); });
        }
        saveState();
        renderStudio();
      });
      card.querySelector('.btn-up').addEventListener('click', () => {
        if (idx > 0) {
          [state.projects[idx - 1], state.projects[idx]] = [state.projects[idx], state.projects[idx - 1]];
          saveState();
          renderStudio();
        }
      });
      card.querySelector('.btn-down').addEventListener('click', () => {
        if (idx < state.projects.length - 1) {
          [state.projects[idx + 1], state.projects[idx]] = [state.projects[idx], state.projects[idx + 1]];
          saveState();
          renderStudio();
        }
      });
      card.querySelector('.btn-expand').addEventListener('click', () => {
        if (expandedIds.has(proj.id)) expandedIds.delete(proj.id);
        else expandedIds.add(proj.id);
        renderStudio();
      });

      if (isExpanded) {
        card.querySelector('.btn-sel-core').addEventListener('click', () => {
          proj.enabled = true;
          proj.slides.forEach(s => { s.enabled = cat.defaultSlides.includes(s.num); });
          saveState();
          renderStudio();
        });
        card.querySelector('.btn-sel-all').addEventListener('click', () => {
          proj.enabled = true;
          proj.slides.forEach(s => { s.enabled = true; });
          saveState();
          renderStudio();
        });
        card.querySelector('.btn-sel-none').addEventListener('click', () => {
          proj.slides.forEach(s => { s.enabled = false; });
          proj.enabled = false;
          saveState();
          renderStudio();
        });

        const grid = card.querySelector('.pdf-slides-grid');
        proj.slides.forEach((s, sIdx) => {
          const item = document.createElement('div');
          item.className = `pdf-slide-item ${proj.enabled && s.enabled ? 'selected' : ''}`;
          const imgPath = `${proj.id}/behance_slides/slide_${String(s.num).padStart(2, '0')}.png`;
          item.innerHTML = `
            <div class="pdf-slide-thumb-wrap">
              <img class="pdf-slide-thumb" src="${imgPath}" alt="${s.label}" loading="lazy">
              <span class="pdf-slide-num-tag">${String(s.num).padStart(2, '0')}</span>
            </div>
            <div class="pdf-slide-foot">
              <label class="pdf-slide-label">
                <input type="checkbox" ${proj.enabled && s.enabled ? 'checked' : ''}>
                <span title="${s.label}">${s.label}</span>
              </label>
              <div class="pdf-slide-move">
                <button type="button" class="m-left" title="앞으로" ${sIdx === 0 ? 'disabled' : ''}>◀</button>
                <button type="button" class="m-right" title="뒤로" ${sIdx === proj.slides.length - 1 ? 'disabled' : ''}>▶</button>
              </div>
            </div>
          `;
          const toggleSlide = checked => {
            s.enabled = checked;
            if (checked) proj.enabled = true;
            else if (proj.slides.every(x => !x.enabled)) proj.enabled = false;
            saveState();
            renderStudio();
          };
          item.querySelector('.pdf-slide-thumb-wrap').addEventListener('click', () => toggleSlide(!(proj.enabled && s.enabled)));
          item.querySelector('input[type="checkbox"]').addEventListener('change', e => toggleSlide(e.target.checked));
          item.querySelector('.m-left').addEventListener('click', () => {
            if (sIdx > 0) {
              [proj.slides[sIdx - 1], proj.slides[sIdx]] = [proj.slides[sIdx], proj.slides[sIdx - 1]];
              saveState();
              renderStudio();
            }
          });
          item.querySelector('.m-right').addEventListener('click', () => {
            if (sIdx < proj.slides.length - 1) {
              [proj.slides[sIdx + 1], proj.slides[sIdx]] = [proj.slides[sIdx], proj.slides[sIdx + 1]];
              saveState();
              renderStudio();
            }
          });
          grid.appendChild(item);
        });
      }

      listEl.appendChild(card);
    });

    // Render Right Summary
    totalEl.textContent = `총 ${plan.totalPages}페이지`;
    summaryEl.innerHTML = '';
    if (state.includeCover) {
      summaryEl.innerHTML += `<div class="pdf-summary-row"><span>표지 · CJW 다크 커버</span><span class="pg">01</span></div>`;
    }
    if (state.includeIndex) {
      const idxPg = state.includeCover ? '02' : '01';
      summaryEl.innerHTML += `<div class="pdf-summary-row"><span>목차 · Case Studies (자동)</span><span class="pg">${idxPg}</span></div>`;
    }
    plan.projectSummaries.forEach(ps => {
      const range = ps.startPage === ps.endPage
        ? String(ps.startPage).padStart(2, '0')
        : `${String(ps.startPage).padStart(2, '0')}—${String(ps.endPage).padStart(2, '0')}`;
      summaryEl.innerHTML += `<div class="pdf-summary-row"><span>${ps.num}. ${ps.name} (${ps.count}p)</span><span class="pg">${range}</span></div>`;
    });
    if (plan.totalPages === 0) {
      summaryEl.innerHTML = `<div style="color:#64748b;font-size:12px;padding:6px;">선택된 페이지가 없습니다.</div>`;
    }

    exportBtn.disabled = plan.totalPages === 0;
    document.getElementById('optCover').checked = state.includeCover;
    document.getElementById('optIndex').checked = state.includeIndex;
    document.getElementById('optChrome').checked = state.unifyChrome;
    document.getElementById('pdfQualitySelect').value = state.quality;
    document.getElementById('pdfFilenameInput').value = state.filename;
  }

  function loadImage(src) {
    return new Promise((resolve, reject) => {
      const img = new Image();
      img.crossOrigin = 'anonymous';
      img.onload = () => resolve(img);
      img.onerror = () => reject(new Error('이미지 로드 실패: ' + src));
      img.src = src;
    });
  }

  function drawRoundedRect(ctx, x, y, w, h, r) {
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.arcTo(x + w, y, x + w, y + h, r);
    ctx.arcTo(x + w, y + h, x, y + h, r);
    ctx.arcTo(x, y + h, x, y, r);
    ctx.arcTo(x, y, x + w, y, r);
    ctx.closePath();
  }

  function isDarkPixel(ctx, x, y) {
    const d = ctx.getImageData(x, y, 1, 1).data;
    return (0.299 * d[0] + 0.587 * d[1] + 0.114 * d[2]) < 128;
  }

  function renderIndexCanvas(canvas, coverImg, plan) {
    const W = 1920, H = 1080;
    canvas.width = W;
    canvas.height = H;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#00070D';
    ctx.fillRect(0, 0, W, H);

    // Subtle blended polygonal constellation on right (matches slide_02.png)
    if (coverImg) {
      ctx.save();
      ctx.globalAlpha = 0.22;
      ctx.drawImage(coverImg, coverImg.width * 0.4, 0, coverImg.width * 0.6, coverImg.height, 760, 0, 1160, H);
      ctx.restore();
      const grad = ctx.createLinearGradient(760, 0, 1080, 0);
      grad.addColorStop(0, '#00070D');
      grad.addColorStop(1, 'rgba(0,7,13,0)');
      ctx.fillStyle = grad;
      ctx.fillRect(760, 0, 340, H);
    }

    // Left Pure Typographic Anchor
    ctx.textBaseline = 'top';
    ctx.textAlign = 'left';
    ctx.fillStyle = '#F8FBFF';
    ctx.font = '700 48px Pretendard, sans-serif';
    ctx.fillText('Case Studies', 110, 212);

    ctx.fillStyle = '#647A92';
    ctx.font = '400 17px Pretendard, sans-serif';
    ctx.fillText(`${plan.projectSummaries.length} Projects  ·  ${plan.totalPages} Pages`, 110, 278);

    // Right Dynamic Project List
    const rx = 540;
    const count = Math.max(1, plan.projectSummaries.length);
    const maxListH = 710;
    const rowH = Math.min(98, Math.floor(maxListH / count));
    const startY = Math.max(160, Math.floor((960 - rowH * count) / 2));

    plan.projectSummaries.forEach((ps, i) => {
      const ry = startY + i * rowH;
      const cy = ry + rowH / 2;

      ctx.strokeStyle = '#12283E';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(rx, ry);
      ctx.lineTo(1810, ry);
      ctx.stroke();

      ctx.textBaseline = 'middle';
      ctx.textAlign = 'left';
      ctx.fillStyle = '#38BDF8';
      ctx.font = '600 18px Pretendard, sans-serif';
      ctx.fillText(ps.num, rx, cy);

      ctx.fillStyle = '#F8FBFF';
      ctx.font = '600 25px Pretendard, sans-serif';
      ctx.fillText(ps.name, rx + 60, cy);

      ctx.fillStyle = '#9CB0C6';
      ctx.font = '300 17px Pretendard, sans-serif';
      ctx.fillText(ps.desc, 1040, cy);

      const range = ps.startPage === ps.endPage
        ? String(ps.startPage).padStart(2, '0')
        : `${String(ps.startPage).padStart(2, '0')} — ${String(ps.endPage).padStart(2, '0')}`;
      ctx.textAlign = 'right';
      ctx.fillStyle = '#647A92';
      ctx.font = '400 17px Pretendard, sans-serif';
      ctx.fillText(range, 1810, cy);
    });

    const endY = startY + count * rowH;
    ctx.strokeStyle = '#12283E';
    ctx.beginPath();
    ctx.moveTo(rx, endY);
    ctx.lineTo(1810, endY);
    ctx.stroke();

    // Master Footer
    drawMasterFooterCanvas(ctx, plan.items.find(x => x.type === 'index').page, plan.totalPages, '정재웅 포트폴리오', `${plan.projectSummaries.length}대 핵심 프로젝트 커스텀 (${plan.totalPages}페이지)`, '#38BDF8', true);
  }

  function drawMasterFooterCanvas(ctx, pageNum, totalPages, leftBold, leftSub, accent, darkMode) {
    ctx.strokeStyle = darkMode ? '#283244' : '#E2E8F0';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(100, 995);
    ctx.lineTo(1820, 995);
    ctx.stroke();

    ctx.textBaseline = 'middle';
    ctx.textAlign = 'left';
    ctx.font = '700 15px Pretendard, sans-serif';
    ctx.fillStyle = accent;
    ctx.fillText(leftBold, 100, 1020);
    const wb = ctx.measureText(leftBold).width;

    ctx.font = '500 14.5px Pretendard, sans-serif';
    ctx.fillStyle = '#94A3B8';
    ctx.fillText(`·   ${leftSub}`, 100 + wb + 14, 1020);

    ctx.textAlign = 'right';
    ctx.font = '700 15px Pretendard, sans-serif';
    ctx.fillStyle = darkMode ? '#CBD5E1' : '#64748B';
    ctx.fillText(`${String(pageNum).padStart(2, '0')} / ${String(totalPages).padStart(2, '0')}`, 1820, 1020);
  }

  function applyUnifiedChrome(ctx, item, totalPages) {
    const topDark = isDarkPixel(ctx, 40, 20);
    const topPixel = ctx.getImageData(40, 20, 1, 1).data;
    const topBg = `rgb(${topPixel[0]},${topPixel[1]},${topPixel[2]})`;

    // 1) Unified Master Header Strip
    ctx.fillStyle = topBg;
    ctx.fillRect(80, 42, 1760, 60);
    ctx.strokeStyle = topDark ? '#283244' : '#E2E8F0';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(100, 48);
    ctx.lineTo(1820, 48);
    ctx.stroke();

    const pillTxt = `${item.projNum} ${item.projName}  ·  ${item.slideLabel}`;
    ctx.font = '700 14px Pretendard, sans-serif';
    const tw = ctx.measureText(pillTxt).width;
    const bw = tw + 26;
    const acTop = topDark ? item.accentLight : item.accent;
    drawRoundedRect(ctx, 100, 65, bw, 26, 13);
    ctx.fillStyle = topDark ? '#1E2638' : item.pillBg;
    ctx.fill();
    ctx.strokeStyle = acTop;
    ctx.lineWidth = 1;
    ctx.stroke();

    ctx.textBaseline = 'middle';
    ctx.textAlign = 'center';
    ctx.fillStyle = acTop;
    ctx.fillText(pillTxt, 100 + bw / 2, 78);

    ctx.textAlign = 'right';
    ctx.font = '600 14px Pretendard, sans-serif';
    ctx.fillStyle = '#94A3B8';
    ctx.fillText(item.projDomain, 1820, 78);

    // 2) Unified Master Footer Strip
    const botDark = isDarkPixel(ctx, 40, 1045);
    const botPixel = ctx.getImageData(40, 1045, 1, 1).data;
    ctx.fillStyle = `rgb(${botPixel[0]},${botPixel[1]},${botPixel[2]})`;
    ctx.fillRect(0, 990, 1920, 90);
    const acBot = botDark ? item.accentLight : item.accent;
    drawMasterFooterCanvas(ctx, item.page, totalPages, `${item.projNum}. ${item.projName}`, item.projDesc, acBot, botDark);
  }

  async function generateCustomPDF() {
    if (!window.jspdf || !window.jspdf.jsPDF) {
      alert('PDF 라이브러리(jsPDF)를 불러오는 중입니다. 잠시 후 다시 시도해 주세요.');
      return;
    }
    const plan = computePlan();
    if (plan.totalPages === 0) return;

    const btn = document.getElementById('pdfExportBtn');
    const progWrap = document.getElementById('pdfProgressWrap');
    const progFill = document.getElementById('pdfProgressFill');
    const progText = document.getElementById('pdfProgressText');

    btn.disabled = true;
    progWrap.classList.add('show');
    progFill.style.width = '2%';
    progText.textContent = '폰트 및 리소스 준비 중...';

    try {
      if (document.fonts && document.fonts.ready) {
        await document.fonts.ready;
      }

      const outW = state.quality === '1920' ? 1920 : 1600;
      const outH = state.quality === '1920' ? 1080 : 900;
      const jpegQ = state.quality === '1920' ? 0.88 : 0.84;

      const workCanvas = document.createElement('canvas');
      workCanvas.width = 1920;
      workCanvas.height = 1080;
      const workCtx = workCanvas.getContext('2d', { willReadFrequently: true });

      const outCanvas = document.createElement('canvas');
      outCanvas.width = outW;
      outCanvas.height = outH;
      const outCtx = outCanvas.getContext('2d');

      let coverImg = null;
      if (state.includeCover || state.includeIndex) {
        try {
          coverImg = await loadImage('enterprise_portfolio/assets/cover_cjw.jpg');
        } catch (_) { }
      }

      const { jsPDF } = window.jspdf;
      const doc = new jsPDF({
        orientation: 'landscape',
        unit: 'px',
        format: [outW, outH],
        hotfixes: ['px_scaling'],
        compress: true
      });

      for (let i = 0; i < plan.items.length; i++) {
        const item = plan.items[i];
        const pct = Math.round(((i + 1) / plan.items.length) * 100);
        progFill.style.width = `${pct}%`;
        progText.textContent = `[${i + 1} / ${plan.items.length}] ${item.type === 'slide' ? `${item.projName} · ${item.slideLabel}` : item.label} 처리 중...`;

        workCtx.clearRect(0, 0, 1920, 1080);

        if (item.type === 'cover') {
          if (coverImg) {
            workCtx.drawImage(coverImg, 0, 0, 1920, 1080);
          } else {
            workCtx.fillStyle = '#00070D';
            workCtx.fillRect(0, 0, 1920, 1080);
          }
        } else if (item.type === 'index') {
          renderIndexCanvas(workCanvas, coverImg, plan);
        } else {
          const slideImg = await loadImage(item.src);
          workCtx.drawImage(slideImg, 0, 0, 1920, 1080);
          if (state.unifyChrome) {
            applyUnifiedChrome(workCtx, item, plan.totalPages);
          }
        }

        outCtx.clearRect(0, 0, outW, outH);
        outCtx.drawImage(workCanvas, 0, 0, outW, outH);
        const dataUrl = outCanvas.toDataURL('image/jpeg', jpegQ);

        if (i > 0) doc.addPage([outW, outH], 'landscape');
        doc.addImage(dataUrl, 'JPEG', 0, 0, outW, outH, undefined, 'FAST');

        // Yield to UI thread so progress bar renders smoothly
        await new Promise(r => setTimeout(r, 15));
      }

      const fname = (state.filename || 'Jaewoong_Jung_Custom_Portfolio_2026.pdf').trim();
      doc.save(fname.toLowerCase().endsWith('.pdf') ? fname : `${fname}.pdf`);
      progText.textContent = `완료! ${plan.totalPages}페이지 PDF 다운로드가 시작되었습니다.`;
    } catch (err) {
      console.error(err);
      alert('PDF 생성 중 오류가 발생했습니다.\n(로컬 file:// 환경에서는 브라우저 보안 정책상 웹 서버나 GitHub Pages에서 실행해 주세요.)\n\n' + err.message);
      progText.textContent = '오류 발생: ' + err.message;
    } finally {
      btn.disabled = false;
    }
  }

  function injectStudioModal() {
    if (document.getElementById('pdfStudioBackdrop')) return;
    const wrap = document.createElement('div');
    wrap.id = 'pdfStudioBackdrop';
    wrap.className = 'pdf-studio-backdrop';
    wrap.innerHTML = `
      <div class="pdf-studio-modal" role="dialog" aria-modal="true" aria-label="커스텀 PDF 포트폴리오 빌더">
        <div class="pdf-studio-header">
          <div class="pdf-studio-title-wrap">
            <span class="pdf-studio-badge">ADMIN STUDIO</span>
            <h2 class="pdf-studio-title">포트폴리오 · 이력서 · 경력기술서 통합 빌더</h2>
          </div>
          <div class="pdf-preset-bar" id="pdfPresetBar">
            <button type="button" class="pdf-preset-btn accent" data-preset="lead">기본 추천</button>
            <button type="button" class="pdf-preset-btn" data-preset="app">IT·앱 선배치</button>
            <button type="button" class="pdf-preset-btn" data-preset="all">전체 10개</button>
            <button type="button" class="pdf-preset-btn" id="pdfClearAllBtn">모두 해제</button>
          </div>
          <button type="button" class="pdf-close-btn" id="pdfCloseStudioBtn" aria-label="닫기">✕</button>
        </div>
        <div class="admin-studio-tabs" role="tablist">
          <button type="button" class="admin-tab-btn active" data-studio-tab="portfolio">포트폴리오 PDF 빌더</button>
          <button type="button" class="admin-tab-btn" data-studio-tab="resume">이력서 빌더 (1p A4)</button>
          <button type="button" class="admin-tab-btn" data-studio-tab="career">경력기술서 빌더 (2p A4)</button>
        </div>
        <div class="pdf-studio-body" id="pdfPortfolioStage">
          <div class="pdf-projects-col" id="pdfProjectsList"></div>
          <div class="pdf-summary-col">
            <div class="pdf-summary-box">
              <div class="pdf-summary-heading">
                <span>최종 PDF 구성 미리보기</span>
                <span id="pdfTotalCount" style="color:#b5e02e;">총 36페이지</span>
              </div>
              <div class="pdf-summary-list" id="pdfSummaryList"></div>
            </div>
            <div class="pdf-summary-box">
              <div class="pdf-summary-heading"><span>자동 구성 옵션</span></div>
              <label class="pdf-opt-row"><input type="checkbox" id="optCover" checked><span>CJW 다크 표지 포함 (01p)</span></label>
              <label class="pdf-opt-row"><input type="checkbox" id="optIndex" checked><span>Case Studies 목차 자동 생성</span></label>
              <label class="pdf-opt-row"><input type="checkbox" id="optChrome" checked><span>통합 헤더·푸터 &amp; 페이지 번호 자동 적용</span></label>
              <div class="pdf-input-group">
                <label for="pdfQualitySelect">출력 해상도 및 용량</label>
                <select id="pdfQualitySelect" class="pdf-select">
                  <option value="1600">경량 제출용 (1600×900 · 10MB 이하 추천)</option>
                  <option value="1920">고화질 원본 (1920×1080 · 프레젠테이션용)</option>
                </select>
              </div>
              <div class="pdf-input-group">
                <label for="pdfFilenameInput">저장 파일명</label>
                <input type="text" id="pdfFilenameInput" class="pdf-input" value="Jaewoong_Jung_Portfolio_2026.pdf">
              </div>
            </div>
            <button type="button" class="pdf-export-btn" id="pdfExportBtn">커스텀 PDF 생성 및 다운로드</button>
            <div class="pdf-progress-wrap" id="pdfProgressWrap">
              <div class="pdf-progress-bar"><div class="pdf-progress-fill" id="pdfProgressFill"></div></div>
              <div class="pdf-progress-text" id="pdfProgressText">대기 중...</div>
            </div>
          </div>
        </div>
        <div class="doc-studio-stage" id="pdfDocStage" style="display:none;"></div>
      </div>
    `;
    document.body.appendChild(wrap);

    // Tab switching (Portfolio PDF | Resume 1p A4 | Career Description 2p A4)
    const tabBtns = wrap.querySelectorAll('[data-studio-tab]');
    const portStage = document.getElementById('pdfPortfolioStage');
    const docStage = document.getElementById('pdfDocStage');
    const presetBar = document.getElementById('pdfPresetBar');
    tabBtns.forEach(tbtn => {
      tbtn.addEventListener('click', () => {
        tabBtns.forEach(b => b.classList.remove('active'));
        tbtn.classList.add('active');
        const tab = tbtn.dataset.studioTab;
        if (tab === 'portfolio') {
          portStage.style.display = '';
          presetBar.style.display = '';
          docStage.style.display = 'none';
        } else {
          portStage.style.display = 'none';
          presetBar.style.display = 'none';
          docStage.style.display = 'flex';
          if (window.CJWDocBuilder) {
            window.CJWDocBuilder.mount(tab, docStage);
          }
        }
      });
    });

    // Event wiring
    const close = () => wrap.classList.remove('open');
    document.getElementById('pdfCloseStudioBtn').addEventListener('click', close);
    wrap.addEventListener('click', e => { if (e.target === wrap) close(); });
    document.addEventListener('keydown', e => {
      if (e.key === 'Escape' && wrap.classList.contains('open')) close();
    });

    wrap.querySelectorAll('[data-preset]').forEach(btn => {
      btn.addEventListener('click', () => {
        state = buildStateFromPreset(btn.dataset.preset);
        saveState();
        renderStudio();
      });
    });

    document.getElementById('pdfClearAllBtn').addEventListener('click', () => {
      state.projects.forEach(p => {
        p.enabled = false;
        p.slides.forEach(s => { s.enabled = false; });
      });
      saveState();
      renderStudio();
    });

    document.getElementById('optCover').addEventListener('change', e => { state.includeCover = e.target.checked; saveState(); renderStudio(); });
    document.getElementById('optIndex').addEventListener('change', e => { state.includeIndex = e.target.checked; saveState(); renderStudio(); });
    document.getElementById('optChrome').addEventListener('change', e => { state.unifyChrome = e.target.checked; saveState(); });
    document.getElementById('pdfQualitySelect').addEventListener('change', e => { state.quality = e.target.value; saveState(); });
    document.getElementById('pdfFilenameInput').addEventListener('input', e => { state.filename = e.target.value; saveState(); });
    document.getElementById('pdfExportBtn').addEventListener('click', generateCustomPDF);
  }

  function openStudio() {
    if (!state) state = loadState();
    injectStudioModal();
    renderStudio();
    document.getElementById('pdfStudioBackdrop').classList.add('open');
  }

  function requestAdminAccess() {
    try {
      if (sessionStorage.getItem(ADMIN_SESSION_KEY) === '1') {
        openStudio();
        return;
      }
    } catch (e) { }

    let pinModal = document.getElementById('pdfAdminPinBackdrop');
    if (!pinModal) {
      pinModal = document.createElement('div');
      pinModal.id = 'pdfAdminPinBackdrop';
      pinModal.className = 'pdf-pin-backdrop';
      pinModal.innerHTML = `
        <div class="pdf-pin-card" role="dialog" aria-modal="true" aria-label="관리자 인증">
          <div class="pdf-pin-badge">ADMIN ONLY</div>
          <h3 class="pdf-pin-title">관리자 비밀번호 입력</h3>
          <p class="pdf-pin-sub">커스텀 PDF 포트폴리오 빌더는 관리자 전용 기능입니다.</p>
          <form id="pdfPinForm" autocomplete="off">
            <input id="pdfPinInput" class="pdf-pin-input" type="password" inputmode="numeric" maxlength="4" placeholder="••••" aria-label="관리자 비밀번호 4자리" />
            <div id="pdfPinError" class="pdf-pin-error" aria-live="polite"></div>
            <div class="pdf-pin-actions">
              <button type="button" id="pdfPinCancel" class="pdf-btn-ghost">취소</button>
              <button type="submit" class="pdf-btn-primary">확인</button>
            </div>
          </form>
        </div>
      `;
      document.body.appendChild(pinModal);

      const closePin = () => {
        pinModal.classList.remove('open');
        const inp = document.getElementById('pdfPinInput');
        const err = document.getElementById('pdfPinError');
        if (inp) inp.value = '';
        if (err) err.textContent = '';
      };

      document.getElementById('pdfPinCancel').addEventListener('click', closePin);
      pinModal.addEventListener('click', e => { if (e.target === pinModal) closePin(); });
      document.addEventListener('keydown', e => {
        if (e.key === 'Escape' && pinModal.classList.contains('open')) closePin();
      });

      document.getElementById('pdfPinForm').addEventListener('submit', e => {
        e.preventDefault();
        const inp = document.getElementById('pdfPinInput');
        const err = document.getElementById('pdfPinError');
        if (inp.value.trim() === ADMIN_PIN) {
          try { sessionStorage.setItem(ADMIN_SESSION_KEY, '1'); } catch (ex) { }
          closePin();
          openStudio();
        } else {
          err.textContent = '비밀번호가 일치하지 않습니다.';
          inp.value = '';
          inp.focus();
        }
      });
    }

    pinModal.classList.add('open');
    setTimeout(() => {
      const inp = document.getElementById('pdfPinInput');
      if (inp) inp.focus();
    }, 50);
  }

  document.addEventListener('DOMContentLoaded', () => {
    const btn = document.getElementById('openPdfBuilderBtn');
    if (btn) btn.addEventListener('click', requestAdminAccess);
    document.addEventListener('keydown', e => {
      if (e.ctrlKey && e.shiftKey && (e.key === 'P' || e.key === 'p')) {
        e.preventDefault();
        requestAdminAccess();
      }
    });
    if (new URLSearchParams(window.location.search).get('admin') === '1') {
      requestAdminAccess();
    }
  });
})();
