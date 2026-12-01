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
TOTAL_PAGES = 27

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

# Compact 27-page Executive Curation (7 Projects in exact user order)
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
            (8, "핵심 기능 · 출결/수납"),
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
            (8, "핵심 기능 · 오행 레이더"),
            (10, "모바일 상용 화면"),
        ],
    },
    {
        "num": "03",
        "dir": "smart_dca",
        "name": "스마트 물타기 계산기",
        "domain": "금융 · 퀀트 앱",
        "role": "기획 · UX/UI 100%",
        "impact": "0.2초 AI 음성 입력 및 목표 평단가 역산 엔진 상용 출시",
        "accent": (0, 102, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (9, "핵심 기능 · 목표가 역산"),
            (10, "모바일 상용 화면"),
        ],
    },
    {
        "num": "04",
        "dir": "mes_solution",
        "name": "코드브릿지엑스 MES",
        "domain": "B2B · 스마트 팩토리",
        "role": "기획 · UX/UI 100%",
        "impact": "역할별 맞춤 관제 및 PC·태블릿·모바일 통합 생산관리 SaaS",
        "accent": (0, 85, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (7, "디자인 시스템"),
            (10, "멀티 디바이스 상용 화면"),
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
            (8, "메인화면 일반 vs 고령자 비교"),
            (10, "4대 핵심 업무 화면"),
            (11, "성과 및 회고"),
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
            (8, "핵심 기능 · 토지 분석"),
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
            (7, "디자인 시스템"),
            (10, "핵심 상용 UI · 소통/제어"),
            (11, "핵심 상용 UI · 냉난방/정보"),
            (12, "모바일 앱 연동"),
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
# PAGE 02: ULTRA-MINIMAL CJW INDEX (PRETENDARD + POINT ACCENTS)
# =============================================================
def make_page_02_index():
    im = make_cjw_dark_backdrop(mesh_intensity=0.22, right_shift=60)
    draw = ImageDraw.Draw(im)

    # Minimal Top Bar
    draw.line([(110, 56), (1810, 56)], fill=LINE_DARK, width=1)
    paste_cjw_logo(im, 110, 74, target_h=22)
    draw.text((1810, 85), "2026  ·  정재웅 (JAEWOONG JUNG)", font=get_font(10.5, 'regular'), fill=TXT_MUT, anchor='rm')

    # Left Minimal Anchor (generous negative space)
    draw.ellipse([110, 214, 117, 221], fill=LIME_DOT)
    draw.text((128, 217), "CONTENTS", font=get_font(11, 'semibold'), fill=CYAN_BRT, anchor='lm')

    draw.text((110, 250), "Selected", font=get_font(46, 'bold'), fill=TXT_WHT)
    f_w = get_font(46, 'bold')
    draw.text((110, 318), "Works", font=f_w, fill=TXT_WHT)
    ww = draw.textlength("Works", font=f_w)
    draw.text((110 + ww + 2, 318), ".", font=f_w, fill=LIME_DOT)

    # Crisp 2-tone CJW point bar
    draw.rectangle([110, 412, 164, 416], fill=CYAN_PRI)
    draw.rectangle([164, 412, 180, 416], fill=LIME_DOT)

    draw.text((110, 444), "핵심 7대 프로젝트 엄선", font=get_font(14, 'medium'), fill=TXT_SLV)
    draw.text((110, 474), "Product Planner & UX/UI Designer", font=get_font(11.5, 'light'), fill=TXT_MUT)

    # Right Ultra-Clean Single-Line 7-Project List (no boxes, no visual noise)
    rx = 600
    short_tags = [
        "출결 키오스크 · 수납 자동화 앱",
        "오행 레이더 · 정밀 궁합 앱",
        "AI 음성 입력 · 목표 평단가 역산 앱",
        "스마트 팩토리 통합 생산관리 SaaS",
        "금융위 고령자 가이드라인 · 보험 UX",
        "GIS 토지 분석 · 수익성 시뮬레이션",
        "1군 건설사 스마트홈 커스텀 OS · IoT",
    ]
    cur_p = 3
    row_h = 98
    start_y = 200
    for idx, proj in enumerate(PROJECTS):
        ry = start_y + idx * row_h
        cy_r = ry + row_h // 2
        end_p = cur_p + len(proj["slides"]) - 1

        if idx == 0:
            draw.line([(rx, ry), (rx + 96, ry)], fill=CYAN_PRI, width=2)
            draw.line([(rx + 96, ry), (1810, ry)], fill=LINE_DARK, width=1)
        else:
            draw.line([(rx, ry), (1810, ry)], fill=LINE_DARK, width=1)

        # Number (CJW cyan point)
        draw.text((rx, cy_r), proj["num"], font=get_font(14, 'bold'), fill=CYAN_BRT, anchor='lm')

        # Project Name (crisp Pretendard SemiBold white)
        draw.text((rx + 66, cy_r), proj["name"], font=get_font(19.5, 'semibold'), fill=TXT_WHT, anchor='lm')

        # Concise 1-phrase tag
        draw.text((1160, cy_r), short_tags[idx], font=get_font(13, 'light'), fill=TXT_SLV, anchor='lm')

        # Clean Page Range
        draw.text((1810, cy_r), f"{cur_p:02d} — {end_p:02d}", font=get_font(13.5, 'medium'), fill=TXT_MUT, anchor='rm')
        cur_p = end_p + 1

    # Bottom closing hairline under last row
    draw.line([(rx, start_y + len(PROJECTS) * row_h), (1810, start_y + len(PROJECTS) * row_h)], fill=LINE_DARK, width=1)

    draw_master_footer(draw, 2, "정재웅 포트폴리오", "7대 핵심 프로젝트 엄선본 (27페이지)", CYAN_BRT, dark_mode=True)
    out_p = os.path.join(SLIDES_DIR, "slide_02.png")
    im.save(out_p, quality=95)
    return im


# =============================================================
# PAGE 27: ULTRA-MINIMAL CJW CLOSING (PRETENDARD + POINT ACCENTS)
# =============================================================
def make_page_27_closing():
    im = make_cjw_dark_backdrop(mesh_intensity=0.68, right_shift=20)
    draw = ImageDraw.Draw(im)

    # Minimal Top Hairline
    draw.line([(110, 56), (1810, 56)], fill=LINE_DARK, width=1)
    draw.text((1810, 85), "2026  ·  정재웅 (JAEWOONG JUNG)", font=get_font(10.5, 'regular'), fill=TXT_MUT, anchor='rm')

    # Clean CJW Emblem
    paste_cjw_logo(im, 110, 290, target_h=52)

    # Ultra-Simple Closing Headline (Pretendard Bold + Lime Point Dot)
    f_ty = get_font(52, 'bold')
    draw.text((110, 382), "Thank You", font=f_ty, fill=TXT_WHT)
    tw = draw.textlength("Thank You", font=f_ty)
    draw.text((110 + tw + 4, 382), ".", font=f_ty, fill=LIME_DOT)

    # Single calm Korean line
    draw.text((110, 476), "끝까지 봐주셔서 감사합니다.", font=get_font(16, 'light'), fill=TXT_SLV)

    # Crisp 2-tone CJW point bar
    draw.rectangle([110, 534, 166, 538], fill=CYAN_PRI)
    draw.rectangle([166, 534, 182, 538], fill=LIME_DOT)

    # Borderless, understated contact strip (mirrors Cover Slide 01's exact minimal vibe)
    draw.text((110, 772), "coyotejw@naver.com", font=get_font(14.5, 'medium'), fill=TXT_WHT, anchor='lm')
    draw.line([(110, 790), (308, 790)], fill=GLASS_BORDER, width=1)
    draw.text((380, 772), "+82 10 4375 3599", font=get_font(14.5, 'regular'), fill=TXT_SLV, anchor='lm')
    draw.text((110, 822), "koyotejw-ux.github.io/auto_portfolio", font=get_font(13.5, 'regular'), fill=CYAN_BRT, anchor='lm')

    draw_master_footer(draw, TOTAL_PAGES, "정재웅 포트폴리오", "7대 핵심 프로젝트 엄선본 (27페이지)", CYAN_BRT, dark_mode=True)
    out_p = os.path.join(SLIDES_DIR, f"slide_{TOTAL_PAGES:02d}.png")
    im.save(out_p, quality=95)
    return im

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

            # 2) Unified Master Footer Strip (y=990..1080) with Master Page Number XX / 27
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

    pages.append(make_page_27_closing())
    slide_meta.append((TOTAL_PAGES, f"{TOTAL_PAGES:02d}. 맺음말 및 연락처"))

    assert len(pages) == TOTAL_PAGES, f"Expected {TOTAL_PAGES}, got {len(pages)}"

    pdf_path = os.path.join(OUT_BASE, "Jaewoong_Jung_Enterprise_Portfolio_2026.pdf")
    pages[0].save(pdf_path, "PDF", save_all=True, append_images=pages[1:], resolution=100.0, quality=88)
    pdf_mb = os.path.getsize(pdf_path) / (1024 * 1024)
    print(f"[OK] Built {len(pages)} slides -> {pdf_path} ({pdf_mb:.1f} MB)")

    sections_html = "\n".join([
        f'    <section class="behance-slide-container" id="slide-{num}" data-title="{title}">\n'
        f'      <img class="behance-slide-img" src="behance_slides/slide_{num:02d}.png?v=20261201_v4" alt="{title}" loading="{"eager" if num <= 2 else "lazy"}">\n'
        f'    </section>'
        for num, title in slide_meta
    ])

    html_content = f'''<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>정재웅 통합 포트폴리오 | 대기업 제출용 7대 핵심 프로젝트 (27p)</title>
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
