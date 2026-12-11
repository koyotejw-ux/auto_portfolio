import os
import glob
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageEnhance, ImageFilter

ROOT_DIR = r"d:\097.flutter_project\auto_portfolio"
OUT_BASE = os.path.join(ROOT_DIR, "enterprise_portfolio")
ASSETS_DIR = os.path.join(OUT_BASE, "assets")
COVER_SRC = os.path.join(ASSETS_DIR, "cover_cjw.jpg")
SLIDES_DIR = os.path.join(OUT_BASE, "behance_slides")
os.makedirs(SLIDES_DIR, exist_ok=True)

# CJW Dark Constellation Brand Palette (sampled from uploaded cover)
BG_OBS = (0, 7, 13)          # #00070D exact cover background
GLASS_BG = (6, 19, 32)       # #061320 deep midnight glass
GLASS_BORDER = (20, 48, 76)  # #14304C crisp cyan-tinted hairline
LINE_DARK = (18, 40, 62)     # #12283E architectural divider
CYAN_PRI = (27, 149, 224)    # #1B95E0 CJW electric blue
CYAN_BRT = (56, 189, 248)    # #38BDF8 luminous node cyan
CYAN_SOFT = (125, 211, 252)  # #7DD3FC soft ice cyan
LIME_DOT = (181, 224, 46)    # #B5E02E CJW signature lime dot
TXT_WHT = (248, 251, 255)    # #F8FBFF pure crisp white
TXT_SLV = (156, 176, 198)    # #9CB0C6 cool silver secondary
TXT_MUT = (100, 122, 146)    # #647A92 muted slate metadata

W, H = 1920, 1080

def get_font(size, weight='regular'):
    mapping = {
        'light': [
            r"C:\Windows\Fonts\Pretendard-Light.ttf",
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Light.ttf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'regular': [
            r"C:\Windows\Fonts\Pretendard-Regular.ttf",
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Regular.ttf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'medium': [
            r"C:\Windows\Fonts\Pretendard-Medium.ttf",
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Medium.ttf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'semibold': [
            r"C:\Windows\Fonts\Pretendard-SemiBold.ttf",
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-SemiBold.ttf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
        'bold': [
            r"C:\Windows\Fonts\Pretendard-Bold.ttf",
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Bold.ttf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
        'black': [
            r"C:\Windows\Fonts\Pretendard-ExtraBold.ttf",
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-ExtraBold.ttf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
    }
    for p in mapping.get(weight, mapping['regular']):
        if os.path.exists(p):
            return ImageFont.truetype(p, int(round(size * 1.333)))
    return ImageFont.load_default()

def is_dark(rgb):
    r, g, b = rgb[:3]
    return (0.299 * r + 0.587 * g + 0.114 * b) < 128

def draw_pill(draw, left_x, cy, text, font, bg, border, fg, pad_x=13, height=26):
    tw = draw.textlength(text, font=font)
    bw = tw + pad_x * 2
    draw.rounded_rectangle([left_x, cy - height // 2, left_x + bw, cy + height // 2], radius=height // 2, fill=bg, outline=border, width=1)
    draw.text((left_x + bw / 2, cy), text, font=font, fill=fg, anchor='mm')
    return bw

# Optimal 36-page Role-Differentiated Enterprise Curation:
# Every project highlights a distinct, non-overlapping senior superpower
# - 01 Check&Pay (6p): 0->1 Mobile App Planning & Full-stack UX/UI
# - 02 Fortune Match (3p): Data Visualization & Emotional Interaction
# - 03 Smart DCA (3p): AI Voice Input UX & Financial Quant App
# - 04 CodeBridgeX MES (3p): B2B Multi-Device Design System
# - 05 AIA+ Phase 2 (7p): Financial Regulation Planning & Official Wireframe Spec
# - 06 Land Platform (3p): High-Density GIS & Valuation Simulation UX
# - 07 HT Wallpad (9p): Embedded OS Planning, W3C Semantic DS & Commercial App PL
PROJECTS = [
    {
        "num": "01",
        "dir": "zeropass",
        "name": "체크앤페이",
        "domain": "핀테크 · 수납 자동화",
        "role": "기획 · UX/UI 100%",
        "impact": "1초 원터치 출결 키오스크 및 학원 수납·정산 자동화 앱",
        "accent": (13, 148, 136),
        "accent_light": (45, 212, 191),
        "pill_bg": (240, 253, 250),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "시장 분석 및 문제 정의"),
            (4, "정보 구조 (IA)"),
            (5, "핵심 사용자 플로우"),
            (10, "모바일 상용 화면"),
        ],
    },
    {
        "num": "02",
        "dir": "ftmt",
        "name": "포춘매치",
        "domain": "라이프스타일 · 앱",
        "role": "기획 · UX/UI 100%",
        "impact": "오행 레이더 차트 및 92% 정밀 궁합 매칭 인터랙션 설계",
        "accent": (124, 58, 237),
        "accent_light": (250, 204, 21),
        "pill_bg": (245, 243, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (7, "다크 모드 디자인 시스템"),
            (8, "데이터 시각화 · 오행 레이더"),
            (10, "모바일 상용 화면"),
        ],
    },
    {
        "num": "03",
        "dir": "smart_dca",
        "name": "스마트 물타기 계산기",
        "domain": "금융 · AI 퀀트 앱",
        "role": "기획 · UX/UI 100%",
        "impact": "0.2초 AI 음성 입력 및 목표 평단가 역산 엔진 상용 출시",
        "accent": (0, 102, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (8, "AI UX · 0.2초 음성 입력"),
            (10, "모바일 상용 화면"),
        ],
    },
    {
        "num": "04",
        "dir": "mes_solution",
        "name": "SAM MES & ERP",
        "domain": "B2B · 스마트 팩토리",
        "role": "기획 · UX/UI 100%",
        "impact": "역할별 맞춤 관제 및 PC·태블릿·모바일 통합 생산관리 SaaS",
        "accent": (0, 85, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            ("custom_mes_ux", "핵심 UX 기획 · 역할별 MES+ERP 통합"),
            (4, "역할별 권한 IA · 수주~출하 플로우"),
            (6, "UI 와이어프레임 · 4대 핵심 화면 검증"),
            (7, "B2B 멀티디바이스 디자인 시스템"),
            (10, "PC·태블릿·모바일 상용 화면"),
        ],
    },
    {
        "num": "05",
        "dir": "aia_phase2",
        "name": "AIA+ 페이즈 2",
        "domain": "금융 · 보험 규제 UX",
        "role": "기획 · 화면설계 총괄",
        "impact": "금융위 고령자 가이드라인 100% 준수 · 1-Tap 시니어 모드 고도화",
        "accent": (211, 17, 69),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "문제 정의 및 규제 리서치"),
            (4, "핵심 인사이트 도출"),
            (5, "모드 전환 분기 플로우차트"),
            (8, "메인화면 일반 vs 고령자 비교"),
            (10, "보험료 납입 · 대출 상환 프로세스"),
        ],
    },
    {
        "num": "06",
        "dir": "land_platform",
        "name": "토지개발 분석 플랫폼",
        "domain": "B2B · 프롭테크",
        "role": "기획 · UX/UI 100%",
        "impact": "GIS 토지 분석부터 투자비·수익성 시뮬레이션까지 원스톱 설계",
        "accent": (5, 150, 105),
        "accent_light": (52, 211, 153),
        "pill_bg": (236, 253, 245),
        "slides": [
            (1, "프로젝트 개요"),
            (8, "핵심 기능 · GIS 토지 분석"),
            (11, "모바일 6대 핵심 화면"),
        ],
    },
    {
        "num": "07",
        "dir": "ht_wallpad",
        "name": "현대HT 안드로이드 월패드",
        "domain": "임베디드 OS · IoT",
        "role": "PL · UX/UI 100%",
        "impact": "1군 건설사 차세대 스마트홈 커스텀 OS 및 연동 모바일 앱 2종 상용화",
        "accent": (244, 0, 68),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "경쟁사 분석"),
            (3, "사용자 리서치 · 페르소나/여정"),
            (5, "정보 구조 (IA) 및 방문자 플로우"),
            (6, "멀티 스크린 와이어프레임"),
            (7, "Adobe XD 디자인 시스템"),
            (10, "핵심 상용 UI · 소통/제어"),
            (11, "핵심 상용 UI · 냉난방/정보"),
            (12, "모바일 앱 연동"),
            (14, "건설사 B2B 확장 · 멀티 폼팩터 & UX개발팀 디렉팅"),
        ],
    },
]

TOTAL_PAGES = 2 + sum(len(p["slides"]) for p in PROJECTS)

def draw_master_footer(draw, page_num, left_bold, left_sub, accent, dark_mode=False):
    line_col = (40, 50, 68) if dark_mode else (226, 232, 240)
    draw.line([(100, 995), (1820, 995)], fill=line_col, width=1)
    f_b = get_font(11.5, 'bold')
    draw.text((100, 1020), left_bold, font=f_b, fill=accent, anchor='lm')
    wb = draw.textlength(left_bold, font=f_b)
    sub_col = (148, 163, 184)
    draw.text((100 + wb + 14, 1020), f"·   {left_sub}", font=get_font(11, 'medium'), fill=sub_col, anchor='lm')
    page_col = (203, 213, 225) if dark_mode else (100, 116, 139)
    draw.text((1820, 1020), f"{page_num:02d} / {TOTAL_PAGES:02d}", font=get_font(11.5, 'bold'), fill=page_col, anchor='rm')

# =============================================================
# CJW BRAND BACKDROP & LOGO HELPERS (derived from cover_cjw.jpg)
# =============================================================
def make_cjw_dark_backdrop(mesh_intensity=0.35, right_shift=0):
    """Creates #00070D obsidian canvas seamlessly blended with the cover's polygonal mesh."""
    canvas = Image.new("RGB", (W, H), BG_OBS)
    if not os.path.exists(COVER_SRC):
        return canvas
    src = Image.open(COVER_SRC).convert("RGB")
    # Crop right-side polygonal constellation area (x=400..1024, y=0..576)
    mesh = src.crop((400, 0, src.width, src.height))
    mesh_w = int(round(mesh.width * (H / mesh.height)))
    mesh = mesh.resize((mesh_w, H), Image.Resampling.LANCZOS)
    if mesh_intensity < 1.0:
        mesh = ImageEnhance.Brightness(mesh).enhance(mesh_intensity)

    # Smooth horizontal left-edge fade mask so mesh melts seamlessly into #00070D
    fade_w = 280
    mask = Image.new("L", (mesh_w, H), 255)
    mdraw = ImageDraw.Draw(mask)
    for x in range(fade_w):
        alpha = int(255 * ((x / fade_w) ** 1.6))
        mdraw.line([(x, 0), (x, H)], fill=alpha)

    layer = Image.new("RGB", (W, H), BG_OBS)
    px = W - mesh_w + right_shift
    layer.paste(mesh, (px, 0), mask)
    return ImageChops.lighter(canvas, layer)


def paste_cjw_logo(im, x, y, target_h=30):
    """Pastes the crisp CJW brand mark from cover_cjw.jpg seamlessly onto #00070D."""
    if not os.path.exists(COVER_SRC):
        return 0
    src = Image.open(COVER_SRC).convert("RGB")
    logo = src.crop((92, 316, 355, 396))
    target_w = int(round(logo.width * (target_h / logo.height)))
    logo = logo.resize((target_w, target_h), Image.Resampling.LANCZOS)
    logo = logo.filter(ImageFilter.UnsharpMask(radius=1.0, percent=70, threshold=2))
    region = im.crop((x, y, x + target_w, y + target_h))
    blended = ImageChops.lighter(region, logo)
    im.paste(blended, (x, y))
    return target_w


# =============================================================
# PAGE 01: USER-SELECTED CJW DARK CONSTELLATION COVER
# =============================================================
def make_page_01_cover():
    im = Image.open(COVER_SRC).convert("RGB").resize((W, H), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=1.2, percent=85, threshold=2))
    out_p = os.path.join(SLIDES_DIR, "slide_01.png")
    im.save(out_p, quality=95)
    return im


# =============================================================
# PAGE 02: PURE ULTRA-MINIMAL KOREAN INDEX (ZERO BULLETS/BARS)
# =============================================================
def make_page_02_index():
    im = make_cjw_dark_backdrop(mesh_intensity=0.20, right_shift=60)
    draw = ImageDraw.Draw(im)

    # Left Pure Typographic Anchor (Zero top header, zero bullets, zero underline bars)
    draw.text((110, 212), "Case Studies", font=get_font(36, 'bold'), fill=TXT_WHT)
    draw.text((110, 278), f"{len(PROJECTS)} Projects  ·  {TOTAL_PAGES} Pages", font=get_font(12.5, 'regular'), fill=TXT_MUT)

    # Right Ultra-Clean Single-Line 7-Project List (Unified Product-Only Descriptions)
    rx = 540
    short_tags = [
        "학원 원터치 출결 키오스크 및 수납 자동화 앱",
        "오행 레이더 차트 기반 사주·궁합 라이프스타일 앱",
        "AI 음성 입력 지원 주식 평단가·목표가 계산 앱",
        "역할별 맞춤 화면 제공 MES·ERP 통합 생산관리 플랫폼",
        "고령자 친화 간편모드 보험·금융 모바일 서비스",
        "지번 입력 원클릭 토지 규제·사업성 분석 웹·모바일",
        "1군 건설사 차세대 스마트홈 월패드 OS 및 연동 모바일 앱",
    ]
    cur_p = 3
    row_h = 98 if len(PROJECTS) >= 7 else 112
    start_y = 200
    for idx, proj in enumerate(PROJECTS):
        ry = start_y + idx * row_h
        cy_r = ry + row_h // 2
        end_p = cur_p + len(proj["slides"]) - 1

        draw.line([(rx, ry), (1810, ry)], fill=LINE_DARK, width=1)

        # Clean Cyan Index Number (single restrained accent)
        draw.text((rx, cy_r), proj["num"], font=get_font(13.5, 'semibold'), fill=CYAN_BRT, anchor='lm')

        # Project Name
        draw.text((rx + 60, cy_r), proj["name"], font=get_font(19, 'semibold'), fill=TXT_WHT, anchor='lm')

        # Unified Product Description
        desc_txt = proj.get("toc_desc") or (short_tags[idx] if idx < len(short_tags) else proj["domain"])
        draw.text((1040, cy_r), desc_txt, font=get_font(12.8, 'light'), fill=TXT_SLV, anchor='lm')

        # Clean Page Range
        draw.text((1810, cy_r), f"{cur_p:02d} — {end_p:02d}", font=get_font(13, 'regular'), fill=TXT_MUT, anchor='rm')
        cur_p = end_p + 1

    draw.line([(rx, start_y + len(PROJECTS) * row_h), (1810, start_y + len(PROJECTS) * row_h)], fill=LINE_DARK, width=1)

    draw_master_footer(draw, 2, "정재웅 포트폴리오", f"{len(PROJECTS)}대 핵심 프로젝트 엄선본 ({TOTAL_PAGES}페이지)", CYAN_BRT, dark_mode=True)
    out_p = os.path.join(SLIDES_DIR, "slide_02.png")
    im.save(out_p, quality=95)
    return im


# =============================================================
# CUSTOM SLIDE: MES ROLE-BASED ALL-IN-ONE (MES+ERP) & PRESET UX
# =============================================================
def make_mes_ux_planning_slide(page_num, proj):
    im = Image.new("RGB", (W, H), (248, 250, 252))  # #F8FAFC AIA+ Gold Standard canvas
    draw = ImageDraw.Draw(im)

    def wrap_lines(text, font, max_w):
        words = text.split(' ')
        lines, cur = [], ""
        for w in words:
            test = (cur + " " + w).strip()
            if draw.textlength(test, font=font) <= max_w:
                cur = test
            else:
                if cur:
                    lines.append(cur)
                cur = w
        if cur:
            lines.append(cur)
        return lines

    # 1) Unified Master Header
    draw.line([(100, 48), (1820, 48)], fill=(226, 232, 240), width=1)
    pill_txt = f"{proj['num']} {proj['name']}  ·  핵심 UX 기획 · 역할별 MES+ERP 통합"
    draw_pill(draw, 100, 78, pill_txt, get_font(10.5, 'bold'), proj["pill_bg"], proj["accent"], proj["accent"], pad_x=13, height=26)
    draw.text((1820, 78), proj["domain"], font=get_font(10.5, 'semibold'), fill=(148, 163, 184), anchor='rm')

    # 2) AIA+ Gold Standard Title (33px exact Pretendard Bold + 2px #CBD5E1 hairline divider)
    f_title = get_font(33 / 1.333, 'bold')
    left_t = "Role-Based All-in-One UX"
    w_left = draw.textlength(left_t, font=f_title)
    draw.text((100, 118), left_t, font=f_title, fill=(15, 23, 42))
    sep_x = int(round(100 + w_left + 16))
    draw.line([(sep_x, 124), (sep_x, 150)], fill=(203, 213, 225), width=2)
    draw.text((sep_x + 16, 118), "역할별 맞춤 메뉴 · MES+ERP 통합 · 업종 프리셋 설계", font=f_title, fill=(0, 85, 255))
    draw.text((100, 164), "별도 개별 프로그램 없이 대표이사의 모바일 즉시 의사결정부터 각 담당자 실무까지 하나의 플랫폼에서 완결하는 UX 아키텍처", font=get_font(15 / 1.333, 'regular'), fill=(71, 85, 105))

    # 3) TOP SECTION (y=204..560): 3 Role-Based Dynamic UX Cards
    roles = [
        (
            "ROLE 01 · 대표이사 (CEO)",
            "전사 공정 한눈에 관제 & 모바일 즉시 의사결정",
            (0, 85, 255), (239, 246, 255), (191, 219, 254),
            [
                ("통합 관제", "MES(생산·가동률·납기)와 ERP(매출·손익·결재) 핵심 지표를 한 화면에서 직관 파악"),
                ("모바일 알림", "설비 이상·납기 지연·긴급 결재 등 주요 이슈를 모바일 실시간 알림으로 보고받고 즉시 의사결정"),
                ("비즈 가치", "현장 방문이나 엑셀 취합 대기 없이 언제 어디서든 1분 내 신속한 경영 판단 지원"),
            ],
        ),
        (
            "ROLE 02 · 공장장 / 공정·품질 관리자",
            "생산계획 · 작업지시 · 품질(SPC) 집중 관제 뷰",
            (79, 70, 229), (238, 242, 255), (199, 210, 254),
            [
                ("맞춤 메뉴", "스마트 간트 스케줄러 · 호기별 작업지시 · 자재 수급 · 부적합(CAPA) 관리 메뉴만 노출"),
                ("현장 동기화", "관제실 PC와 현장 10인치 태블릿이 실시간 연동되어 병목 공정 즉시 재배치·지시 배포"),
                ("비즈 가치", "불필요한 회계·인사 메뉴를 권한 단에서 차단해 현장 생산성·품질 관리에 100% 집중"),
            ],
        ),
        (
            "ROLE 03 · 현장 작업자 / 영업·구매 담당자",
            "개별 프로그램 불필요 · 직무 전용 원스톱 업무",
            (13, 148, 136), (240, 253, 250), (153, 246, 228),
            [
                ("직무 전용", "작업자(1-Tap 실적·LOT 스캔) / 영업·구매(수주·발주·재고) 등 본인 역할 메뉴만 경량 노출"),
                ("원스톱 완결", "엑셀·별도 ERP·메신저를 오갈 필요 없이 단일 프로그램 안에서 본인 담당 업무 100% 처리"),
                ("비즈 가치", "방진 장갑 터치 대응 대형 UI와 자동 연계 로직으로 교육 비용·오입력 리스크 최소화"),
            ],
        ),
    ]
    cw = 558
    cgap = 23
    cy1, cy2 = 204, 560
    for i, (badge, title, acc, bg_t, bd_t, rows) in enumerate(roles):
        cx1 = 100 + i * (cw + cgap)
        cx2 = cx1 + cw
        draw.rounded_rectangle([cx1, cy1, cx2, cy2], radius=14, fill=(255, 255, 255), outline=(226, 232, 240), width=1)
        # Subtle top color bar
        draw.rounded_rectangle([cx1 + 24, cy1, cx1 + 110, cy1 + 4], radius=2, fill=acc)
        draw_pill(draw, cx1 + 24, cy1 + 36, badge, get_font(10, 'bold'), bg_t, bd_t, acc, pad_x=11, height=24)
        draw.text((cx1 + 24, cy1 + 64), title, font=get_font(13.5, 'bold'), fill=(15, 23, 42))
        draw.line([(cx1 + 24, cy1 + 98), (cx2 - 24, cy1 + 98)], fill=(241, 245, 249), width=1)

        ry = cy1 + 114
        f_lbl = get_font(10, 'bold')
        f_txt = get_font(10.8, 'regular')
        for r_lbl, r_txt in rows:
            draw.rounded_rectangle([cx1 + 24, ry, cx1 + 104, ry + 24], radius=6, fill=(248, 250, 252), outline=(226, 232, 240), width=1)
            draw.text((cx1 + 64, ry + 12), r_lbl, font=f_lbl, fill=acc, anchor='mm')
            lines = wrap_lines(r_txt, f_txt, cw - 144)
            ly = ry + 1
            for ln in lines[:3]:
                draw.text((cx1 + 118, ly), ln, font=f_txt, fill=(71, 85, 105))
                ly += 21
            ry += 78

    # 4) BOTTOM SECTION (y=584..968): 2 Equal Strategic Architecture Cards
    bw = 848
    by1, by2 = 584, 968

    # Bottom-Left: MES + ERP All-in-One Architecture
    lx1, lx2 = 100, 100 + bw
    draw.rounded_rectangle([lx1, by1, lx2, by2], radius=14, fill=(255, 255, 255), outline=(226, 232, 240), width=1)
    draw_pill(draw, lx1 + 26, by1 + 36, "ALL-IN-ONE ARCHITECTURE", get_font(9.8, 'bold'), (239, 246, 255), (191, 219, 254), (0, 85, 255), pad_x=11, height=24)
    draw.text((lx1 + 26, by1 + 62), "MES와 ERP를 모두 품은 단일 통합 플랫폼 구조", font=get_font(14.5, 'bold'), fill=(15, 23, 42))
    draw.text((lx1 + 26, by1 + 90), "별도 개별 프로그램 없이 제조 현장(MES)과 경영 관리(ERP) 데이터를 하나의 엔진에서 실시간 통합", font=get_font(10.8, 'regular'), fill=(100, 116, 139))

    # Inner 2-pillar diagram
    box_y1, box_y2 = by1 + 128, by1 + 268
    # MES box
    draw.rounded_rectangle([lx1 + 26, box_y1, lx1 + 402, box_y2], radius=10, fill=(248, 250, 252), outline=(191, 219, 254), width=1)
    draw.text((lx1 + 46, box_y1 + 18), "MES · 제조 현장 실행", font=get_font(12, 'bold'), fill=(0, 85, 255))
    mes_items = ["생산 계획 · 작업지시 배포", "실시간 공정 실적 · 설비 OEE", "품질 검사(SPC) · LOT 이력 추적"]
    for idx_m, mt in enumerate(mes_items):
        draw.text((lx1 + 46, box_y1 + 52 + idx_m * 26), f"·  {mt}", font=get_font(10.5, 'medium'), fill=(51, 65, 85))

    # Center '+' badge
    draw.ellipse([lx1 + 410, (box_y1 + box_y2) // 2 - 14, lx1 + 438, (box_y1 + box_y2) // 2 + 14], fill=(0, 85, 255))
    draw.text((lx1 + 424, (box_y1 + box_y2) // 2), "+", font=get_font(14, 'bold'), fill=(255, 255, 255), anchor='mm')

    # ERP box
    draw.rounded_rectangle([lx1 + 446, box_y1, lx2 - 26, box_y2], radius=10, fill=(248, 250, 252), outline=(199, 210, 254), width=1)
    draw.text((lx1 + 466, box_y1 + 18), "ERP · 전사 경영 관리", font=get_font(12, 'bold'), fill=(79, 70, 229))
    erp_items = ["견적 · 수주 · 매출/매입 관리", "BOM 소요량(MRP) · 구매 발주", "창고 재고 · 전자결재 · 인사/근태"]
    for idx_e, et in enumerate(erp_items):
        draw.text((lx1 + 466, box_y1 + 52 + idx_e * 26), f"·  {et}", font=get_font(10.5, 'medium'), fill=(51, 65, 85))

    # Unified Bottom Outcome Strip inside Left Card (exact symmetric 19px top/bottom padding)
    draw.rounded_rectangle([lx1 + 26, by1 + 284, lx2 - 26, by2 - 20], radius=10, fill=(239, 246, 255), outline=(191, 219, 254), width=1)
    draw.text((lx1 + 46, by1 + 311), "단일 플랫폼 실시간 동기화  →  대표이사 모바일 즉시 알림 · 의사결정 & 전 부서 개별 프로그램 제거", font=get_font(11.2, 'bold'), fill=(0, 85, 255), anchor='lm')
    draw.text((lx1 + 46, by1 + 338), "현장 실적 입력 즉시 매출·재고·납기 대시보드에 반영되어 보고 지연 없이 전사 실시간 의사결정 체계 완성", font=get_font(10.2, 'regular'), fill=(71, 85, 105), anchor='lm')

    # Bottom-Right: CodeBridgeX Industry Custom Preset Engine
    rx1, rx2 = lx2 + 24, 1820
    draw.rounded_rectangle([rx1, by1, rx2, by2], radius=14, fill=(255, 255, 255), outline=(226, 232, 240), width=1)
    draw_pill(draw, rx1 + 26, by1 + 36, "INDUSTRY PRESET ENGINE", get_font(9.8, 'bold'), (240, 253, 250), (153, 246, 228), (13, 148, 136), pad_x=11, height=24)
    draw.text((rx1 + 26, by1 + 62), "코드브릿지엑스 사업군 조사 기반 업종별 커스텀 프리셋", font=get_font(14.5, 'bold'), fill=(15, 23, 42))
    draw.text((rx1 + 26, by1 + 90), "고객사 사업군·공정 사전 조사를 바탕으로 업종에 최적화된 메뉴·권한·화면을 프리셋으로 맞춤 제공", font=get_font(10.8, 'regular'), fill=(100, 116, 139))

    # 3-Step Horizontal Pipeline
    steps = [
        ("STEP 01", "사업군 · 공정 사전 조사", "고객사 업종·공정 흐름·\n직무 권한 구조 정밀 진단"),
        ("STEP 02", "역할 · 메뉴 커스텀 설계", "불필요 기능 제거 및 업종\n필수 MES+ERP 모듈 조합"),
        ("STEP 03", "업종 프리셋 즉시 배포", "커스텀 프리셋 원클릭 적용\n→ 도입 즉시 현장 가동"),
    ]
    sw = 248
    sgap = 26
    sy1, sy2 = by1 + 128, by1 + 268
    for idx_s, (snum, stitle, sdesc) in enumerate(steps):
        sx1 = rx1 + 26 + idx_s * (sw + sgap)
        sx2 = sx1 + sw
        draw.rounded_rectangle([sx1, sy1, sx2, sy2], radius=10, fill=(248, 250, 252), outline=(226, 232, 240), width=1)
        draw.text((sx1 + 18, sy1 + 18), snum, font=get_font(9.8, 'bold'), fill=(13, 148, 136))
        draw.text((sx1 + 18, sy1 + 42), stitle, font=get_font(11.5, 'bold'), fill=(15, 23, 42))
        for li, dl in enumerate(sdesc.split('\n')):
            draw.text((sx1 + 18, sy1 + 76 + li * 22), dl, font=get_font(10.2, 'regular'), fill=(71, 85, 105))
        if idx_s < 2:
            ax = sx2 + 6
            ay = (sy1 + sy2) // 2
            draw.text((ax + 7, ay), "→", font=get_font(14, 'bold'), fill=(13, 148, 136), anchor='mm')

    # Bottom 4 Industry Preset Badges inside Right Card (exact symmetric 16px top/bottom padding)
    draw.rounded_rectangle([rx1 + 26, by1 + 284, rx2 - 26, by2 - 20], radius=10, fill=(240, 253, 250), outline=(153, 246, 228), width=1)
    presets = ["사출 · 금형 프리셋", "정밀 가공 프리셋", "전자 조립 · SMT 프리셋", "식품 · 물류 프리셋"]
    px = rx1 + 44
    for ptxt in presets:
        pw = draw_pill(draw, px, by1 + 311, ptxt, get_font(9.8, 'bold'), (255, 255, 255), (153, 246, 228), (13, 148, 136), pad_x=13, height=22)
        px += pw + 12
    draw.text((rx1 + 44, by1 + 341), "업종별 사전 검증된 프리셋 아키텍처로 중소·중견 제조사의 초기 SI 구축 비용 및 도입 기간 80% 단축", font=get_font(10.2, 'regular'), fill=(71, 85, 105), anchor='lm')

    # 5) Unified Master Footer
    draw_master_footer(draw, page_num, f"{proj['num']}. {proj['name']}", proj["impact"], proj["accent"], dark_mode=False)
    out_p = os.path.join(SLIDES_DIR, f"slide_{page_num:02d}.png")
    im.save(out_p, quality=95)
    return im


HERO_SPECS = {
    "zeropass": [
        ("담당 역할", "서비스 기획 100% · UI/UX 디자인 100%", "소상공인 리서치 · 문제 정의 · IA 설계 · 와이어프레임 · UI 총괄"),
        ("진행 기간", "2026.09 - 현재 (지속 고도화)", "2026년 9월 출시 이후 현장 피드백 반영 및 지속 고도화 진행"),
        ("디자인 시스템", "신뢰 기반 토큰 및 컴포넌트 규격", "8pt 베이스라인 · 일렉트릭 블루(#0052FF) · 고대비 12.8:1"),
        ("출시 및 성과", "Android 상용 출시 & 웹 프로토타입", "안심 로컬 보관 아키텍처 탑재 · 60fps 인터랙티브 허브 완성"),
    ],
    "ftmt": [
        ("담당 역할", "서비스 기획 100% · UI/UX 디자인 100%", "페르소나 리서치 · 문제 정의 · IA 설계 · 와이어프레임 · UI 총괄"),
        ("진행 기간", "2026.08 - 현재 (지속 고도화)", "2026년 8월 출시 이후 사용자 피드백 기반 지속 고도화 진행"),
        ("디자인 시스템", "Cosmic Luxury 토큰 · 컴포넌트 규격", "R8/R12/R16 라운딩 · 8pt 베이스라인 · 다크 옵시디언 테마 구축"),
        ("출시 및 성과", "Google Play 비공개 테스트 & 프로토타입", "Android 실기기 검증 완료 · Web 60fps 시뮬레이터 완성"),
    ],
    "smart_dca": [
        ("담당 역할", "서비스 기획 100% · UI/UX 디자인 100%", "리서치 · 문제 정의 · IA 정보 설계 · 와이어프레임 · UI 총괄"),
        ("진행 기간", "2026.07 - 현재 (지속 고도화)", "2026년 7월 첫 출시 후 사용자 피드백 반영 및 지속 고도화"),
        ("디자인 시스템", "FinTech Trust 토큰 · 컴포넌트 규격", "8pt 베이스라인 · 블루 신뢰 팔레트 · 라이트/다크 테마 규격화"),
        ("출시 및 성과", "Google Play 상용 출시 & 웹 프로토타입", "실제 스토어 피드백 반영(v2.0) · 60fps 인터랙티브 체험 구축"),
    ],
    "mes_solution": [
        ("담당 역할", "서비스 기획 100% · UX/UI 디자인 100%", "역할별 맞춤 UX 설계 · MES+ERP 통합 IA · 멀티디바이스 UI 총괄"),
        ("진행 기간", "2025.09 - 2025.12 (4개월)", "MES + ERP 단일 통합 SaaS 기획 및 PC·태블릿·모바일 UI 완성"),
        ("디자인 시스템", "표준 토큰 · 다크/라이트 멀티 테마", "관제실 다크모드와 밝은 현장용 라이트모드를 일관된 토큰으로 설계"),
        ("출시 및 성과", "사업군별 커스텀 프리셋 & 반응형 웹", "PC 관제 · 현장 태블릿 · 대표이사 모바일 연동 및 업종별 프리셋"),
    ],
    "aia_phase2": [
        ("담당 역할", "UI/UX 기획 및 화면설계 총괄", "일반/고령자 메인 · 보험금청구 · 납입 · 조회 · 대출 · 송금 총괄"),
        ("진행 기간", "2025.02 - 2025.06 (5개월)", "금융위 가이드라인 100% 준수 · 고령자 간편홈 & 비대면 개편"),
        ("디자인 시스템", "Qi 글로벌 디자인 시스템 v3.3", "AIA 레드(#D31145) · 고대비 AAA · 단일 소스 멀티 테마"),
        ("출시 및 성과", "과업 완수율 90% · 업무 시간 50% 단축", "고령자 간편홈 & 10대 비대면 서비스 제로-뎁스 개편 완료"),
    ],
    "land_platform": [
        ("담당 역할", "UX 리서치 · UI 설계 · GUI 디자인 100%", "사용자 리서치 · IA 정보 구조 · 와이어프레임 · GUI 총괄"),
        ("진행 기간", "2025.01 - 2025.02 (2개월 완결)", "토지개발 사업성 분석 기획 및 데스크톱·모바일 반응형 완성"),
        ("디자인 시스템", "표준 토큰 기반 프롭테크 디자인 시스템", "Pretendard 타이포 스케일 · 10색 시맨틱 컬러 · 8pt 그리드"),
        ("출시 및 성과", "반응형 웹(PC·모바일) & 분석 시간 -90%", "지자체 14일 수작업 조사를 지번 입력 3초 원클릭 분석으로 혁신"),
    ],
    "ht_wallpad": [
        ("담당 역할", "팀장(PL) · 초기 단독 구축 & 팀 빌딩", "월패드·HT HOME·imazu 2.0 초기 단독 기획/디자인 후 UX개발팀 신설·디렉팅"),
        ("진행 기간", "2018.05 - 2024.02 (6년 장기)", "리눅스 → Android Custom OS 전면 전환 및 1군 건설사 라인업 확장"),
        ("디자인 시스템", "Adobe XD 디자인 시스템 & 에셋", "문자 스타일 · 컬러 에셋 · 7~24인치 멀티 폼팩터 · 공통 시스템바"),
        ("출시 및 성과", "1군 건설사 양산 & 모바일 앱·로비폰 확장", "현대·포스코·금호·한양·대우건설 적용 · imazu 2.0 / 안면인식 로비폰"),
    ],
}


def draw_unified_hero_spec_bar(im, draw, proj, dark_mode):
    """Draws an identical 4-column Korean spec strip with exact pixel-matched Pretendard TTF sizes."""
    specs = HERO_SPECS.get(proj["dir"])
    if not specs:
        return
    bar_y, bar_h = 840, 116
    # Draw ONLY inside the rounded card (radius=16) so ambient radial glow & mockup shadows outside remain 100% untouched!
    card_bg = (14, 20, 36) if dark_mode else (255, 255, 255)
    card_bd = (64, 58, 48) if dark_mode else (226, 232, 240)
    div_col = (46, 48, 62) if dark_mode else (226, 232, 240)
    cat_col = proj["accent_light"] if dark_mode else proj["accent"]
    val_col = (248, 250, 252) if dark_mode else (15, 23, 42)
    sub_col = (148, 163, 184) if dark_mode else (100, 116, 139)

    draw.rounded_rectangle([100, bar_y, 1820, bar_y + bar_h], radius=16, fill=card_bg, outline=card_bd, width=1)

    # Exact pixel-locked Pretendard TTF fonts (100% identical across all 7 hero covers!)
    f_cat = ImageFont.truetype(r"C:\Windows\Fonts\Pretendard-Bold.ttf", 14)
    f_val = ImageFont.truetype(r"C:\Windows\Fonts\Pretendard-Bold.ttf", 18)
    f_sub = ImageFont.truetype(r"C:\Windows\Fonts\Pretendard-Regular.ttf", 13)

    col_w = 1720 // 4
    for i, (cat, val, sub) in enumerate(specs):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, bar_y + 20), (cx, bar_y + bar_h - 20)], fill=div_col, width=1)
        draw.text((cx + 28, bar_y + 21), cat, font=f_cat, fill=cat_col)
        draw.text((cx + 28, bar_y + 46), val, font=f_val, fill=val_col)
        draw.text((cx + 28, bar_y + 76), sub, font=f_sub, fill=sub_col)


def build_all():
    # Clean old slides beyond TOTAL_PAGES
    for old_f in glob.glob(os.path.join(SLIDES_DIR, "slide_*.png")):
        os.remove(old_f)

    pages = []
    pages.append(make_page_01_cover())
    pages.append(make_page_02_index())

    page_num = 3
    slide_meta = [
        (1, "01. 포트폴리오 표지"),
        (2, "02. 프로필 및 목차"),
    ]

    for proj in PROJECTS:
        src_dir = os.path.join(ROOT_DIR, proj["dir"], "behance_slides")
        for s_idx, sec_label in proj["slides"]:
            if s_idx == "custom_mes_ux":
                im = make_mes_ux_planning_slide(page_num, proj)
                pages.append(im)
                slide_meta.append((page_num, f"{page_num:02d}. [{proj['name']}] {sec_label}"))
                page_num += 1
                continue
            src_path = os.path.join(src_dir, f"slide_{s_idx:02d}.png")
            im = Image.open(src_path).convert("RGB")
            draw = ImageDraw.Draw(im)

            # 1) Unified Master Header Strip (y=42..102)
            top_bg = im.getpixel((40, 20))
            dark_top = is_dark(top_bg)
            draw.rectangle([80, 42, 1840, 102], fill=top_bg)
            line_col = (40, 50, 68) if dark_top else (226, 232, 240)
            draw.line([(100, 48), (1820, 48)], fill=line_col, width=1)

            ac_top = proj["accent_light"] if dark_top else proj["accent"]
            pbg_top = (30, 38, 56) if dark_top else proj["pill_bg"]
            pill_txt = f"{proj['num']} {proj['name']}  ·  {sec_label}"
            draw_pill(draw, 100, 78, pill_txt, get_font(10.5, 'bold'), pbg_top, ac_top, ac_top, pad_x=13, height=26)
            draw.text((1820, 78), proj["domain"], font=get_font(10.5, 'semibold'), fill=(148, 163, 184), anchor='rm')

            # 2) Unified Master Footer Strip (y=990..1080) with Master Page Number XX / 36
            bot_bg = im.getpixel((40, 1045))
            dark_bot = is_dark(bot_bg)
            if s_idx == 1:
                draw_unified_hero_spec_bar(im, draw, proj, dark_mode=dark_bot)
            draw.rectangle([0, 990, 1920, 1080], fill=bot_bg)
            ac_bot = proj["accent_light"] if dark_bot else proj["accent"]
            draw_master_footer(draw, page_num, f"{proj['num']}. {proj['name']}", proj["impact"], ac_bot, dark_mode=dark_bot)

            out_p = os.path.join(SLIDES_DIR, f"slide_{page_num:02d}.png")
            im.save(out_p, quality=95)
            pages.append(im)
            slide_meta.append((page_num, f"{page_num:02d}. [{proj['name']}] {sec_label}"))
            page_num += 1

    assert len(pages) == TOTAL_PAGES, f"Expected {TOTAL_PAGES}, got {len(pages)}"

    pdf_path = os.path.join(OUT_BASE, "Jaewoong_Jung_Enterprise_Portfolio_2026.pdf")
    pages[0].save(pdf_path, "PDF", save_all=True, append_images=pages[1:], resolution=100.0, quality=globals().get("PDF_QUALITY", 88))
    pdf_mb = os.path.getsize(pdf_path) / (1024 * 1024)
    print(f"[OK] Built {len(pages)} slides -> {pdf_path} ({pdf_mb:.1f} MB)")

    sections_html = "\n".join([
        f'    <section class="behance-slide-container" id="slide-{num}" data-title="{title}">\n'
        f'      <img class="behance-slide-img" src="behance_slides/slide_{num:02d}.png?v=20261202_v22" alt="{title}" loading="{"eager" if num <= 2 else "lazy"}">\n'
        f'    </section>'
        for num, title in slide_meta
    ])

    html_content = f'''<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>정재웅 통합 포트폴리오 | 대기업 제출용 7대 핵심 프로젝트 ({TOTAL_PAGES}p)</title>
  <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
  <link rel="stylesheet" href="../ht_wallpad/style.css?v=20261128_unified_viewport_v2">
  <style>
    .slide-counter strong {{ color: #60A5FA; }}
    .status-dot {{ background-color: #2563EB; box-shadow: 0 0 10px #2563EB; }}
    .live-status-pill {{
      background: color-mix(in srgb, #2563EB 16%, transparent);
      border-color: color-mix(in srgb, #2563EB 40%, transparent);
      color: #93C5FD;
    }}
    .btn-print {{
      background: linear-gradient(135deg, #2563EB, #3B82F6);
      box-shadow: 0 4px 18px color-mix(in srgb, #2563EB 40%, transparent);
    }}
    .rail-item.active .rail-dot {{
      background: #60A5FA;
      box-shadow: 0 0 12px #2563EB;
    }}
  </style>
</head>
<body>
  <aside class="global-control-bar" aria-label="Deck Controls">
    <div class="dock-left">
      <a href="../index.html" class="btn-dock-hub" title="메인 포트폴리오 허브로 이동" aria-label="메인 허브로 이동"><svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><path d="M19 12H5M12 19l-7-7 7-7"/></svg><span>허브</span></a>
      <span class="live-status-pill">
        <span class="status-dot"></span>
        대기업 제출용 통합 포트폴리오 · 7대 프로젝트
      </span>
      <span class="deck-title">정재웅 · Product Design Portfolio</span>
    </div>

    <div class="dock-center">
      <button class="nav-arrow-btn" id="btn-prev" title="이전 슬라이드 (←, ↑)" aria-label="Previous Slide">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><path d="M15 18l-6-6 6-6"/></svg>
      </button>
      <span class="slide-counter" id="slide-counter">SLIDE <strong id="curr-num">01</strong> / {TOTAL_PAGES:02d}</span>
      <button class="nav-arrow-btn" id="btn-next" title="다음 슬라이드 (→, ↓, Space)" aria-label="Next Slide">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><path d="M9 18l6-6-6-6"/></svg>
      </button>
    </div>

    <div class="dock-right">
      <button class="btn-icon" id="btn-fitscreen" title="화면 높이 맞춤 토글 (W)" aria-label="Toggle Fit Window">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <rect x="2" y="3" width="20" height="14" rx="2" ry="2"/>
          <line x1="8" y1="21" x2="16" y2="21"/>
          <line x1="12" y1="17" x2="12" y2="21"/>
        </svg>
      </button>
      <button class="btn-icon" id="btn-fullscreen" title="전체화면 (F)" aria-label="Toggle Fullscreen">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M8 3H5a2 2 0 0 0-2 2v3m18 0V5a2 2 0 0 0-2-2h-3m0 18h3a2 2 0 0 0 2-2v-3M3 16v3a2 2 0 0 0 2 2h3"/></svg>
      </button>
      <a href="Jaewoong_Jung_Enterprise_Portfolio_2026.pdf" download="Jaewoong_Jung_Enterprise_Portfolio_2026.pdf" target="_blank" class="btn-print" style="text-decoration: none;" title="대기업 제출용 27페이지 통합 포트폴리오 PDF 다운로드">
        <svg width="16" height="16" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4"/>
        </svg>
        통합 PDF 다운로드 (27p)
      </a>
    </div>
  </aside>

  <nav class="slide-nav-rail" id="nav-rail" aria-label="Slide Jump Dots"></nav>

  <div class="key-hint-pill" id="key-hint">
    <span>방향키 <kbd>←</kbd> <kbd>→</kbd> 슬라이드 이동 · <kbd>W</kbd> 화면 높이 맞춤 · <kbd>F</kbd> 전체화면</span>
  </div>

  <main class="deck-viewport" id="deck-viewport">
{sections_html}
  </main>

  <script>
    (function() {{
      const slides = Array.from(document.querySelectorAll('.behance-slide-container'));
      const totalSlides = slides.length;
      const currNumEl = document.getElementById('curr-num');
      const btnPrev = document.getElementById('btn-prev');
      const btnNext = document.getElementById('btn-next');
      const btnFitscreen = document.getElementById('btn-fitscreen');
      const btnFullscreen = document.getElementById('btn-fullscreen');
      const navRail = document.getElementById('nav-rail');
      const keyHint = document.getElementById('key-hint');
      let currentIndex = 0;

      function toggleFitScreen() {{
        const isFit = document.body.classList.toggle('fit-window');
        if (btnFitscreen) btnFitscreen.classList.toggle('active', isFit);
        setTimeout(() => scrollToSlide(currentIndex), 100);
      }}
      if (btnFitscreen) btnFitscreen.addEventListener('click', toggleFitScreen);

      slides.forEach((slide, idx) => {{
        const dotItem = document.createElement('div');
        dotItem.className = 'rail-item' + (idx === 0 ? ' active' : '');
        dotItem.setAttribute('data-index', idx);
        dotItem.setAttribute('role', 'button');
        dotItem.setAttribute('aria-label', `Slide ${{idx + 1}}`);
        const dot = document.createElement('div');
        dot.className = 'rail-dot';
        const tooltip = document.createElement('div');
        tooltip.className = 'rail-tooltip';
        tooltip.textContent = slide.getAttribute('data-title') || `Slide ${{idx + 1}}`;
        dotItem.appendChild(tooltip);
        dotItem.appendChild(dot);
        dotItem.addEventListener('click', () => scrollToSlide(idx));
        navRail.appendChild(dotItem);
      }});

      const dotItems = Array.from(document.querySelectorAll('.rail-item'));

      function updateUI(index) {{
        if (index < 0 || index >= totalSlides) return;
        currentIndex = index;
        currNumEl.textContent = String(index + 1).padStart(2, '0');
        btnPrev.disabled = (index === 0);
        btnNext.disabled = (index === totalSlides - 1);
        dotItems.forEach((d, i) => d.classList.toggle('active', i === index));
      }}

      function scrollToSlide(index) {{
        if (index < 0) index = 0;
        if (index >= totalSlides) index = totalSlides - 1;
        slides[index].scrollIntoView({{ behavior: 'smooth', block: 'center' }});
        updateUI(index);
      }}

      const observer = new IntersectionObserver((entries) => {{
        entries.forEach(entry => {{
          if (entry.isIntersecting) {{
            const idx = slides.indexOf(entry.target);
            if (idx !== -1) updateUI(idx);
          }}
        }});
      }}, {{ threshold: 0.45 }});

      slides.forEach(s => observer.observe(s));

      btnPrev.addEventListener('click', () => scrollToSlide(currentIndex - 1));
      btnNext.addEventListener('click', () => scrollToSlide(currentIndex + 1));

      btnFullscreen.addEventListener('click', () => {{
        if (!document.fullscreenElement) {{
          document.documentElement.requestFullscreen().catch(() => {{}});
        }} else {{
          document.exitFullscreen();
        }}
      }});

      document.addEventListener('keydown', (e) => {{
        if (e.key === 'ArrowRight' || e.key === 'ArrowDown' || e.key === ' ') {{
          e.preventDefault(); scrollToSlide(currentIndex + 1);
        }} else if (e.key === 'ArrowLeft' || e.key === 'ArrowUp') {{
          e.preventDefault(); scrollToSlide(currentIndex - 1);
        }} else if (e.key === 'f' || e.key === 'F') {{
          btnFullscreen.click();
        }} else if (e.key === 'w' || e.key === 'W') {{
          toggleFitScreen();
        }}
      }});

      setTimeout(() => {{ if (keyHint) keyHint.classList.add('fade-out'); }}, 4500);
      updateUI(0);
    }})();
  </script>
</body>
</html>
'''
    with open(os.path.join(OUT_BASE, "index.html"), "w", encoding="utf-8") as f:
        f.write(html_content)
    print(f"[OK] Generated {os.path.join(OUT_BASE, 'index.html')}")

if __name__ == "__main__":
    build_all()
