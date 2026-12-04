/* =========================================================
   CJW Admin Studio — Resume (1p A4) & Career Description (2p A4) Builder
   100% Client-Side, Live A4 Preview + 1-Click Vector PDF Export
   ========================================================= */
(function () {
  const RESUME_KEY = 'cjw_admin_resume_v1';
  const CAREER_KEY = 'cjw_admin_career_v1';

  const RESUME_PRESETS = {
    b2b_ax: {
      label: '대기업·B2B·AX (디오/SI)',
      headline: '실무형 프로덕트 디자이너 · 웹/모바일 UI·UX · 디자인 시스템 · AI 프로토타이핑',
      summary: '복잡한 B2B·금융·IoT 업무 흐름을 직관적인 정보 구조(IA)와 웹·모바일 공통 디자인 시스템으로 해결하는 실무형 UI/UX 디자이너입니다. 제조 MES/ERP, 금융 고령자 접근성, 스마트홈 OS, 대형 게임 포털까지 다양한 도메인에서 화면 설계부터 Figma 컴포넌트·HTML/CSS 퍼블리싱·Git 기반 협업·AI(AX) 고속 프로토타이핑까지 직접 실행하며 개발팀과 밀도 높게 협업해 왔습니다.',
      skills: 'Figma, Design System, UX Architecture / IA, Responsive Web, Accessibility (고대비), HTML / CSS, Git / GitHub, GenAI (Claude · Gemini), Flutter, Adobe XD, ProtoPie, Photoshop · Illustrator, Unity3D',
      showWebUrl: true,
      order: ['mes', 'ing', 'indie', 'ht', 'bluestone', 'nexon', 'prev']
    },
    lead: {
      label: '시니어 리드·임베디드·IoT',
      headline: '실무형 프로덕트 디자이너 · UX 아키텍처 · 전사 디자인 시스템 · AI 프로토타이핑',
      summary: '스마트홈 임베디드 OS(6년 · UX개발팀 신설/리딩), 금융·보험(AIA생명), 제조 MES/ERP, 대형 게임(넥슨 5년)까지 전 도메인을 아우르는 실무형 프로덕트 디자이너입니다. 초기 0 to 1 단독 설계부터 전사 디자인 시스템 거버넌스 수립, 유관부서·1군 건설사 이해관계자 조율 및 AI 기반 프로토타이핑 혁신까지 직접 실행합니다.',
      skills: 'Figma, Design System Governance, UX Architecture / IA, IoT / Embedded OS, B2B SaaS, Responsive Web, Adobe XD, GenAI (Claude · Gemini), Flutter, HTML / CSS, Git / GitHub, ProtoPie, Unity3D',
      showWebUrl: true,
      order: ['ht', 'mes', 'ing', 'indie', 'bluestone', 'nexon', 'prev']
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
        '웹 퍼블리싱 & Git 기반 운영: HTML/CSS/JS 기반 반응형 포트폴리오 허브 및 인터랙티브 웹 프로토타입을 직접 구현하고 Git/GitHub Pages로 지속 배포·관리'
      ]
    },
    {
      id: 'ht', enabled: true,
      period: '2018.05 – 2024.03', dur: '5년 11개월',
      org: '현대에이치티(주)', role: 'UX개발팀 수석연구원(팀장) · 스마트홈 OS & IoT',
      shortDesc: '안드로이드 커스텀 OS 월패드·HT HOME·imazu 2.0 초기 100% 단독 기획/디자인 후 UX개발팀 신설·채용·디렉팅, 현대·포스코·금호·한양 등 1군 건설사 7~24인치 멀티 폼팩터 확장',
      sub: '주요 업무: 스마트홈 Android Custom OS 월패드(7~24인치), 로비폰, 연동 모바일 앱(HT HOME·imazu 2.0), 입주민 웹 총괄',
      bullets: [
        '0 to 1 단독 구축 및 UX개발팀 빌딩: Android Custom OS 월패드·HT HOME·imazu 2.0 초기 100% 단독 기획·디자인 완성 후, 이를 기반으로 UX개발팀 신설·채용·R&R 분담 및 전사 디렉팅 수행',
        '전사 멀티 폼팩터 디자인 시스템 구축: Adobe XD 기반 문자 스타일·컬러 에셋·공통 시스템바 표준 수립 및 7·10.1·13.3·24인치 가로/세로 전 라인업 일괄 적용',
        '1군 건설사 B2B 맞춤형 확장 및 협업: 현대건설, 포스코건설(10.1/13.3인치·PSQC 시운전 웹), 현대엔지니어링, 금호건설, 한양건설, 대우건설 및 HW·SW·QA 유관부서 협업, 10.1인치 안면인식 로비폰 양산'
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
        'YNK(플레이위드)코리아 (웹팀 파트장, 2008.07–2010.10): 로한·씰온라인·스팅 등 주요 게임 포털 리뉴얼 및 웹게임 UI/UX 총괄',
        '비엠소프트 (대리, 2008.03–2008.07): 아마추어 e스포츠 리그 플랫폼(WAPL) 웹사이트 0 to 1 신규 기획·UI/UX 구축',
        '씨앤디 (2005.12–2006.12): PHP/MySQL 기반 사업부 웹사이트 풀스택 구축 및 3ds Max 3D 공간 시뮬레이션 제작'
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
      headline: p.headline,
      summary: p.summary,
      skills: p.skills,
      aspiration: '관리 업무에 머무르기보다 현장에서 Figma·HTML/CSS·Git·AI 프로토타이핑으로 직접 설계하고 구현하며, 기획·개발·QA 동료와 같은 언어로 기민하게 소통하는 실무형 프로덕트 디자이너입니다. 복잡한 도메인의 업무 흐름을 명쾌한 정보 구조와 확장 가능한 공통 디자인 시스템으로 정리해, 합류 즉시 프로젝트 완성도와 제작 속도를 끌어올리겠습니다.',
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
    const skillList = st.skills.split(',').map(s => s.trim()).filter(Boolean);
    const urlLine = st.showWebUrl
      ? `<div>웹 포트폴리오: <a href="${esc(st.webUrl)}">${esc(st.webUrl.replace(/^https?:\/\//, '').replace(/\/$/, ''))}</a></div>`
      : '';
    return `<!DOCTYPE html><html lang="ko"><head><meta charset="UTF-8"><title>${esc(st.nameKr)}_이력서${st.targetCompany ? '_' + esc(st.targetCompany) : ''}</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
<style>
  @page { size: A4; margin: 0; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: 'Pretendard','Malgun Gothic',sans-serif; background:#fff; color:#0f172a; -webkit-print-color-adjust:exact; print-color-adjust:exact; }
  .page { width:210mm; min-height:297mm; padding:15mm 16mm 14mm; display:flex; flex-direction:column; justify-content:space-between; }
  .header { display:flex; justify-content:space-between; align-items:flex-end; padding-bottom:12px; border-bottom:2px solid #0f172a; margin-bottom:13px; }
  .name-row { display:flex; align-items:baseline; gap:10px; }
  .name-kr { font-size:26px; font-weight:900; letter-spacing:-0.03em; }
  .name-en { font-size:13px; font-weight:600; color:#64748b; }
  .headline { font-size:11.8px; font-weight:700; color:#0055ff; margin-top:5px; }
  .contact { text-align:right; font-size:9.8px; line-height:1.65; color:#334155; }
  .contact a { color:#0055ff; text-decoration:none; font-weight:700; }
  .summary-box { background:#f8fafc; border:1px solid #e2e8f0; border-left:3.5px solid #0055ff; border-radius:6px; padding:10px 13px; margin-bottom:13px; font-size:10.1px; line-height:1.62; color:#1e293b; }
  .section { margin-bottom:12px; }
  .sec-title { font-size:10.8px; font-weight:800; letter-spacing:0.06em; text-transform:uppercase; color:#0055ff; display:flex; align-items:center; gap:8px; margin-bottom:7px; }
  .sec-title::after { content:""; flex:1; height:1px; background:#e2e8f0; }
  .career-table { width:100%; border-collapse:collapse; }
  .career-table tr { border-bottom:1px solid #f1f5f9; }
  .career-table tr:last-child { border-bottom:none; }
  .career-table td { padding:6px 0; vertical-align:top; }
  .c-period { width:22%; font-size:9.1px; font-weight:700; color:#475569; padding-right:8px; }
  .c-period .dur { display:block; font-size:8.2px; font-weight:500; color:#94a3b8; margin-top:1px; }
  .c-org { width:24%; font-size:9.9px; font-weight:800; color:#0f172a; padding-right:8px; }
  .c-org .role { display:block; font-size:8.4px; font-weight:600; color:#0055ff; margin-top:1px; }
  .c-desc { width:54%; font-size:9.2px; line-height:1.48; color:#334155; }
  .two-col { display:grid; grid-template-columns:1.15fr 0.85fr; gap:14px; }
  .skill-wrap { display:flex; flex-wrap:wrap; gap:4.5px; }
  .skill-pill { font-size:8.7px; font-weight:700; padding:3.5px 8px; border-radius:999px; background:#eff6ff; color:#1d4ed8; border:1px solid #bfdbfe; }
  .edu-list { list-style:none; font-size:9.1px; line-height:1.65; color:#334155; }
  .edu-list li { display:flex; justify-content:space-between; border-bottom:1px dashed #e2e8f0; padding:3px 0; }
  .edu-list li:last-child { border-bottom:none; }
  .edu-list .e-date { color:#64748b; font-size:8.5px; font-weight:600; }
  .footer-note { margin-top:8px; padding-top:7px; border-top:1px solid #e2e8f0; display:flex; justify-content:space-between; font-size:8.5px; color:#94a3b8; }
</style></head><body>
<div class="page"><div>
  <header class="header">
    <div>
      <div class="name-row"><span class="name-kr">${esc(st.nameKr)}</span><span class="name-en">${esc(st.nameEn)}</span></div>
      <div class="headline">${esc(st.headline)}</div>
    </div>
    <div class="contact">
      <div>${esc(st.phone)} &nbsp;|&nbsp; ${esc(st.email)}</div>
      <div>${esc(st.address)}</div>
      ${urlLine}
    </div>
  </header>
  <div class="summary-box">${esc(st.summary)}</div>
  <section class="section">
    <div class="sec-title">Career History · 주요 경력 (총 16년 10개월)</div>
    <table class="career-table">
      ${enabled.map(c => `<tr>
        <td class="c-period">${esc(c.period)}<span class="dur">${esc(c.dur)}</span></td>
        <td class="c-org">${esc(c.org)}<span class="role">${esc(c.role)}</span></td>
        <td class="c-desc">${esc(c.shortDesc)}</td>
      </tr>`).join('')}
    </table>
  </section>
  <div class="two-col">
    <section class="section" style="margin-bottom:0;">
      <div class="sec-title">Skills &amp; Tools</div>
      <div class="skill-wrap">${skillList.map(s => `<span class="skill-pill">${esc(s)}</span>`).join('')}</div>
    </section>
    <section class="section" style="margin-bottom:0;">
      <div class="sec-title">Education &amp; Certification</div>
      <ul class="edu-list">
        <li><span><strong>학점은행제</strong> 시각디자인학과 (학사 · 4.25/4.5)</span><span class="e-date">2008.02 졸업</span></li>
        <li><span><strong>청강문화산업대학</strong> 애니메이션과</span><span class="e-date">2004.02 졸업</span></li>
        <li><span><strong>시각디자인산업기사</strong> (한국산업인력공단)</span><span class="e-date">2006.05 취득</span></li>
        <li><span><strong>병역사항</strong> 육군 병장 만기 제대</span><span class="e-date">2002.02 전역</span></li>
      </ul>
    </section>
  </div>
</div>
<div class="footer-note">
  <span>본 이력서에 기재된 모든 사항은 사실과 다름없음을 확인합니다.</span>
  <span>${esc(st.nameKr)} · Resume${st.targetCompany ? ' (' + esc(st.targetCompany) + ')' : ''} · 1 / 1</span>
</div></div></body></html>`;
  }

  function buildCareerHtml(st) {
    const enabled = st.careers.filter(c => c.enabled);
    const p1 = enabled.slice(0, 3);
    const p2 = enabled.slice(3);
    const renderBlock = (c, idx) => `<div class="exp-block ${idx < 2 ? 'highlight' : ''}">
      <div class="exp-head">
        <div><span class="exp-org">${idx + 1}. ${esc(c.org)}</span><span class="exp-role">${esc(c.role)}</span></div>
        <div class="exp-period">${esc(c.period)}${c.dur ? ' (' + esc(c.dur) + ')' : ''}</div>
      </div>
      ${c.sub ? `<div class="exp-sub">${esc(c.sub)}</div>` : ''}
      <ul class="exp-list">${c.bullets.map(b => `<li>${esc(b)}</li>`).join('')}</ul>
    </div>`;

    return `<!DOCTYPE html><html lang="ko"><head><meta charset="UTF-8"><title>${esc(st.nameKr)}_경력기술서${st.targetCompany ? '_' + esc(st.targetCompany) : ''}</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
<style>
  @page { size: A4; margin: 0; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family:'Pretendard','Malgun Gothic',sans-serif; background:#fff; color:#0f172a; -webkit-print-color-adjust:exact; print-color-adjust:exact; }
  .page { width:210mm; min-height:297mm; padding:15mm 16mm 14mm; display:flex; flex-direction:column; justify-content:space-between; page-break-after:always; }
  .page:last-child { page-break-after:auto; }
  .doc-header { display:flex; justify-content:space-between; align-items:flex-end; padding-bottom:10px; border-bottom:2px solid #0f172a; margin-bottom:12px; }
  .doc-title { font-size:20px; font-weight:900; }
  .doc-title span { color:#0055ff; }
  .doc-meta { font-size:9.3px; color:#475569; text-align:right; line-height:1.5; }
  .doc-meta a { color:#0055ff; font-weight:700; text-decoration:none; }
  .exp-block { border:1px solid #e2e8f0; border-radius:8px; padding:10px 13px; margin-bottom:10px; background:#fff; }
  .exp-block.highlight { border-color:#bfdbfe; background:#fcfdff; }
  .exp-head { display:flex; justify-content:space-between; align-items:baseline; margin-bottom:5px; padding-bottom:5px; border-bottom:1px solid #f1f5f9; }
  .exp-org { font-size:11px; font-weight:800; color:#0f172a; }
  .exp-role { font-size:9px; font-weight:700; color:#0055ff; margin-left:6px; }
  .exp-period { font-size:8.8px; font-weight:700; color:#64748b; }
  .exp-sub { font-size:9.1px; font-weight:700; color:#334155; margin-bottom:4px; }
  .exp-list { list-style:none; font-size:9px; line-height:1.55; color:#334155; }
  .exp-list li { padding-left:10px; position:relative; margin-bottom:2.5px; }
  .exp-list li::before { content:"•"; position:absolute; left:0; color:#0055ff; font-weight:900; }
  .note-box { background:#eff6ff; border:1px solid #bfdbfe; border-radius:7px; padding:10px 13px; font-size:9.2px; line-height:1.6; color:#1e3a8a; }
  .note-box .n-title { font-size:9.8px; font-weight:800; color:#0055ff; margin-bottom:4px; }
  .footer-note { padding-top:7px; border-top:1px solid #e2e8f0; display:flex; justify-content:space-between; font-size:8.5px; color:#94a3b8; }
</style></head><body>
<div class="page"><div>
  <header class="doc-header">
    <div class="doc-title">경력기술서 <span>· ${esc(st.nameKr)}</span></div>
    <div class="doc-meta">
      <div>${esc(st.phone)} &nbsp;|&nbsp; ${esc(st.email)}</div>
      ${st.showWebUrl ? `<div>웹 포트폴리오: <a href="${esc(st.webUrl)}">${esc(st.webUrl)}</a></div>` : ''}
    </div>
  </header>
  ${p1.map((c, i) => renderBlock(c, i)).join('')}
</div>
<div class="footer-note"><span>${esc(st.nameKr)} · 경력기술서${st.targetCompany ? ' (' + esc(st.targetCompany) + ')' : ''}</span><span>1 / ${p2.length ? 2 : 1}</span></div></div>
${p2.length ? `<div class="page"><div>
  <header class="doc-header">
    <div class="doc-title">경력기술서 <span>· ${esc(st.nameKr)}</span></div>
    <div class="doc-meta"><div>${esc(st.headline)}</div><div>${esc(st.phone)} &nbsp;|&nbsp; ${esc(st.email)}</div></div>
  </header>
  ${p2.map((c, i) => renderBlock(c, i + 3)).join('')}
  <div class="note-box"><div class="n-title">협업 철학 및 입사 후 포부</div>${esc(st.aspiration)}</div>
</div>
<div class="footer-note"><span>${esc(st.nameKr)} · 경력기술서${st.targetCompany ? ' (' + esc(st.targetCompany) + ')' : ''}</span><span>2 / 2</span></div></div>` : ''}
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
                <span>웹 포트폴리오 URL 표시</span>
              </label>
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
