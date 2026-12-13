/* =========================================================
   CJW Admin Studio — Resume (1p A4) & Career Description (2p A4) Builder
   100% Client-Side, Live A4 Preview + 1-Click Vector PDF Export
   ========================================================= */
(function () {
  const RESUME_KEY = 'cjw_admin_resume_v3';
  const CAREER_KEY = 'cjw_admin_career_v3';

  const RESUME_PRESETS = {
    b2b_ax: {
      label: '대기업·B2B·AX (디오/SI)',
      headline: '실무형 프로덕트 디자이너 · 웹/모바일 UI·UX · 디자인 시스템 · AI 프로토타이핑',
      summary: '복잡한 B2B·금융·IoT 업무 흐름을 직관적인 정보 구조(IA)와 웹·모바일 공통 디자인 시스템으로 해결하는 실무형 UI/UX 디자이너입니다. 제조 MES/ERP, 금융 고령자 접근성, 스마트홈 OS, 대형 게임 포털까지 다양한 도메인에서 화면 설계부터 Figma 컴포넌트·HTML/CSS 퍼블리싱·Git 기반 협업·AI(AX) 고속 프로토타이핑까지 직접 실행하며 개발팀과 밀도 높게 협업해 왔습니다.',
      skills: 'Figma, Design System, UX Architecture / IA, Responsive Web, Accessibility (고대비), HTML / CSS, Git / GitHub, GenAI (Claude · Gemini), Flutter, Adobe XD, ProtoPie, Photoshop · Illustrator, Unity3D',
      showWebUrl: true,
      order: ['indie', 'mes', 'ing', 'ht', 'bluestone', 'nexon', 'prev']
    },
    lead: {
      label: '시니어 리드·임베디드·IoT',
      headline: '실무형 프로덕트 디자이너 · UX 아키텍처 · 전사 디자인 시스템 · AI 프로토타이핑',
      summary: '스마트홈 임베디드 OS(6년 · UX개발팀 신설/리딩), 금융·보험(AIA생명), 제조 MES/ERP, 대형 게임(넥슨 5년)까지 전 도메인을 아우르는 실무형 프로덕트 디자이너입니다. 초기 0 to 1 단독 설계부터 전사 디자인 시스템 거버넌스 수립, 유관부서·1군 건설사 이해관계자 조율 및 AI 기반 프로토타이핑 혁신까지 직접 실행합니다.',
      skills: 'Figma, Design System Governance, UX Architecture / IA, IoT / Embedded OS, B2B SaaS, Responsive Web, Adobe XD, GenAI (Claude · Gemini), Flutter, HTML / CSS, Git / GitHub, ProtoPie, Unity3D',
      showWebUrl: true,
      order: ['indie', 'mes', 'ing', 'ht', 'bluestone', 'nexon', 'prev']
    },
    startup: {
      label: 'IT·모바일 앱 스타트업',
      headline: '0 to 1 프로덕트 디자이너 · UX/UI · 디자인 시스템 · AI/Flutter 직접 구현',
      summary: '기획부터 UX/UI 디자인, 디자인 시스템, 그리고 Flutter·HTML/CSS·AI 기반 실동작 프로토타이핑 및 스토어 출시까지 스스로 완결하는 프로덕트 디자이너입니다. 2026년 1인 R&D로 총 22종을 제작해 Google Play 19종 정식 출시(정책 위반 0건)를 검증했으며, 빠른 가설 검증과 제품 성장에 집중합니다.',
      skills: 'Figma, Product Planning, UX/UI Design, Design System, Prototyping, Flutter, GenAI (Claude · Gemini), HTML / CSS, Git / GitHub, Responsive Web, Google Play Ops, ProtoPie',
      showWebUrl: true,
      order: ['indie', 'mes', 'ing', 'ht', 'bluestone', 'nexon', 'prev']
    }
  };

  const DEFAULT_CAREER_ROWS = [
    {
      id: 'mes', enabled: true,
      period: '2025.10 – 2026.01', dur: '4개월 (2025.09 선투입)',
      org: '(주)코드브릿지엑스', role: '개발팀 연구원 · SAM MES & ERP',
      shortDesc: '제조 SAM MES & ERP 통합 SaaS 신규 기획 및 PC·태블릿·모바일 반응형 UI/UX 설계, 역할별(RBAC) IA·수주~출하 플로우, 코드 기반 디자인 시스템 구축, AI 공정 50% 단축',
      sub: '주요 업무: 제조 MES + ERP 통합 SaaS 신규 기획, 멀티 디바이스 반응형 UI/UX 및 코드 기반 디자인 시스템 구축',
      bullets: [
        '역할 기반(RBAC) IA & End-to-End 플로우 설계: CEO·담당자(영업/생산/품질/자재/회계)·현장 작업자 권한별 메뉴·대시보드 분리 및 견적→수주→생산→품질 판정(Y/N)→출하→매출 프로세스 구조화',
        'UI 와이어프레임 & PC·태블릿·모바일 반응형 UI: 수주 테이블, 현장 장갑 터치 대응 작업자 카드 뷰, 품질 검사 폼, 출하 판정 화면 사전 검증 및 해상도별 정보 우선순위 재배치',
        '코드 기반 디자인 시스템 & 위젯 빌더: 13개 모듈 4대 공통 템플릿(CommonList/Form/Edit/Detail) UX 정책 및 앱 내장 디자인시스템 관리·1x~6x 위젯 높이 설정 UI 구축',
        'AX(AI) 공정 혁신: GenAI(Claude, Gemini) 실무 파이프라인 도입으로 화면 설계·프로토타이핑 공수 50% 단축'
      ]
    },
    {
      id: 'ing', enabled: true,
      period: '2025.01 – 2025.06', dur: '6개월',
      org: '아이엔지피플', role: 'UX팀 매니저 · 금융 접근성 & 프롭테크 B2B',
      shortDesc: 'AIA생명 AIA+ Phase 2(고령자 모드) 금융위 가이드라인 100% 준수 접근성·고대비 UI/UX 및 Qi 디자인 시스템 적용, 토지개발 분석 플랫폼(파밍시스) 반응형 웹·모바일 설계',
      sub: '주요 업무: AIA생명 \'AIA+ Phase 2(고령자 모드)\', 토지개발 분석 플랫폼(파밍시스), 마사회 비즈온 앱 UX/UI 기획·설계',
      bullets: [
        'AIA생명 Phase 2 고령자 모드 (2025.02–06): 금융위 고령자 친화 가이드라인 100% 준수, 일반/고령자 모드 전환 분기 설계, 고대비·대형 타이포·3-Step 간편 금융 여정(납입·대출·청구) 및 Qi 디자인 시스템 v3.3 적용',
        '토지개발 분석 플랫폼 · 파밍시스 (2025.01–02): 지번 입력 원클릭 규제 확인·시설 배치·예상 공사비·수익성 분석·보고서 PDF 발급 PC·모바일 반응형 B2B 웹 단독 설계',
        '마사회 비즈온 앱: 신규 모바일 서비스 UX/UI 시안 제안 및 화면 설계'
      ]
    },
    {
      id: 'indie', enabled: true,
      period: '2026.01 – 현재', dur: '개인 R&D · 상용 운영',
      org: 'Independent Projects', role: 'AI · HTML/CSS · Flutter 0 to 1 R&D',
      shortDesc: 'AI·Flutter·HTML/CSS 기반 총 22종 서비스 기획·구현 및 Google Play 프로덕션 19종 정식 출시(정책 위반 0건), 라이브 웹 포트폴리오·프로토타입 직접 구축 및 Git 배포',
      sub: '주요 성과: 총 22종 앱 기획·UX/UI·개발 및 Google Play 프로덕션 19종 정식 출시(정책 위반 0건), 웹 포트폴리오·프로토타입 직접 구축',
      bullets: [
        '1단계 (2026.01–06) 다도메인 고속 프로토타이핑: 대한국사(한능검 1급 기출), TOEFL·TOEIC AI 시리즈, PDF Maker, 뽀모도로 타이머, 캐주얼 게임 등 20여 종 기획·구현·스토어 배포 검증',
        '2단계 (2026.07–현재) 핵심 대표작 집중 고도화: 체크앤페이(출결·수납 키오스크), 스마트 물타기 계산기(0.2초 AI 음성 입력), 포춘매치(오행 레이더 시각화), TalkClear(보이스 케어 노트)',
        '글로벌·BM 및 웹/Git 운영: 22개국 다국어 로컬라이징·스토어 심사/운영·광고/인앱결제 BM 설계, HTML/CSS/JS 반응형 포트폴리오 허브·웹 프로토타입 직접 구현 및 GitHub Pages 지속 배포',
        '조직 합류 방향성: 단독 R&D로 검증한 기획·UX/UI·AI 프로토타이핑 역량을 이제는 대규모 조직의 핵심 프로덕트 성장과 팀 협업에 집중하고자 합니다.'
      ]
    },
    {
      id: 'ht', enabled: true,
      period: '2018.05 – 2024.03', dur: '5년 11개월',
      org: '현대에이치티(주)', role: 'GUX디자인팀 수석연구원(팀장) · 스마트홈 OS & IoT',
      shortDesc: '안드로이드 커스텀 OS 월패드·HT HOME·imazu 2.0 초기 단독 구축 후 UX개발팀 신설(현 GUX디자인팀) 및 디렉팅, 현대·포스코·대림·금호·한양 등 1군 건설사 7~24인치 멀티 폼팩터 확장',
      sub: '주요 업무: 스마트홈 Android Custom OS 월패드(7~24인치), 로비폰, 연동 모바일 앱(HT HOME·imazu 2.0), 입주민 웹 총괄',
      bullets: [
        '0 to 1 단독 구축 → 팀 신설·통합: Android Custom OS 월패드·HT HOME·imazu 2.0 초기 100% 단독 기획·디자인 완성 후 UX개발팀 신설·채용(이후 디자인본부 통합 GUX디자인팀 개편) 및 전사 디렉팅 수행',
        '전사 멀티 폼팩터 디자인 시스템 구축: Adobe XD 기반 문자 스타일·컬러 에셋·공통 시스템바 표준 수립 및 7·10.1·13.3·24인치 가로/세로 전 라인업 일괄 적용',
        '1군 건설사 B2B 맞춤형 확장 및 솔루션 웹: 현대건설(13.3"), 포스코건설(10.1/13.3"·PSQC 시운전 웹), 대림산업(24" 세로형), 현대엔지니어링(7"), 금호·한양(수자인)·한화(포레나)·신세계건설 월패드, 10.1" 안면인식 로비폰, HT 입주민 반응형 웹·INITIALDATA 자동화·운전자 안전 솔루션·협성마리나 G7 객실관리 웹 총괄'
      ]
    },
    {
      id: 'bluestone', enabled: true,
      period: '2016.05 – 2017.06', dur: '1년 2개월',
      org: '(주)블루스톤소프트', role: '아트실 GUI파트 차장(파트장)',
      shortDesc: '모바일 게임 SOULARK 인게임 UX/UI 개발(Unity3D), 마일스톤 3/4/5단계 100% 달성 및 제작 효율 20% 향상',
      sub: '주요 업무: 모바일 게임 SOULARK 인게임 UX/UI 개발(Unity3D) 및 파트 리딩',
      bullets: [
        '모바일 게임 SOULARK 인게임 UX/UI 디자인 개발(Unity3D) 및 파트 리딩, 마일스톤 3/4/5단계 목표 100% 달성 및 제작 효율 20% 향상'
      ]
    },
    {
      id: 'nexon', enabled: true,
      period: '2010.10 – 2015.12', dur: '5년 3개월',
      org: '(주)넥슨코리아', role: 'PITBULL팀 과장',
      shortDesc: '사내 최초 클로저스 CBT 6단계 풀 반응형 웹(PC·태블릿·모바일) 구축, 피파온라인3·카트라이더·영웅시대 등 대표 8대 IP 웹·모바일·프로모션 UX/UI 디자인',
      sub: '주요 업무: 넥슨 핵심 IP(클로저스, 피파온라인3, 카트라이더, 영웅시대30 등) 웹·모바일·인게임 UX/UI 설계',
      bullets: [
        '사내 최초 풀 반응형 웹 구축: 클로저스 CBT 공식 포털을 6+1 컬럼 타일 그리드·6단계 브레이크포인트 반응형 웹(PC/태블릿/모바일)으로 구현하고 인게임 GUI 병행 개발',
        '대표 8대 IP 웹·모바일·프로모션 UX/UI: 피파온라인3(OBT 웹·모바일 앱), 카트라이더, 영웅시대30, 크레이지아케이드, 바람의나라, 테일즈위버 등 대형 업데이트·참여형 이벤트 UI 전담'
      ]
    },
    {
      id: 'prev', enabled: true,
      period: '2005.12 – 2010.10', dur: '3년 10개월',
      org: '이전 경력 요약', role: 'YNK코리아 · 비엠소프트 · 씨앤디',
      shortDesc: '게임 포털·e스포츠 리그 플랫폼(WAPL) 신규 기획·UI/UX, PHP/MySQL 기반 웹사이트 및 3D 공간 시뮬레이션 구축',
      sub: '초창기 웹·플랫폼·3D 풀스택 수행 이력 요약',
      bullets: [
        'YNK(플레이위드)코리아 (웹팀 디자이너, 2008.07–2010.10): 로한·씰온라인·스팅·크레파스 포털 리뉴얼 및 Flash AS2.0 웹게임(로한 시공의 탑) UI/UX 구현으로 신규 조직 신설 기여',
        '비엠소프트 (대리, 2008.03–2008.07): 아마추어 e스포츠 리그 플랫폼(WAPL) 웹사이트 0 to 1 신규 기획·UI/UX 구축',
        '씨앤디 (인테리어사업부 디자이너, 2005.12–2006.12): PHP/MySQL 기반 사업부 웹사이트 풀스택 구축 및 3ds Max 3D 공간 시뮬레이션 제작'
      ]
    }
  ];

  function esc(str) {
    return String(str || '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  }

  function defaultDocState(presetKey = 'b2b_ax') {
    const p = RESUME_PRESETS[presetKey] || RESUME_PRESETS.b2b_ax;
    const rowMap = Object.fromEntries(DEFAULT_CAREER_ROWS.map(r => [r.id, JSON.parse(JSON.stringify(r))]));
    return {
      targetCompany: '',
      nameKr: '정재웅',
      nameEn: 'JAEWOONG JUNG · 1979 (남)',
      phone: '010-4375-3599',
      email: 'coyotejw@naver.com',
      address: '경기 고양시 덕양구 향동동',
      webUrl: 'https://koyotejw-ux.github.io/auto_portfolio/',
      showWebUrl: p.showWebUrl,
      showPhoto: true,
      headline: p.headline,
      summary: p.summary,
      skills: p.skills,
      aspiration: '대규모 B2B 라인업과 규제 기반 금융 개편처럼 변수가 많은 환경에서도 흔들리지 않는 납기 신뢰도와 책임감, 그리고 Flash에서 Figma·HTML/CSS·AI 워크플로우까지 주도적으로 학습해 적용해 온 기민한 기술 전환 유연성이 저의 강점입니다. 관리 업무에만 머무르기보다 현장에서 직접 설계·구현하며 기획·개발·QA 동료와 같은 언어로 소통해, 합류 즉시 프로젝트 완성도와 제작 속도를 끌어올리겠습니다.',
      careers: p.order.map(id => rowMap[id]).filter(Boolean)
    };
  }

  let docState = null;

  function loadDocState() {
    try {
      const raw = localStorage.getItem(RESUME_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && Array.isArray(parsed.careers) && parsed.careers.length) return parsed;
      }
    } catch (e) {}
    return defaultDocState('b2b_ax');
  }

  function saveDocState() {
    try { localStorage.setItem(RESUME_KEY, JSON.stringify(docState)); } catch (e) {}
  }

  function buildResumeHtml(st) {
    const enabled = st.careers.filter(c => c.enabled);
    const photoUrl = new URL('assets/profile_photo.jpg', window.location.href).href;
    const photoBlock = st.showPhoto !== false
      ? `<div class="photo-box"><img src="${esc(photoUrl)}" alt="증명사진" /></div>`
      : '';
    const urlRow = st.showWebUrl
      ? `<tr><th>포트폴리오</th><td colspan="3"><a href="${esc(st.webUrl)}">${esc(st.webUrl)}</a> &nbsp;(첨부 PDF 및 실동작 웹 허브)</td></tr>`
      : '';
    return `<!DOCTYPE html><html lang="ko"><head><meta charset="UTF-8"><title>${esc(st.nameKr)}_이력서${st.targetCompany ? '_' + esc(st.targetCompany) : ''}</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
<style>
  @page { size: A4; margin: 0; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family:'Pretendard','Malgun Gothic',sans-serif; background:#fff; color:#111827; -webkit-print-color-adjust:exact; print-color-adjust:exact; }
  .page { width:210mm; min-height:297mm; padding:14mm 15mm 13mm; display:flex; flex-direction:column; justify-content:space-between; }
  .doc-top { display:flex; justify-content:space-between; align-items:flex-end; border-bottom:2.5px solid #111111; padding-bottom:8px; margin-bottom:12px; }
  .doc-h1 { font-size:22px; font-weight:900; letter-spacing:0.22em; color:#111111; }
  .doc-sub { font-size:9.8px; font-weight:700; color:#52525b; }
  .profile-row { display:flex; gap:12px; margin-bottom:13px; align-items:stretch; }
  .photo-box { width:29mm; height:37mm; border:1px solid #94a3b8; background:#fafafa; overflow:hidden; flex-shrink:0; }
  .photo-box img { width:100%; height:100%; object-fit:cover; display:block; }
  .info-table { flex:1; border-collapse:collapse; border-top:1.5px solid #111111; font-size:9.2px; }
  .info-table th, .info-table td { border:1px solid #d4d4d8; padding:5px 8px; text-align:left; vertical-align:middle; }
  .info-table th { background:#f4f4f5; color:#111111; font-weight:700; width:15%; white-space:nowrap; }
  .info-table td strong { font-weight:800; font-size:10.4px; }
  .info-table a { color:#111111; text-decoration:none; font-weight:700; }
  .sec { margin-bottom:12px; }
  .sec-head { font-size:10.8px; font-weight:800; color:#111111; border-left:3.5px solid #111111; padding-left:8px; margin-bottom:6px; display:flex; justify-content:space-between; align-items:baseline; }
  .sec-head span { font-size:8.6px; font-weight:600; color:#71717a; }
  .summary-text { border-top:1px solid #d4d4d8; border-bottom:1px solid #d4d4d8; background:#fafafa; padding:8px 11px; font-size:9.3px; line-height:1.62; color:#18181b; }
  .doc-table { width:100%; border-collapse:collapse; border-top:1.5px solid #111111; font-size:8.9px; }
  .doc-table th { background:#f4f4f5; color:#111111; font-weight:700; padding:5.5px 7px; border:1px solid #d4d4d8; text-align:center; white-space:nowrap; }
  .doc-table td { padding:5.5px 7px; border:1px solid #d4d4d8; vertical-align:top; line-height:1.48; color:#18181b; }
  .tc { text-align:center; }
  .td-period { width:18%; text-align:center; font-weight:600; color:#27272a; }
  .td-period .sub { display:block; font-size:8px; font-weight:500; color:#71717a; margin-top:1px; }
  .td-org { width:18%; font-weight:800; color:#111827; text-align:center; }
  .td-role { width:16%; text-align:center; font-weight:600; color:#111111; }
  .td-work { width:48%; }
  .grid-2 { display:grid; grid-template-columns:1.12fr 0.88fr; gap:10px; }
  .sign-bar { padding-top:8px; border-top:1px solid #d4d4d8; font-size:9px; color:#27272a; display:flex; justify-content:space-between; }
</style></head><body>
<div class="page"><div>
  <div class="doc-top">
    <div class="doc-h1">이 력 서</div>
    <div class="doc-sub">${esc(st.headline)}</div>
  </div>
  <div class="profile-row">
    ${photoBlock}
    <table class="info-table">
      <tr><th>성 명</th><td><strong>${esc(st.nameKr)}</strong> (${esc(st.nameEn)})</td><th>연 락 처</th><td>${esc(st.phone)}</td></tr>
      <tr><th>이 메 일</th><td>${esc(st.email)}</td><th>거 주 지</th><td>${esc(st.address)}</td></tr>
      <tr><th>병역 사항</th><td colspan="3">군필 (육군 병장 만기제대, 1999.11–2002.02)</td></tr>
      ${urlRow}
    </table>
  </div>
  <section class="sec">
    <div class="sec-head">핵심 요약 <span>Executive Summary</span></div>
    <div class="summary-text">${esc(st.summary)}</div>
  </section>
  <section class="sec">
    <div class="sec-head">경력 사항 <span>총 경력 16년 10개월</span></div>
    <table class="doc-table">
      <thead><tr><th>재직기간</th><th>회사 / 프로젝트</th><th>부서 / 직책</th><th>주요 담당 업무 및 성과</th></tr></thead>
      <tbody>
        ${enabled.map(c => `<tr>
          <td class="td-period">${esc(c.period)}<span class="sub">${esc(c.dur)}</span></td>
          <td class="td-org">${esc(c.org)}</td>
          <td class="td-role">${esc(c.role)}</td>
          <td class="td-work">${esc(c.shortDesc)}</td>
        </tr>`).join('')}
      </tbody>
    </table>
  </section>
  <div class="grid-2">
    <section class="sec" style="margin-bottom:0;">
      <div class="sec-head">학력 사항 <span>Education</span></div>
      <table class="doc-table">
        <thead><tr><th>재학기간</th><th>학교명</th><th>전공 / 학점</th></tr></thead>
        <tbody>
          <tr><td class="tc">2006.08–2008.02</td><td class="tc"><strong>학점은행제 (학사)</strong></td><td>시각디자인학과 (4.25/4.5)</td></tr>
          <tr><td class="tc">1999.03–2004.02</td><td class="tc">청강문화산업대학</td><td>애니메이션과 (3.34/4.3)</td></tr>
          <tr><td class="tc">1998.02 졸업</td><td class="tc">백신고등학교</td><td>인문계 졸업</td></tr>
        </tbody>
      </table>
    </section>
    <div style="display:flex; flex-direction:column; gap:8px;">
      <section class="sec" style="margin-bottom:0;">
        <div class="sec-head">자격 사항 <span>Certification</span></div>
        <table class="doc-table">
          <thead><tr><th>취득일</th><th>자격명</th><th>발행기관</th></tr></thead>
          <tbody>
            <tr><td class="tc">2026.06</td><td class="tc"><strong>한국사능력검정시험 3급</strong></td><td class="tc">국사편찬위원회</td></tr>
            <tr><td class="tc">2006.11</td><td class="tc"><strong>유통관리사</strong></td><td class="tc">대한상공회의소</td></tr>
            <tr><td class="tc">2006.05</td><td class="tc"><strong>시각디자인산업기사</strong></td><td class="tc">한국산업인력공단</td></tr>
          </tbody>
        </table>
      </section>
      <section class="sec" style="margin-bottom:0;">
        <div class="sec-head">보유 스킬 및 도구 <span>Skills</span></div>
        <table class="doc-table"><tbody>
          <tr><th style="width:26%;">보유 역량</th><td>${esc(st.skills)}</td></tr>
        </tbody></table>
      </section>
    </div>
  </div>
</div>
<div class="sign-bar">
  <span>위 기재 사항은 사실과 다름이 없음을 확인합니다.</span>
  <span>2026년 12월 &nbsp;·&nbsp; 작성자 : <strong>${esc(st.nameKr)}</strong>${st.targetCompany ? ' (' + esc(st.targetCompany) + ' 지원용)' : ''}</span>
</div></div></body></html>`;
  }

  const PROJECT_INDEX_ROWS = [
    ['2026.01 – 현재', 'Independent Product (제로패스 · 포춘매치 · 체크앤페이 등 19종 출시) 1인 기획·UX/UI·개발', 'Product Designer & Builder'],
    ['2025.09 – 2026.01', '제조 SAM MES & ERP 통합 SaaS (PC·태블릿·모바일 반응형) UX/UI', 'Product Designer'],
    ['2025.02 – 2025.06', 'AIA생명(AIA+) 앱 고령자 간편모드 (메인·보험료납입·약관대출 등 10대 서비스) UX/UI', 'Product Designer'],
    ['2025.02 – 2025.02', '한국마사회 비즈온 앱 UX/UI 시안 개발', 'Product Designer'],
    ['2025.01 – 2025.02', '토지개발 분석 솔루션(파밍시스) 반응형 웹 UX/UI 개발', 'Product Designer'],
    ['2023.07 – 2023.12', 'HT 범용 24인치 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2022.11 – 2023.10', '포스코건설 전용 10.1/13.3인치 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2022.03 – 2023.08', '현대엔지니어링 전용 7인치 안드로이드 미니 월패드 UX/UI 개발', 'Product Lead'],
    ['2022.03 – 2022.09', '대림산업(DL이앤씨) 전용 24인치 세로형 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2022.01 – 2022.12', 'HT 범용 10.1인치 안면인식 안드로이드 로비폰 UX/UI 개발', 'Product Lead'],
    ['2021.12 – 2023.06', '현대건설 전용 13.3인치 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2021.08 – 2023.10', '포스코건설 PSQC (더샵 퀄리티 컨트롤) 시운전 솔루션 웹사이트 UX/UI 개발', 'Product Lead'],
    ['2021.08 – 2022.08', 'HT INITIALDATA 자동화 솔루션 UX/UI 개발', 'Product Lead'],
    ['2021.07 – 2023.04', 'HT HOME 2.0 스마트홈 모바일 앱 UX/UI 개발', 'Product Lead'],
    ['2021.05 – 2022.12', '금호건설 전용 10.1/13.3인치 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2021.03 – 2021.12', '협성마리나 G7 객실관리 웹사이트 UX/UI 개발', 'Product Lead'],
    ['2020.08 – 2022.08', '한화건설 전용 포레나(FORENA) 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2020.08 – 2022.08', 'HT 입주민 반응형 웹사이트 (PC·태블릿·모바일 통합 연동) UX/UI 개발', 'Product Lead'],
    ['2020.06 – 2022.08', '한양건설 전용 수자인(SUJAIN) 안드로이드 월패드 UX/UI 개발', 'Product Lead'],
    ['2019.02 – 2022.06', '운전자 안전 솔루션 측정자 앱 · 관리자 웹사이트 UX/UI 개발', 'Product Lead'],
    ['2018.07 – 2020.06', 'HT 범용 주거전용 imazu 스마트홈 모바일 앱 UX/UI 개발', 'Product Lead'],
    ['2018.06 – 2020.06', 'HT HOME IoT 스마트홈 모바일 앱 UX/UI 개발', 'Product Designer · Lead'],
    ['2018.05 – 2023.12', 'HT 범용 10.1/13.3인치 안드로이드 월패드 OS 및 신세계건설 등 고객사 운영 개발', 'Product Designer · Lead'],
    ['2016.05 – 2017.06', 'SOULARK 모바일 수집형 RPG 게임 앱 UX/UI · Unity3D UGUI 개발', 'GUI파트장 (Lead)'],
    ['2015.07 – 2015.12', 'PROJECT V (모바일 MMORPG) · PROJECT B (모바일 배틀) 신규 게임 UX/UI 개발', 'UX/UI Designer'],
    ['2015.03 – 2015.06', 'OX? OX! 모바일 캐주얼 퀴즈 게임 UX/UI · Unity3D 프리팹 개발', 'UX/UI Designer'],
    ['2014.06 – 2014.09', '클로저스(CLOSERS) 사내 최초 6단계 풀 반응형 CBT 웹 & 운영 UX/UI', 'UX/UI Designer'],
    ['2014.04 – 2014.05', '넥슨 아레나(e-Sports 경기장) 모바일 앱 UX/UI 개발', 'UX/UI Designer'],
    ['2012.11 – 2013.04', '피파온라인3 OBT 공식 포털 · 친구 모바일 앱 UX/UI 개발 및 운영', 'UX/UI Designer'],
    ['2010.10 – 2014.06', '넥슨 대표 IP (카트·크아·바람·테일즈위버·에버플래닛·엘소드·삼국지·군주·불멸 등) 프로모션', 'UX/UI Designer'],
    ['2010.10 – 2012.11', '영웅시대30 PC 게임 GUI 리뉴얼 · CBT/OBT Parallax 공식 포털 웹 UX/UI 개발', 'UX/UI Designer'],
    ['2009.10 – 2010.05', '로한 시공의 탑 웹게임(Flash AS2.0) UI · 3D 주사위 모델링 · 인터랙션 개발', 'UX/UI Designer'],
    ['2008.07 – 2010.10', 'YNK코리아 포털(로한·배틀로한·씰·스팅·리블리아일랜드·크레파스) 리뉴얼·운영', 'UX/UI Designer'],
    ['2008.03 – 2008.06', '비엠소프트 WAPL 아마추어 e-Sports 게임 리그 플랫폼 웹 UX/UI 개발', 'UX/UI Designer'],
    ['2005.12 – 2006.12', '씨앤디(CND) 인테리어·스포츠·엔터 사업부 웹 구축 · 3ds Max 3D 공간 디자인', 'UX/UI · 3D Designer']
  ];

  function buildCareerHtml(st) {
    const enabled = st.careers.filter(c => c.enabled);
    const renderBlock = (c, idx) => `<section class="career-sec">
      <div class="career-bar">
        <div><span class="org">${idx + 1}. ${esc(c.org)}</span><span class="role">${esc(c.role)}</span></div>
        <div class="period">${esc(c.period)}${c.dur ? ' (' + esc(c.dur) + ')' : ''}</div>
      </div>
      <div class="career-body">
        ${c.sub ? `<div class="career-overview">[주요 업무] ${esc(c.sub.replace(/^주요\s*(업무|성과)\s*:\s*/, ''))}</div>` : ''}
        <ul class="bullet-list">${c.bullets.map(b => `<li>${esc(b)}</li>`).join('')}</ul>
      </div>
    </section>`;

    return `<!DOCTYPE html><html lang="ko"><head><meta charset="UTF-8"><title>${esc(st.nameKr)}_경력기술서${st.targetCompany ? '_' + esc(st.targetCompany) : ''}</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
<style>
  @page { size: A4; margin: 12mm 14mm 12mm 14mm; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family:'Pretendard','Malgun Gothic',sans-serif; background:#fff; color:#111827; font-size:10.4px; line-height:1.6; -webkit-print-color-adjust:exact; print-color-adjust:exact; }
  .doc-top { display:flex; justify-content:space-between; align-items:flex-end; border-bottom:2.5px solid #111111; padding-bottom:8px; margin-bottom:13px; }
  .doc-h1 { font-size:21px; font-weight:900; letter-spacing:0.18em; color:#111111; }
  .doc-meta { font-size:9.6px; color:#52525b; text-align:right; line-height:1.52; }
  .doc-meta strong { color:#111111; }
  .doc-meta a { color:#111111; font-weight:700; text-decoration:none; }
  .career-sec { margin-bottom:14px; }
  .career-bar { display:flex; justify-content:space-between; align-items:baseline; background:#f4f4f5; border-top:1.5px solid #111111; border-bottom:1px solid #d4d4d8; padding:6px 10px; margin-bottom:7px; break-after:avoid; page-break-after:avoid; }
  .career-bar .org { font-size:11.6px; font-weight:800; color:#111111; }
  .career-bar .role { font-size:9.8px; font-weight:700; color:#27272a; margin-left:8px; }
  .career-bar .period { font-size:9.6px; font-weight:700; color:#52525b; white-space:nowrap; }
  .career-body { padding:0 6px; break-inside:avoid; page-break-inside:avoid; }
  .career-overview { font-size:10.2px; font-weight:700; color:#111827; margin-bottom:5px; }
  .bullet-list { list-style:none; font-size:10px; line-height:1.6; color:#18181b; }
  .bullet-list li { padding-left:12px; position:relative; margin-bottom:3.5px; }
  .bullet-list li::before { content:"▪"; position:absolute; left:0; color:#111111; font-size:8.5px; top:1px; }
  .idx-sec { margin-top:14px; margin-bottom:12px; }
  .idx-head { display:flex; justify-content:space-between; align-items:baseline; background:#f4f4f5; border-top:1.5px solid #111111; border-bottom:1px solid #d4d4d8; padding:6px 10px; break-after:avoid; page-break-after:avoid; }
  .idx-head .org { font-size:11.2px; font-weight:800; color:#111111; }
  .idx-head .cnt { font-size:9.2px; font-weight:700; color:#52525b; }
  .idx-tbl { width:100%; border-collapse:collapse; font-size:9.1px; line-height:1.45; }
  .idx-tbl th { background:#fafafa; color:#3f3f46; font-weight:700; padding:4px 8px; border-bottom:1px solid #d4d4d8; text-align:left; }
  .idx-tbl td { padding:3.5px 8px; border-bottom:1px solid #ececef; color:#18181b; }
  .idx-tbl tr:nth-child(even) td { background:#fcfcfd; }
  .idx-tbl .col-p { width:18%; color:#52525b; font-weight:600; white-space:nowrap; font-variant-numeric:tabular-nums; }
  .idx-tbl .col-n { width:61%; color:#111827; }
  .idx-tbl .col-r { width:21%; color:#3f3f46; font-weight:600; text-align:right; white-space:nowrap; }
  .closing-box { border-top:1.5px solid #111111; border-bottom:1px solid #d4d4d8; background:#fafafa; padding:10px 12px; margin-top:12px; font-size:10px; line-height:1.64; color:#18181b; break-inside:avoid; page-break-inside:avoid; }
  .closing-box .c-title { font-size:10.6px; font-weight:800; color:#111111; margin-bottom:4px; }
  .doc-sign { margin-top:10px; padding-top:7px; border-top:1px solid #d4d4d8; display:flex; justify-content:space-between; font-size:9.4px; color:#52525b; break-inside:avoid; }
  .doc-sign strong { color:#111111; }
</style></head><body>
  <div class="doc-top">
    <div class="doc-h1">경 력 기 술 서</div>
    <div class="doc-meta">
      <div><strong>${esc(st.nameKr)}</strong> &nbsp;|&nbsp; 총 경력 16년 10개월 (최신순) &nbsp;|&nbsp; ${esc(st.phone)} &nbsp;|&nbsp; ${esc(st.email)}</div>
      ${st.showWebUrl ? `<div>포트폴리오: <a href="${esc(st.webUrl)}">${esc(st.webUrl)}</a></div>` : ''}
    </div>
  </div>
  ${enabled.map((c, i) => renderBlock(c, i)).join('')}
  <section class="idx-sec">
    <div class="idx-head">
      <span class="org">전체 주요 프로젝트 요약 인덱스 (Project Index)</span>
      <span class="cnt">총 ${PROJECT_INDEX_ROWS.length}개 대표 프로젝트 · 최신순</span>
    </div>
    <table class="idx-tbl">
      <thead><tr><th class="col-p">수행 기간</th><th class="col-n">프로젝트명 및 주요 범위</th><th class="col-r">담당 역할</th></tr></thead>
      <tbody>${PROJECT_INDEX_ROWS.map(([p, n, r]) => `<tr><td class="col-p">${esc(p)}</td><td class="col-n">${esc(n)}</td><td class="col-r">${esc(r)}</td></tr>`).join('')}</tbody>
    </table>
  </section>
  <div class="closing-box"><div class="c-title">협업 철학 및 입사 후 포부</div>${esc(st.aspiration)}</div>
  <div class="doc-sign">
    <span>위 경력기술서 기재 내용은 사실과 다름이 없음을 확인합니다.</span>
    <span>2026년 12월 &nbsp;·&nbsp; 작성자 : <strong>${esc(st.nameKr)}</strong>${st.targetCompany ? ' (' + esc(st.targetCompany) + ' 지원용)' : ''}</span>
  </div>
</body></html>`;
  }

  function printVectorPdf(htmlContent) {
    const win = window.open('', '_blank', 'width=900,height=1100');
    if (!win) {
      alert('팝업이 차단되었습니다. 브라우저 팝업 허용 후 다시 눌러주세요.');
      return;
    }
    win.document.open();
    win.document.write(htmlContent);
    win.document.close();
    win.focus();
    setTimeout(() => { win.print(); }, 550);
  }

  function mount(mode, container) {
    if (!docState) docState = loadDocState();
    const isResume = mode === 'resume';

    container.innerHTML = `
      <div class="doc-builder-grid">
        <div class="doc-editor-col">
          <div class="doc-preset-bar">
            <span class="doc-bar-label">지원사 프리셋</span>
            ${Object.entries(RESUME_PRESETS).map(([k, v]) => `<button type="button" class="pdf-chip-btn" data-doc-preset="${k}">${v.label}</button>`).join('')}
            <button type="button" class="pdf-chip-btn" id="docResetBtn">초기화</button>
          </div>

          <div class="doc-form-card">
            <div class="doc-field-row">
              <label>지원 회사명 (파일명/꼬리말 표시용 · 선택)
                <input type="text" id="docTargetCo" value="${esc(docState.targetCompany)}" placeholder="예: 디오, 현대모비스, LG전자" />
              </label>
              <label class="doc-check-inline">
                <input type="checkbox" id="docShowUrl" ${docState.showWebUrl ? 'checked' : ''} />
                <span>웹 URL</span>
              </label>
              ${isResume ? `<label class="doc-check-inline">
                <input type="checkbox" id="docShowPhoto" ${docState.showPhoto !== false ? 'checked' : ''} />
                <span>증명사진</span>
              </label>` : ''}
            </div>

            ${isResume ? `
              <label class="doc-field">이력서 헤드라인
                <input type="text" id="docHeadline" value="${esc(docState.headline)}" />
              </label>
              <label class="doc-field">핵심 요약 (상단 블루 포인트 박스)
                <textarea id="docSummary" rows="3">${esc(docState.summary)}</textarea>
              </label>
              <label class="doc-field">스킬 태그 (쉼표 구분)
                <input type="text" id="docSkills" value="${esc(docState.skills)}" />
              </label>
            ` : `
              <label class="doc-field">협업 철학 및 입사 후 포부 (2페이지 하단)
                <textarea id="docAspiration" rows="3">${esc(docState.aspiration)}</textarea>
              </label>
            `}
          </div>

          <div class="doc-career-heading">경력 항목 선택 · 순서 재배치 (▲/▼) 및 내용 편집</div>
          <div class="doc-career-list" id="docCareerList"></div>
        </div>

        <div class="doc-preview-col">
          <div class="doc-preview-toolbar">
            <span>${isResume ? '이력서 A4 실시간 미리보기 (1p)' : '경력기술서 A4 실시간 미리보기 (2p)'}</span>
            <button type="button" class="pdf-export-btn" id="docPrintPdfBtn" style="padding:8px 14px;font-size:12.5px;">
              ${isResume ? '이력서 벡터 PDF 저장 (인쇄)' : '경력기술서 벡터 PDF 저장 (인쇄)'}
            </button>
          </div>
          <div class="doc-iframe-wrap">
            <iframe id="docPreviewFrame" title="A4 문서 미리보기"></iframe>
          </div>
        </div>
      </div>
    `;

    const refreshPreview = () => {
      const iframe = document.getElementById('docPreviewFrame');
      if (!iframe) return;
      iframe.srcdoc = isResume ? buildResumeHtml(docState) : buildCareerHtml(docState);
    };

    const renderCareerItems = () => {
      const list = document.getElementById('docCareerList');
      list.innerHTML = docState.careers.map((c, idx) => `
        <div class="doc-career-item ${c.enabled ? '' : 'disabled'}">
          <div class="doc-career-top">
            <label class="doc-career-toggle">
              <input type="checkbox" data-c-toggle="${idx}" ${c.enabled ? 'checked' : ''} />
              <strong>${esc(c.org)}</strong>
              <span>${esc(c.period)}</span>
            </label>
            <div class="doc-career-btns">
              <button type="button" data-c-up="${idx}" ${idx === 0 ? 'disabled' : ''}>▲</button>
              <button type="button" data-c-down="${idx}" ${idx === docState.careers.length - 1 ? 'disabled' : ''}>▼</button>
            </div>
          </div>
          ${isResume ? `
            <textarea class="doc-mini-ta" rows="2" data-c-short="${idx}">${esc(c.shortDesc)}</textarea>
          ` : `
            <textarea class="doc-mini-ta" rows="4" data-c-bullets="${idx}" placeholder="줄바꿈으로 항목 구분">${esc(c.bullets.join('\n'))}</textarea>
          `}
        </div>
      `).join('');

      list.querySelectorAll('[data-c-toggle]').forEach(el => {
        el.addEventListener('change', () => {
          docState.careers[+el.dataset.cToggle].enabled = el.checked;
          saveDocState(); renderCareerItems(); refreshPreview();
        });
      });
      list.querySelectorAll('[data-c-up]').forEach(el => {
        el.addEventListener('click', () => {
          const i = +el.dataset.cUp;
          if (i > 0) {
            [docState.careers[i - 1], docState.careers[i]] = [docState.careers[i], docState.careers[i - 1]];
            saveDocState(); renderCareerItems(); refreshPreview();
          }
        });
      });
      list.querySelectorAll('[data-c-down]').forEach(el => {
        el.addEventListener('click', () => {
          const i = +el.dataset.cDown;
          if (i < docState.careers.length - 1) {
            [docState.careers[i + 1], docState.careers[i]] = [docState.careers[i], docState.careers[i + 1]];
            saveDocState(); renderCareerItems(); refreshPreview();
          }
        });
      });
      list.querySelectorAll('[data-c-short]').forEach(el => {
        el.addEventListener('input', () => {
          docState.careers[+el.dataset.cShort].shortDesc = el.value;
          saveDocState(); refreshPreview();
        });
      });
      list.querySelectorAll('[data-c-bullets]').forEach(el => {
        el.addEventListener('input', () => {
          docState.careers[+el.dataset.cBullets].bullets = el.value.split('\n').map(s => s.trim()).filter(Boolean);
          saveDocState(); refreshPreview();
        });
      });
    };

    // Preset & field bindings
    container.querySelectorAll('[data-doc-preset]').forEach(btn => {
      btn.addEventListener('click', () => {
        const co = docState.targetCompany;
        docState = defaultDocState(btn.dataset.docPreset);
        docState.targetCompany = co;
        saveDocState();
        mount(mode, container);
      });
    });
    document.getElementById('docResetBtn').addEventListener('click', () => {
      docState = defaultDocState('b2b_ax');
      saveDocState();
      mount(mode, container);
    });
    document.getElementById('docTargetCo').addEventListener('input', e => { docState.targetCompany = e.target.value; saveDocState(); refreshPreview(); });
    document.getElementById('docShowUrl').addEventListener('change', e => { docState.showWebUrl = e.target.checked; saveDocState(); refreshPreview(); });

    if (isResume) {
      document.getElementById('docShowPhoto').addEventListener('change', e => { docState.showPhoto = e.target.checked; saveDocState(); refreshPreview(); });
      document.getElementById('docHeadline').addEventListener('input', e => { docState.headline = e.target.value; saveDocState(); refreshPreview(); });
      document.getElementById('docSummary').addEventListener('input', e => { docState.summary = e.target.value; saveDocState(); refreshPreview(); });
      document.getElementById('docSkills').addEventListener('input', e => { docState.skills = e.target.value; saveDocState(); refreshPreview(); });
    } else {
      document.getElementById('docAspiration').addEventListener('input', e => { docState.aspiration = e.target.value; saveDocState(); refreshPreview(); });
    }

    document.getElementById('docPrintPdfBtn').addEventListener('click', () => {
      printVectorPdf(isResume ? buildResumeHtml(docState) : buildCareerHtml(docState));
    });

    renderCareerItems();
    refreshPreview();
  }

  window.CJWDocBuilder = { mount };
})();
