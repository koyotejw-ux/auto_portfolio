import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT_DIR = r"d:\097.flutter_project\auto_portfolio"
OUT_BASE = os.path.join(ROOT_DIR, "enterprise_portfolio")
SLIDES_DIR = os.path.join(OUT_BASE, "behance_slides")
os.makedirs(SLIDES_DIR, exist_ok=True)

W, H = 1920, 1080
TOTAL_PAGES = 41

def get_font(size, weight='regular'):
    mapping = {
        'regular': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Regular.otf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'medium': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Medium.otf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'semibold': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-SemiBold.otf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
        'bold': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Bold.otf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
        'black': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-ExtraBold.otf",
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

# Exact 7-project sequence requested by the user
PROJECTS = [
    {
        "num": "01",
        "dir": "zeropass",
        "name": "체크앤페이",
        "en": "ZeroPass",
        "domain": "핀테크 · 수납 자동화",
        "role": "기획 · UX/UI 100%",
        "impact": "1초 원터치 출결 키오스크 및 학원 수납·정산 자동화 모바일 UX 구축",
        "accent": (13, 148, 136),
        "accent_light": (45, 212, 191),
        "pill_bg": (240, 253, 250),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "시장 분석 및 문제 정의"),
            (8, "핵심 기능 · 간편 결제"),
            (10, "모바일 상용 화면"),
            (11, "성과 및 회고"),
        ],
    },
    {
        "num": "02",
        "dir": "ftmt",
        "name": "포춘매치",
        "en": "FortuneMatch",
        "domain": "라이프스타일 · 앱",
        "role": "기획 · UX/UI 100%",
        "impact": "오행 레이더 차트 및 92% 정밀 궁합 매칭 인터랙션 설계",
        "accent": (124, 58, 237),
        "accent_light": (250, 204, 21),
        "pill_bg": (245, 243, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "시장 분석 및 문제 정의"),
            (8, "핵심 기능 · 오행 레이더"),
            (10, "모바일 상용 화면"),
            (11, "성과 및 회고"),
        ],
    },
    {
        "num": "03",
        "dir": "smart_dca",
        "name": "스마트 물타기 계산기",
        "en": "Smart DCA",
        "domain": "금융 · 퀀트 앱",
        "role": "기획 · UX/UI 100%",
        "impact": "0.2초 AI 음성 입력 및 폐쇄형 목표 평단가 역산 엔진 상용 출시",
        "accent": (0, 102, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "사용자 리서치"),
            (9, "핵심 기능 · 목표가 역산"),
            (10, "모바일 상용 화면"),
            (11, "성과 및 회고"),
        ],
    },
    {
        "num": "04",
        "dir": "mes_solution",
        "name": "코드브릿지엑스 MES",
        "en": "CodeBridgeX MES",
        "domain": "B2B · 스마트 팩토리",
        "role": "기획 · UX/UI 100%",
        "impact": "RBAC 역할별 맞춤 관제 및 PC·태블릿·모바일 통합 생산관리 SaaS",
        "accent": (0, 85, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "사용자 리서치"),
            (7, "디자인 시스템"),
            (10, "멀티 디바이스 상용 화면"),
            (11, "성과 및 회고"),
        ],
    },
    {
        "num": "05",
        "dir": "aia_phase2",
        "name": "AIA+ 페이즈 2",
        "en": "AIA+ Senior Mode",
        "domain": "금융 · 보험 규제 UX",
        "role": "기획 · 화면설계 총괄",
        "impact": "금융위 고령자 가이드라인 100% 준수 · 1-Tap 시니어 모드 고도화",
        "accent": (211, 17, 69),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "문제 정의 및 리서치"),
            (8, "핵심 화면 비교 · 메인"),
            (9, "핵심 화면 비교 · 금융"),
            (10, "4대 핵심 업무 화면"),
            (11, "성과 및 회고"),
        ],
    },
    {
        "num": "06",
        "dir": "land_platform",
        "name": "토지개발 분석 플랫폼",
        "en": "FarmingSys PropTech",
        "domain": "B2B · 프롭테크",
        "role": "기획 · UX/UI 100%",
        "impact": "GIS 토지 분석부터 CAPEX·수익성 시뮬레이션까지 원스톱 플랫폼 설계",
        "accent": (5, 150, 105),
        "accent_light": (52, 211, 153),
        "pill_bg": (236, 253, 245),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "문제 정의 및 리서치"),
            (8, "핵심 기능 · 토지 분석"),
            (11, "모바일 6대 핵심 화면"),
            (12, "성과 및 회고"),
        ],
    },
    {
        "num": "07",
        "dir": "ht_wallpad",
        "name": "현대HT 안드로이드 월패드",
        "en": "HT Custom OS",
        "domain": "임베디드 OS · IoT",
        "role": "PL · UX/UI 100%",
        "impact": "1군 건설사 차세대 스마트홈 커스텀 OS · 연동 모바일 앱 2종 상용 출시",
        "accent": (244, 0, 68),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "경쟁사 분석"),
            (7, "디자인 시스템"),
            (10, "핵심 상용 UI · 소통/제어"),
            (11, "핵심 상용 UI · 냉난방/정보"),
            (12, "모바일 앱 연동"),
            (14, "성과 및 회고"),
        ],
    },
]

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
# PAGE 01: MASTER EXECUTIVE COVER
# =============================================================
def make_page_01_cover():
    base = Image.new("RGBA", (W, H), (11, 17, 32, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([960, -80, 1980, 820], fill=(37, 99, 235, 38))
    gd.ellipse([820, 320, 1720, 1120], fill=(244, 0, 68, 28))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    # Unified Top Header
    draw.line([(100, 48), (1820, 48)], fill=(40, 50, 68), width=1)
    draw_pill(draw, 100, 78, "01  통합 포트폴리오", get_font(10.5, 'bold'), (30, 41, 59), (96, 165, 250), (96, 165, 250))
    draw.text((1820, 78), "정재웅 · 프로덕트 기획 & UX/UI 디자인", font=get_font(10.5, 'semibold'), fill=(148, 163, 184), anchor='rm')

    # Left Hero Editorial Copy
    draw.text((100, 166), "PRODUCT PLANNER & UX/UI DESIGNER", font=get_font(12, 'bold'), fill=(96, 165, 250))
    draw.text((100, 206), "비즈니스의 복잡한 문제를", font=get_font(40, 'bold'), fill=(248, 250, 252))
    draw.text((100, 270), "직관적인 경험으로 완성하다.", font=get_font(40, 'black'), fill=(255, 255, 255))

    draw.text((100, 362), "핀테크·금융 규제 UX부터 B2B 엔터프라이즈 SaaS, 1군 건설사 임베디드 OS까지", font=get_font(15, 'regular'), fill=(148, 163, 184))
    draw.text((100, 392), "기획·리서치·디자인 시스템·상용 출시를 100% 완수한 7대 핵심 프로젝트 모음집", font=get_font(15, 'semibold'), fill=(226, 232, 240))

    # Designer Identity Card
    draw.rounded_rectangle([100, 456, 860, 566], radius=16, fill=(22, 30, 48), outline=(51, 65, 85), width=1)
    f_nm = get_font(24, 'black')
    draw.text((132, 484), "정재웅", font=f_nm, fill=(255, 255, 255))
    wnm = int(draw.textlength("정재웅", font=f_nm))
    draw.text((132 + wnm + 16, 495), "Jaewoong Jung  ·  Senior Product Designer & Planner", font=get_font(12.5, 'medium'), fill=(148, 163, 184))
    draw.text((132, 528), "이메일  coyotejw@naver.com     |     웹 포트폴리오  koyotejw-ux.github.io/auto_portfolio", font=get_font(11.5, 'medium'), fill=(203, 213, 225))

    # 4 Executive Highlights (2x2 clean dark tiles)
    metrics = [
        ("7 CORE PROJECTS", "B2C · B2B · 금융 · OS", "핀테크·보험·제조·프롭테크·스마트홈"),
        ("END-TO-END 100%", "기획 · UX · UI · 출시", "요구사항 정의부터 디자인 시스템·상용화"),
        ("TIER-1 CLIENTS", "대형 엔터프라이즈 검증", "AIA생명 · 현대건설 · 대우건설 · 넥슨 등"),
        ("DESIGN SYSTEMS", "W3C · 시맨틱 토큰", "멀티 디바이스·다크/고대비 확장 설계"),
    ]
    mw, mh = 370, 124
    for i, (k, v, d) in enumerate(metrics):
        r, c = i // 2, i % 2
        mx = 100 + c * (mw + 20)
        my = 594 + r * (mh + 18)
        draw.rounded_rectangle([mx, my, mx + mw, my + mh], radius=14, fill=(18, 25, 42), outline=(40, 52, 74), width=1)
        draw.text((mx + 22, my + 20), k, font=get_font(9.5, 'bold'), fill=(96, 165, 250))
        draw.text((mx + 22, my + 44), v, font=get_font(17, 'bold'), fill=(255, 255, 255))
        draw.text((mx + 22, my + 82), d, font=get_font(10.5, 'regular'), fill=(148, 163, 184))

    # Right Side: 2x2 Flagship Visual Mosaic (4 iconic hub thumbnails)
    thumbs = [
        ("assets/zeropass_clean_devices.png", "01 체크앤페이"),
        ("assets/smart_dca_clean_devices.png", "03 스마트 물타기 계산기"),
        ("assets/aia_plus_clean_devices.png", "05 AIA+ 페이즈 2"),
        ("assets/ht_wallpad_clean_devices.png", "07 현대HT 월패드"),
    ]
    tw, th = 424, 240
    tgap = 20
    tx0, ty0 = 952, 186
    for i, (rel_p, cap) in enumerate(thumbs):
        r, c = i // 2, i % 2
        tx = tx0 + c * (tw + tgap)
        ty = ty0 + r * (th + tgap + 44)
        fp = os.path.join(ROOT_DIR, rel_p)
        if os.path.exists(fp):
            tim = Image.open(fp).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
            mask = Image.new("L", (tw, th), 0)
            ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw - 1, th - 1], radius=16, fill=255)
            # Soft shadow
            sh = Image.new("RGBA", (tw + 32, th + 32), (0, 0, 0, 0))
            ImageDraw.Draw(sh).rounded_rectangle([16, 18, tw + 16, th + 18], radius=16, fill=(0, 0, 0, 120))
            sh = sh.filter(ImageFilter.GaussianBlur(12))
            base.paste(sh, (tx - 16, ty - 14), sh)
            base.paste(tim, (tx, ty), mask)
            draw = ImageDraw.Draw(base)
            draw.rounded_rectangle([tx, ty, tx + tw, ty + th], radius=16, outline=(51, 65, 85), width=1)
            draw.text((tx + 6, ty + th + 12), cap, font=get_font(11.5, 'semibold'), fill=(203, 213, 225))

    # Bottom 7-Project Sequence Strip on Right
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([952, 766, 1820, 860], radius=14, fill=(18, 25, 42), outline=(40, 52, 74), width=1)
    draw.text((978, 788), "수록 프로젝트 (7대 핵심 포트폴리오 · 총 41페이지)", font=get_font(10.5, 'bold'), fill=(96, 165, 250))
    draw.text((978, 818), "01 체크앤페이  →  02 포춘매치  →  03 물타기 계산기  →  04 MES  →  05 AIA+  →  06 토지개발  →  07 월패드", font=get_font(11.5, 'semibold'), fill=(241, 245, 249))

    draw_master_footer(draw, 1, "정재웅 통합 포트폴리오", "대기업 제출용 7대 핵심 프로젝트 엄선본 (41페이지)", (96, 165, 250), dark_mode=True)
    out_p = os.path.join(SLIDES_DIR, "slide_01.png")
    base.convert("RGB").save(out_p, quality=95)
    return base.convert("RGB")

# =============================================================
# PAGE 02: EXECUTIVE INDEX & CORE COMPETENCIES
# =============================================================
def make_page_02_index():
    im = Image.new("RGB", (W, H), (255, 255, 255))
    draw = ImageDraw.Draw(im)

    # Unified Top Header
    draw.line([(100, 48), (1820, 48)], fill=(226, 232, 240), width=1)
    draw_pill(draw, 100, 78, "02  목차 및 핵심 역량", get_font(10.5, 'bold'), (239, 246, 255), (0, 85, 255), (0, 85, 255))
    draw.text((1820, 78), "정재웅 통합 포트폴리오", font=get_font(10.5, 'semibold'), fill=(148, 163, 184), anchor='rm')

    draw.text((100, 114), "핵심 역량 & ", font=get_font(30, 'bold'), fill=(15, 23, 42))
    w0 = draw.textlength("핵심 역량 & ", font=get_font(30, 'bold'))
    draw.text((100 + w0, 114), "7대 프로젝트 구성 안내", font=get_font(30, 'bold'), fill=(0, 85, 255))
    draw.text((100, 162), "B2C 금융·라이프스타일 앱부터 B2B 엔터프라이즈 SaaS, 금융 규제 UX, 1군 건설사 스마트홈 커스텀 OS까지 핵심 성과만 엄선했습니다.", font=get_font(13.5, 'regular'), fill=(100, 116, 139))

    # Top 4 Competency Cards (y=204..322, h=118)
    comps = [
        ("01 · END-TO-END 기획", "문제 정의부터 상용 출시까지", "비즈니스 요구사항·리서치·IA·UI·출시 전 과정 100% 수행", (0, 85, 255)),
        ("02 · 디자인 시스템", "시맨틱 토큰 & 멀티 테마", "W3C·Figma Variables 기반 라이트/다크/고대비 확장 규격", (13, 148, 136)),
        ("03 · 금융 · 규제 UX", "복잡한 도메인의 직관화", "금융위 고령자 지침 100% 준수 · 퀀트/정산/사업성 시각화", (211, 17, 69)),
        ("04 · 멀티 디바이스 OS", "웹 · 모바일 · 임베디드 OS", "PC·태블릿·모바일·월패드 크로스 디바이스 생태계 일관 설계", (244, 0, 68)),
    ]
    cw = (1720 - 60) // 4
    for i, (k, t, d, col) in enumerate(comps):
        cx = 100 + i * (cw + 20)
        draw.rounded_rectangle([cx, 204, cx + cw, 322], radius=14, fill=(248, 250, 252), outline=(226, 232, 240), width=1)
        draw.text((cx + 22, 224), k, font=get_font(10, 'bold'), fill=col)
        draw.text((cx + 22, 250), t, font=get_font(15, 'bold'), fill=(15, 23, 42))
        draw.text((cx + 22, 284), d, font=get_font(10.5, 'regular'), fill=(100, 116, 139))

    # 7-Project Executive Table of Contents (y=346..966)
    ty = 346
    draw.rounded_rectangle([100, ty, 1820, 966], radius=16, fill=(255, 255, 255), outline=(226, 232, 240), width=1)
    # Table Header
    draw.rectangle([101, ty + 1, 1819, ty + 46], fill=(248, 250, 252))
    draw.line([(100, ty + 46), (1820, ty + 46)], fill=(226, 232, 240), width=1)
    headers = [(146, "순서"), (236, "프로젝트명"), (580, "도메인"), (810, "담당 역할"), (1040, "핵심 성과 및 설계 포인트"), (1735, "수록 페이지")]
    for hx, ht in headers:
        draw.text((hx, ty + 23), ht, font=get_font(10.5, 'bold'), fill=(100, 116, 139), anchor='lm' if hx < 1700 else 'mm')

    cur_p = 3
    row_h = 81
    for idx, proj in enumerate(PROJECTS):
        ry = ty + 46 + idx * row_h
        cy_r = ry + row_h // 2
        end_p = cur_p + len(proj["slides"]) - 1
        if idx > 0:
            draw.line([(124, ry), (1796, ry)], fill=(241, 245, 249), width=1)

        # Number badge
        draw.rounded_rectangle([132, cy_r - 16, 178, cy_r + 16], radius=8, fill=proj["pill_bg"], outline=proj["accent"], width=1)
        draw.text((155, cy_r), proj["num"], font=get_font(12, 'bold'), fill=proj["accent"], anchor='mm')

        # Project Name + EN
        draw.text((236, cy_r - 11), proj["name"], font=get_font(15, 'bold'), fill=(15, 23, 42), anchor='lm')
        draw.text((236, cy_r + 13), proj["en"], font=get_font(10.5, 'medium'), fill=(148, 163, 184), anchor='lm')

        # Domain pill
        draw_pill(draw, 580, cy_r, proj["domain"], get_font(10, 'bold'), proj["pill_bg"], proj["accent"], proj["accent"], pad_x=12, height=26)

        # Role
        draw.text((810, cy_r), proj["role"], font=get_font(12, 'semibold'), fill=(51, 65, 85), anchor='lm')

        # Impact
        draw.text((1040, cy_r), proj["impact"], font=get_font(12.5, 'medium'), fill=(15, 23, 42), anchor='lm')

        # Page range pill
        p_txt = f"P.{cur_p:02d} – {end_p:02d} ({len(proj['slides'])}p)"
        draw.text((1735, cy_r), p_txt, font=get_font(11.5, 'bold'), fill=proj["accent"], anchor='mm')
        cur_p = end_p + 1

    draw_master_footer(draw, 2, "정재웅 통합 포트폴리오", "대기업 제출용 7대 핵심 프로젝트 엄선본 (41페이지)", (0, 85, 255), dark_mode=False)
    out_p = os.path.join(SLIDES_DIR, "slide_02.png")
    im.save(out_p, quality=95)
    return im

# =============================================================
# PAGE 41: CLOSING & INTERACTIVE WEB HUB
# =============================================================
def make_page_41_closing():
    base = Image.new("RGBA", (W, H), (11, 17, 32, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([460, 120, 1460, 960], fill=(37, 99, 235, 32))
    glow = glow.filter(ImageFilter.GaussianBlur(130))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    draw.line([(100, 48), (1820, 48)], fill=(40, 50, 68), width=1)
    draw_pill(draw, 100, 78, "41  맺음말 및 연락처", get_font(10.5, 'bold'), (30, 41, 59), (96, 165, 250), (96, 165, 250))
    draw.text((1820, 78), "정재웅 통합 포트폴리오", font=get_font(10.5, 'semibold'), fill=(148, 163, 184), anchor='rm')

    draw.text((W // 2, 290), "THANK YOU FOR REVIEWING", font=get_font(13, 'bold'), fill=(96, 165, 250), anchor='mm')
    draw.text((W // 2, 360), "끝까지 검토해 주셔서 감사합니다.", font=get_font(44, 'black'), fill=(255, 255, 255), anchor='mm')
    draw.text((W // 2, 434), "각 프로젝트의 전체 풀버전 슬라이드와 실제 동작하는 인터랙티브 프로토타입은", font=get_font(16, 'regular'), fill=(148, 163, 184), anchor='mm')
    draw.text((W // 2, 466), "아래 온라인 포트폴리오 허브에서 바로 체험해 보실 수 있습니다.", font=get_font(16, 'semibold'), fill=(226, 232, 240), anchor='mm')

    # 3 Clean Contact & Link Cards
    cards = [
        ("DESIGNER", "정재웅 (Jaewoong Jung)", "프로덕트 기획 · UX/UI 디자인 총괄"),
        ("EMAIL CONTACT", "coyotejw@naver.com", "면접 및 상세 포트폴리오 문의"),
        ("LIVE INTERACTIVE HUB", "koyotejw-ux.github.io/auto_portfolio", "7대 프로젝트 전체 슬라이드 · 라이브 프로토타입"),
    ]
    cw = 480
    gap = 28
    sx = (W - (cw * 3 + gap * 2)) // 2
    cy_c = 566
    for i, (k, v, d) in enumerate(cards):
        cx = sx + i * (cw + gap)
        draw.rounded_rectangle([cx, cy_c, cx + cw, cy_c + 168], radius=16, fill=(22, 30, 48), outline=(51, 65, 85), width=1)
        draw.text((cx + 30, cy_c + 34), k, font=get_font(10, 'bold'), fill=(96, 165, 250))
        draw.text((cx + 30, cy_c + 72), v, font=get_font(17.5, 'bold'), fill=(255, 255, 255))
        draw.text((cx + 30, cy_c + 118), d, font=get_font(11.5, 'regular'), fill=(148, 163, 184))

    draw_master_footer(draw, TOTAL_PAGES, "정재웅 통합 포트폴리오", "대기업 제출용 7대 핵심 프로젝트 엄선본 (41페이지)", (96, 165, 250), dark_mode=True)
    out_p = os.path.join(SLIDES_DIR, f"slide_{TOTAL_PAGES:02d}.png")
    base.convert("RGB").save(out_p, quality=95)
    return base.convert("RGB")

def build_all():
    pages = []
    pages.append(make_page_01_cover())
    pages.append(make_page_02_index())

    page_num = 3
    slide_meta = [
        (1, "01. 통합 포트폴리오 표지"),
        (2, "02. 목차 및 핵심 역량"),
    ]

    for proj in PROJECTS:
        src_dir = os.path.join(ROOT_DIR, proj["dir"], "behance_slides")
        for s_idx, sec_label in proj["slides"]:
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
            pill_txt = f"프로젝트 {proj['num']}  ·  {sec_label}"
            draw_pill(draw, 100, 78, pill_txt, get_font(10.5, 'bold'), pbg_top, ac_top, ac_top, pad_x=13, height=26)
            draw.text((1820, 78), f"{proj['name']} ({proj['domain']})", font=get_font(10.5, 'semibold'), fill=(148, 163, 184), anchor='rm')

            # 2) Unified Master Footer Strip (y=990..1080) with Master Page Number XX / 41
            bot_bg = im.getpixel((40, 1045))
            dark_bot = is_dark(bot_bg)
            draw.rectangle([0, 990, 1920, 1080], fill=bot_bg)
            ac_bot = proj["accent_light"] if dark_bot else proj["accent"]
            draw_master_footer(draw, page_num, f"{proj['num']}. {proj['name']}", proj["impact"], ac_bot, dark_mode=dark_bot)

            out_p = os.path.join(SLIDES_DIR, f"slide_{page_num:02d}.png")
            im.save(out_p, quality=95)
            pages.append(im)
            slide_meta.append((page_num, f"{page_num:02d}. [{proj['name']}] {sec_label}"))
            page_num += 1

    pages.append(make_page_41_closing())
    slide_meta.append((TOTAL_PAGES, f"{TOTAL_PAGES:02d}. 맺음말 및 연락처"))

    assert len(pages) == TOTAL_PAGES, f"Expected {TOTAL_PAGES}, got {len(pages)}"

    # Compile Executive Submission PDF (crisp JPEG-compressed PDF under ~15MB for instant email/ATS upload!)
    pdf_path = os.path.join(OUT_BASE, "Jaewoong_Jung_Enterprise_Portfolio_2026.pdf")
    pages[0].save(pdf_path, "PDF", save_all=True, append_images=pages[1:], resolution=100.0, quality=88)
    pdf_mb = os.path.getsize(pdf_path) / (1024 * 1024)
    print(f"[OK] Built {len(pages)} slides -> {pdf_path} ({pdf_mb:.1f} MB)")

    # Write clean dedicated web viewer index.html inside enterprise_portfolio/
    sections_html = "\n".join([
        f'    <section class="behance-slide-container" id="slide-{num}" data-title="{title}">\n'
        f'      <img class="behance-slide-img" src="behance_slides/slide_{num:02d}.png?v=20261201_v1" alt="{title}" loading="{"eager" if num <= 2 else "lazy"}">\n'
        f'    </section>'
        for num, title in slide_meta
    ])

    html_content = f'''<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>정재웅 통합 포트폴리오 | 대기업 제출용 7대 핵심 프로젝트 (41p)</title>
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
      <a href="Jaewoong_Jung_Enterprise_Portfolio_2026.pdf" download="Jaewoong_Jung_Enterprise_Portfolio_2026.pdf" target="_blank" class="btn-print" style="text-decoration: none;" title="대기업 제출용 41페이지 통합 포트폴리오 PDF 다운로드">
        <svg width="16" height="16" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4"/>
        </svg>
        통합 PDF 다운로드 (41p)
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
