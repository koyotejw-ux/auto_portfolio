import os
import math
import qrcode
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\mes_solution"
ASSETS_DIR = os.path.join(BASE_DIR, "assets")
MOCKUPS_DIR = os.path.join(BASE_DIR, "mockups")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# SAM MES & ERP Brand Palette (Wallpad-Grade Editorial Light + Cobalt Industrial Identity)
SAM_BLUE = (0, 81, 255)         # #0051FF Signature Cobalt Blue
SAM_INDIGO = (37, 99, 235)      # #2563EB Deep Cobalt
SAM_CYAN = (2, 132, 199)        # #0284C7 Telemetry Cyan
SAM_SKY = (56, 189, 248)        # #38BDF8 Dark-Mode Accent Sky
SAM_TEAL = (13, 148, 136)       # #0D9488 Quality / Success Teal
SAM_GREEN = (16, 185, 129)      # #10B981 Active Green
SAM_AMBER = (217, 119, 6)       # #D97706 Warning Amber
SAM_RED = (225, 29, 72)         # #E11D48 Alert Crimson
SAM_PURPLE = (124, 58, 237)     # #7C3AED Executive Purple

BG_LIGHT = (248, 250, 252)      # #F8FAFC Wallpad-grade soft slate canvas
BG_HERO = (250, 252, 255)
CARD_LIGHT = (255, 255, 255)
SUB_CARD = (248, 250, 252)
BORDER_LIGHT = (226, 232, 240)
BORDER_SOFT = (241, 245, 249)
TEXT_MAIN = (15, 23, 42)        # #0F172A
TEXT_BODY = (51, 65, 85)        # #334155
TEXT_SUB = (71, 85, 105)        # #475569
TEXT_MUTE = (148, 163, 184)     # #94A3B8

DARK_BG = (11, 17, 32)          # #0B1120 Obsidian Dark
DARK_CARD = (15, 23, 42)        # #0F172A
DARK_PANEL = (22, 32, 54)       # #162036
DARK_BORDER = (51, 65, 85)      # #334155

TOTAL_SLIDES = 15

_FONT_CACHE = {}

def get_font(size, weight='bold'):
    key = (round(size, 2), weight)
    if key in _FONT_CACHE:
        return _FONT_CACHE[key]
    candidates = {
        'black': ["Pretendard-Black.ttf", "Pretendard-ExtraBold.ttf", "Pretendard-Black.otf", "malgunbd.ttf"],
        'bold': ["Pretendard-Bold.ttf", "Pretendard-Bold.otf", "malgunbd.ttf"],
        'semibold': ["Pretendard-SemiBold.ttf", "Pretendard-Bold.ttf", "malgunbd.ttf"],
        'medium': ["Pretendard-Medium.ttf", "Pretendard-Medium.otf", "malgun.ttf"],
        'regular': ["Pretendard-Regular.ttf", "Pretendard-Regular.otf", "malgun.ttf"],
    }
    font_paths = [
        r"C:\Windows\Fonts",
        r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts",
        os.path.join(r"d:\097.flutter_project\auto_portfolio", "assets", "fonts"),
    ]
    px = max(8, int(round(size * 1.33)))
    for fn in candidates.get(weight, candidates['regular']):
        for d in font_paths:
            fp = os.path.join(d, fn)
            if os.path.exists(fp):
                try:
                    f = ImageFont.truetype(fp, px)
                    _FONT_CACHE[key] = f
                    return f
                except Exception:
                    pass
    f = ImageFont.load_default()
    _FONT_CACHE[key] = f
    return f

def get_exact_font(px_size, weight='bold'):
    return get_font(px_size / 1.33, weight=weight)

def wrap_text(text, font, max_width, draw):
    lines = []
    for para in text.split('\n'):
        if not para.strip():
            lines.append("")
            continue
        words = para.split(' ')
        cur = ""
        for w in words:
            test = f"{cur} {w}".strip()
            if draw.textlength(test, font=font) <= max_width:
                cur = test
            else:
                if cur:
                    lines.append(cur)
                cur = w
        if cur:
            lines.append(cur)
    return lines

def draw_multiline(draw, x, y, text, font, fill, max_w, line_gap=6):
    lines = wrap_text(text, font, max_w, draw)
    cur_y = y
    bbox = font.getbbox("가Ag")
    lh = (bbox[3] - bbox[1]) + line_gap
    for ln in lines:
        draw.text((x, cur_y), ln, font=font, fill=fill)
        cur_y += lh
    return cur_y

def draw_pill(draw, cx=None, cy=0, text="", font=None, theme='blue', pad_x=13, height=26, left_x=None, solid=False):
    themes = {
        'blue':   {'bg': SAM_BLUE if solid else (239, 246, 255), 'border': SAM_BLUE, 'text': (255, 255, 255) if solid else SAM_BLUE},
        'cyan':   {'bg': SAM_CYAN if solid else (240, 249, 255), 'border': SAM_CYAN, 'text': (255, 255, 255) if solid else SAM_CYAN},
        'teal':   {'bg': SAM_TEAL if solid else (240, 253, 250), 'border': SAM_TEAL, 'text': (255, 255, 255) if solid else SAM_TEAL},
        'green':  {'bg': SAM_GREEN if solid else (236, 253, 245), 'border': SAM_GREEN, 'text': (255, 255, 255) if solid else (5, 150, 105)},
        'amber':  {'bg': SAM_AMBER if solid else (255, 251, 235), 'border': SAM_AMBER, 'text': (255, 255, 255) if solid else SAM_AMBER},
        'red':    {'bg': SAM_RED if solid else (255, 241, 242), 'border': SAM_RED, 'text': (255, 255, 255) if solid else SAM_RED},
        'purple': {'bg': SAM_PURPLE if solid else (245, 243, 255), 'border': SAM_PURPLE, 'text': (255, 255, 255) if solid else SAM_PURPLE},
        'dark':   {'bg': TEXT_MAIN if solid else (241, 245, 249), 'border': TEXT_MAIN if solid else (203, 213, 225), 'text': (255, 255, 255) if solid else TEXT_MAIN},
        'gray':   {'bg': (241, 245, 249), 'border': (203, 213, 225), 'text': (71, 85, 105)},
        'sky_dark': {'bg': (14, 165, 233) if solid else (15, 36, 68), 'border': (56, 189, 248), 'text': (255, 255, 255) if solid else (125, 211, 252)},
    }
    th = themes.get(theme, themes['blue'])
    tw = draw.textlength(text, font=font)
    bw = tw + pad_x * 2
    if left_x is not None:
        x1, x2 = left_x, left_x + bw
    else:
        x1, x2 = cx - bw / 2, cx + bw / 2
    y1, y2 = cy - height / 2, cy + height / 2
    draw.rounded_rectangle([x1, y1, x2, y2], radius=height / 2, fill=th['bg'], outline=th['border'], width=1)
    draw.text(((x1 + x2) / 2, cy), text, font=font, fill=th['text'], anchor='mm')
    return bw

def draw_card(draw, box, radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)

def draw_header(draw, slide_num, cat, title_dark, title_accent, subtitle, right_badge=None, dark=False):
    line_col = DARK_BORDER if dark else BORDER_LIGHT
    t_main = (248, 250, 252) if dark else TEXT_MAIN
    t_acc = SAM_SKY if dark else SAM_BLUE
    t_sub = (148, 163, 184) if dark else TEXT_SUB
    sep_col = (71, 85, 105) if dark else (203, 213, 225)

    draw.line([(100, 48), (1820, 48)], fill=line_col, width=1)
    pill_theme = 'sky_dark' if dark else 'blue'
    draw_pill(draw, left_x=100, cy=78, text=f"{slide_num:02d} {cat}", font=get_exact_font(14, 'bold'), theme=pill_theme, pad_x=13, height=26)
    if right_badge:
        txt, th = right_badge
        bw = draw.textlength(txt, font=get_exact_font(13, 'bold')) + 28
        draw_pill(draw, left_x=1820 - bw, cy=78, text=txt, font=get_exact_font(13, 'bold'), theme=th, solid=True, pad_x=14, height=28)

    f_t = get_exact_font(33, 'bold')
    if "|" in title_dark:
        left_part = title_dark.split("|")[0].rstrip()
        w_left = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=t_main)
        sep_x = int(round(100 + w_left + 16))
        draw.line([(sep_x, 124), (sep_x, 150)], fill=sep_col, width=2)
        draw.text((sep_x + 16, 118), title_accent.lstrip(), font=f_t, fill=t_acc)
    else:
        w_d = draw.textlength(title_dark, font=f_t)
        draw.text((100, 118), title_dark, font=f_t, fill=t_main)
        draw.text((100 + w_d, 118), title_accent, font=f_t, fill=t_acc)

    draw.text((100, 164), subtitle, font=get_exact_font(15, 'regular'), fill=t_sub)

def draw_footer(draw, slide_num, dark=False):
    line_col = DARK_BORDER if dark else BORDER_LIGHT
    brand_col = SAM_SKY if dark else SAM_BLUE
    sub_col = (148, 163, 184)
    page_col = (226, 232, 240) if dark else TEXT_SUB

    draw.line([(100, 995), (1820, 995)], fill=line_col, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "SAM · MES & ERP"
    draw.text((100, 1018), brand, font=f_b, fill=brand_col)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   역할별 맞춤 화면 제공 MES · ERP 통합 생산관리 플랫폼", font=get_font(11, 'medium'), fill=sub_col)
    draw.text((1060, 1018), "코드브릿지엑스 B2B 스마트 팩토리 클라우드 SaaS", font=get_font(10.5, 'medium'), fill=sub_col, anchor='mt')
    draw.text((1820, 1018), f"PAGE {slide_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=page_col, anchor='rt')

def rounded_mask(size, radius):
    m = Image.new('L', size, 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size[0], size[1]], radius=radius, fill=255)
    return m

def fit_cover(im, tw, th):
    iw, ih = im.size
    scale = max(tw / iw, th / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    r = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left = max(0, (nw - tw) // 2)
    top = 0  # preserve top header/nav of web screens
    return r.crop((left, top, left + tw, top + th))

def fit_contain(im, tw, th, bg=(255, 255, 255)):
    iw, ih = im.size
    scale = min(tw / iw, th / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    r = im.resize((nw, nh), Image.Resampling.LANCZOS)
    out = Image.new('RGBA', (tw, th), (*bg, 255))
    ox = (tw - nw) // 2
    oy = (th - nh) // 2
    out.paste(r.convert('RGBA'), (ox, oy), r.convert('RGBA'))
    return out

def paste_shadow_box(base, x, y, w, h, radius=14, blur=24, alpha=45, offset=(0, 10)):
    pad = blur * 2
    sh = Image.new('RGBA', (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.rounded_rectangle([pad, pad, pad + w, pad + h], radius=radius, fill=(15, 23, 42, alpha))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    base.alpha_composite(sh, (x - pad + offset[0], y - pad + offset[1]))

def paste_browser_frame(base, img_path, x, y, w, h, title="", dark_chrome=False, radius=14, fit='cover'):
    paste_shadow_box(base, x, y, w, h, radius=radius, blur=22, alpha=40 if not dark_chrome else 75, offset=(0, 10))
    frame = Image.new('RGBA', (w, h), (15, 23, 42, 255) if dark_chrome else (255, 255, 255, 255))
    fd = ImageDraw.Draw(frame)
    bar_h = 30
    bar_bg = (30, 41, 59) if dark_chrome else (241, 245, 249)
    fd.rectangle([0, 0, w, bar_h], fill=bar_bg)
    fd.line([(0, bar_h), (w, bar_h)], fill=(51, 65, 85) if dark_chrome else BORDER_LIGHT, width=1)
    dots = [(239, 68, 68), (245, 158, 11), (34, 197, 94)]
    for i, c in enumerate(dots):
        cx = 16 + i * 16
        fd.ellipse([cx - 4.5, bar_h // 2 - 4.5, cx + 4.5, bar_h // 2 + 4.5], fill=c)
    if title:
        fd.text((w // 2, bar_h // 2), title, font=get_exact_font(11.5, 'medium'),
                fill=(148, 163, 184) if dark_chrome else TEXT_SUB, anchor='mm')

    if os.path.exists(img_path):
        src = Image.open(img_path).convert('RGBA')
        content_h = h - bar_h
        if fit == 'contain':
            bg_c = (15, 23, 42) if dark_chrome else (255, 255, 255)
            fitted = fit_contain(src, w, content_h, bg=bg_c)
        else:
            fitted = fit_cover(src, w, content_h)
        frame.paste(fitted, (0, bar_h))

    # Crisp outer border inside rounded mask
    fd.rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, outline=(51, 65, 85) if dark_chrome else (203, 213, 225), width=2)
    mask = rounded_mask((w, h), radius)
    base.paste(frame, (x, y), mask)

def paste_tablet_bezel(base, img_path, x, y, w, h, bezel=14, radius=24, bg=(255, 255, 255)):
    paste_shadow_box(base, x, y, w, h, radius=radius, blur=26, alpha=55, offset=(0, 12))
    frame = Image.new('RGBA', (w, h), (15, 23, 42, 255))
    fd = ImageDraw.Draw(frame)
    fd.rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=(15, 23, 42), outline=(51, 65, 85), width=2)
    sw, sh = w - bezel * 2, h - bezel * 2
    if os.path.exists(img_path):
        src = Image.open(img_path).convert('RGBA')
        fitted = fit_cover(src, sw, sh)
        smask = rounded_mask((sw, sh), max(8, radius - bezel + 2))
        frame.paste(fitted, (bezel, bezel), smask)
    mask = rounded_mask((w, h), radius)
    base.paste(frame, (x, y), mask)

def paste_phone_bezel(base, img_path, x, y, w, h, bezel=10, radius=32):
    paste_shadow_box(base, x, y, w, h, radius=radius, blur=26, alpha=65, offset=(0, 12))
    frame = Image.new('RGBA', (w, h), (15, 23, 42, 255))
    fd = ImageDraw.Draw(frame)
    fd.rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=(15, 23, 42), outline=(71, 85, 105), width=2)
    sw, sh = w - bezel * 2, h - bezel * 2
    if os.path.exists(img_path):
        src = Image.open(img_path).convert('RGBA')
        fitted = fit_cover(src, sw, sh)
        smask = rounded_mask((sw, sh), max(12, radius - bezel + 2))
        frame.paste(fitted, (bezel, bezel), smask)
    # Subtle dynamic island pill
    dw = int(w * 0.28)
    fd.rounded_rectangle([w // 2 - dw // 2, bezel + 7, w // 2 + dw // 2, bezel + 18], radius=6, fill=(10, 14, 24))
    mask = rounded_mask((w, h), radius)
    base.paste(frame, (x, y), mask)

def draw_arrow(draw, p1, p2, color=(148, 163, 184), width=2, head=9):
    draw.line([p1, p2], fill=color, width=width)
    ang = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
    a1 = ang + math.pi * 0.82
    a2 = ang - math.pi * 0.82
    pts = [p2, (p2[0] + head * math.cos(a1), p2[1] + head * math.sin(a1)),
           (p2[0] + head * math.cos(a2), p2[1] + head * math.sin(a2))]
    draw.polygon(pts, fill=color)

def save_slide(base, num):
    out_path = os.path.join(OUT_DIR, f"slide_{num:02d}.png")
    base.convert('RGB').save(out_path, "PNG", optimize=True)
    print(f"Saved slide_{num:02d}.png")

# =============================================================
# SLIDE 01: HERO COVER (Wallpad Gold Standard + Multi-Device)
# =============================================================
def make_slide_01():
    base = Image.new('RGBA', (W, H), (*BG_HERO, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([860, 80, 1880, 840], fill=(0, 81, 255, 22))
    gd.ellipse([1040, 220, 1780, 780], fill=(14, 165, 233, 18))
    glow = glow.filter(ImageFilter.GaussianBlur(130))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    draw.line([(100, 52), (1820, 52)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=78, text="B2B ENTERPRISE SAAS CASE STUDY", font=get_font(11, 'bold'), theme='blue', pad_x=13, height=28)
    meta = "Cloud MES & ERP  ·  2025.09 – 2026.01  ·  참여율 100%  ·  Service Planning · UX · UI · Design System"
    draw.text((1820, 78), meta, font=get_font(12, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 134), "CODEBRIDGEX · SAM SMART AUTOMATION MANAGEMENT", font=get_font(12, 'bold'), fill=SAM_BLUE)
    draw.text((100, 166), "생산부터 경영까지,", font=get_font(30, 'bold'), fill=TEXT_MAIN)
    draw.text((100, 218), "SAM MES & ERP Platform", font=get_font(38, 'black'), fill=SAM_BLUE)

    draw.text((100, 296), "제조 현장 실행(MES)과 전사 경영 관리(ERP)를 단일 클라우드 SaaS로 통합하고,", font=get_font(13, 'regular'), fill=TEXT_SUB)
    draw.text((100, 322), "대표이사의 모바일 즉시 의사결정부터 현장 작업자 1-Tap 터치까지 역할별 UX 표준을 완성했습니다.", font=get_font(13, 'semibold'), fill=TEXT_MAIN)

    strengths = [
        ("01", "MES+ERP 통합", "별도 프로그램 없는 올인원 플랫폼", "All-in-One SaaS",
         "영업·구매·재고·결재(ERP)와 생산·설비·품질(MES)을 단일 엔진에서 실시간 통합"),
        ("02", "역할별 맞춤 UX", "로그인 권한(RBAC) 기반 동적 화면", "Role-Based Adaptive UI",
         "대표이사·공장장·품질담당·현장 작업자 직무에 꼭 필요한 메뉴와 위젯만 자동 노출"),
        ("03", "멀티 테마·디바이스", "PC 관제 다크 · 현장 10인치 라이트 · 모바일", "3-Device Dual Theme",
         "관제실 야간 다크모드와 밝은 공장 현장용 고명도 라이트모드를 단일 토큰으로 구현"),
        ("04", "업종별 커스텀", "13개 모듈 · 4대 공통 템플릿 · 위젯 빌더", "Code-Based System",
         "업종·공정 사전 진단 기반 프리셋과 1x~6x 커스텀 위젯 빌더로 도입 기간 80% 단축")
    ]
    sy = 390
    for idx, (num, tag, title, eng, desc) in enumerate(strengths):
        draw_pill(draw, left_x=100, cy=sy, text=num, font=get_font(10.5, 'bold'), theme='gray', pad_x=10, height=24)
        draw_pill(draw, left_x=148, cy=sy, text=tag, font=get_font(10.5, 'bold'), theme='blue', pad_x=11, height=24)
        tw_tag = draw.textlength(tag, font=get_font(10.5, 'bold')) + 22
        tx = 148 + tw_tag + 14
        draw.text((tx, sy), title, font=get_font(13.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        tw_t = draw.textlength(title, font=get_font(13.5, 'bold'))
        draw.text((tx + tw_t + 10, sy), f"·  {eng}", font=get_font(11.5, 'medium'), fill=TEXT_MUTE, anchor='lm')
        draw.text((148, sy + 24), desc, font=get_font(11.5, 'regular'), fill=TEXT_SUB)
        if idx < 3:
            draw.line([(100, sy + 58), (850, sy + 58)], fill=BORDER_SOFT, width=1)
        sy += 82

    # Right Multi-Device Hardware Composition (Real Screenshots)
    draw_pill(draw, left_x=1636, cy=128, text="3-DEVICE CLOUD SAAS", font=get_font(10.5, 'bold'), theme='dark', solid=True, pad_x=14, height=28)
    # 1) Back-right Desktop Dark Control Browser
    paste_browser_frame(base, os.path.join(MOCKUPS_DIR, "render_desktop_dashboard_dark.png"),
                        1030, 174, 790, 505, title="SAM MES & ERP — Executive Control Center (Dark Mode)", dark_chrome=True, radius=16)
    # 2) Front-center 10" Field Worker Light Tablet
    paste_tablet_bezel(base, os.path.join(MOCKUPS_DIR, "render_tablet_worker_light.jpg"),
                       940, 390, 480, 352, bezel=11, radius=22)
    # 3) Front-left Executive Dark Mobile Phone
    paste_phone_bezel(base, os.path.join(MOCKUPS_DIR, "render_mobile_dashboard_dark.png"),
                      1585, 365, 210, 405, bezel=9, radius=28)

    # Bottom 4-Column Spec Card (Exact Wallpad Hero Spec Bar)
    draw = ImageDraw.Draw(base)
    draw_card(draw, [100, 828, 1820, 956], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT)
    specs = [
        ("담당 역할", "서비스 기획 100% · UX/UI 단독 총괄", "역할별 RBAC IA · 13개 모듈 화면 설계 · 코드 기반 디자인 시스템"),
        ("진행 기간", "2025.09 – 2026.01 (5개월)", "선투입 기획부터 상용 배포·멀티 디바이스 반응형 검증 완료"),
        ("디자인 시스템", "4대 공통 템플릿 · 다크/라이트 토큰", "CommonList/Form/Edit/Detail 표준화 · 1x~6x 위젯 빌더"),
        ("핵심 성과", "설계 공수 50% 단축 · 1초 실시간 관제", "GenAI 실무 파이프라인 도입 · 수기 집계 24시간→1초 전환")
    ]
    cw = 1720 // 4
    for i, (k, v, sub) in enumerate(specs):
        sx = 100 + i * cw + 26
        if i > 0:
            draw.line([(100 + i * cw, 850), (100 + i * cw, 934)], fill=BORDER_LIGHT, width=1)
        draw.text((sx, 848), k, font=get_font(10.5, 'bold'), fill=SAM_BLUE)
        draw.text((sx, 874), v, font=get_font(13.5, 'bold'), fill=TEXT_MAIN)
        draw.text((sx, 906), sub, font=get_font(10.5, 'regular'), fill=TEXT_SUB)

    draw_footer(draw, 1)
    save_slide(base, 1)

# =============================================================
# SLIDE 02: MARKET & PROBLEM STUDY (3-Col Cards + Data Charts)
# =============================================================
def make_slide_02():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 2, "USER RESEARCH & PROBLEM",
                "Problem Definition |", "제조 현장의 데이터 파편화, 실시간 파이프라인으로 극복",
                "중소·중견 제조사 임직원 150명 설문 및 CEO 120개사 인터뷰를 통해 3대 핵심 병목과 해결 전략을 도출했습니다.",
                right_badge=("FIELD RESEARCH", 'blue'))

    # Top 3 Equal Problem -> Solution Cards (Wallpad-style clean 3-col grid)
    problems = [
        ("01", "데이터 파편화", "손실: 월 160시간 수기 낭비",
         "부서별 엑셀 수작업 → 전사 데이터 일원화",
         "수주·생산·재고·회계 데이터가 엑셀과 수기 전표로 분산되어 누락 및 결산 오차 반복",
         "생산(MES) 실적과 경영(ERP) 자금이 실시간 연동되는 단일 파이프라인으로 수기 공수 99.9% 절감"),
        ("02", "현장 보고 지연", "손실: 라인 정지 45분 지연",
         "유선·구두 보고 의존 → 멀티 디바이스 원격 관제",
         "설비 이상·비가동 발생 시 현장 방문이나 전화 보고에 의존해 경영진 긴급 의사결정 지연",
         "PC·10인치 태블릿·모바일 반응형 텔레메트리 관제로 외근 중에도 1초 내 병목 파악 및 승인"),
        ("03", "대기업형 SI 장벽", "손실: 초기 구축비 3.8억 부담",
         "복잡한 레거시 UI → 역할(RBAC) 경량화 인터페이스",
         "수억 원대 구축 비용과 불필요한 다단계 메뉴 노출로 현장 작업자의 시스템 기피·오조작 유발",
         "경영진·관리자·작업자 직무별 필수 위젯만 배치하는 1-Tap 터치 중심 모듈형 SaaS 적용")
    ]
    cw = 556
    gap = 26
    for i, (num, tag, loss, title, prob, sol) in enumerate(problems):
        x1 = 100 + i * (cw + gap)
        x2 = x1 + cw
        draw_card(draw, [x1, 212, x2, 520], radius=18)
        # Top accent strip
        draw.rounded_rectangle([x1 + 24, 232, x1 + 64, 238], radius=3, fill=SAM_BLUE)
        draw_pill(draw, left_x=x1 + 24, cy=264, text=f"{num} · {tag}", font=get_font(10.5, 'bold'), theme='blue', pad_x=11, height=24)
        lw = draw.textlength(loss, font=get_font(10, 'bold')) + 22
        draw_pill(draw, left_x=x2 - 24 - lw, cy=264, text=loss, font=get_font(10, 'bold'), theme='red', pad_x=11, height=24)

        draw.text((x1 + 24, 294), title, font=get_font(14.5, 'bold'), fill=TEXT_MAIN)
        draw.line([(x1 + 24, 330), (x2 - 24, 330)], fill=BORDER_SOFT, width=1)

        # Problem sub-box
        draw.rounded_rectangle([x1 + 24, 344, x2 - 24, 418], radius=10, fill=(255, 245, 246), outline=(254, 205, 211))
        draw_pill(draw, left_x=x1 + 36, cy=364, text="PROBLEM", font=get_font(9, 'bold'), theme='red', solid=True, pad_x=8, height=19)
        draw_multiline(draw, x1 + 36, 380, prob, get_font(10.8, 'regular'), TEXT_BODY, cw - 72, line_gap=4)

        # Solution sub-box
        draw.rounded_rectangle([x1 + 24, 428, x2 - 24, 502], radius=10, fill=(239, 246, 255), outline=(191, 219, 254))
        draw_pill(draw, left_x=x1 + 36, cy=448, text="SOLUTION", font=get_font(9, 'bold'), theme='blue', solid=True, pad_x=8, height=19)
        draw_multiline(draw, x1 + 36, 464, sol, get_font(10.8, 'semibold'), TEXT_MAIN, cw - 72, line_gap=4)

    # Bottom Left: Donut Chart Card
    draw_card(draw, [100, 544, 944, 962], radius=18)
    draw_pill(draw, left_x=128, cy=578, text="정량 서베이 · N=150", font=get_font(10.5, 'bold'), theme='blue', pad_x=11, height=24)
    draw.text((285, 578), "제조 현장 임직원 핵심 애로사항 분포", font=get_font(15, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Crisp 2x Supersampled Donut Chart
    ds = 480
    dimg = Image.new('RGBA', (ds, ds), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dimg)
    slices = [(30, (2, 132, 199)), (25, SAM_BLUE), (25, (99, 102, 241)), (20, (245, 158, 11))]
    ang = -90
    for pct, col in slices:
        sweep = pct * 3.6
        dd.pieslice([20, 20, ds - 20, ds - 20], start=ang, end=ang + sweep - 2.5, fill=col)
        ang += sweep
    dd.ellipse([128, 128, ds - 128, ds - 128], fill=(255, 255, 255, 255))
    dimg = dimg.resize((240, 240), Image.Resampling.LANCZOS)
    base.alpha_composite(dimg, (145, 636))
    draw.text((265, 742), "개선 시급도", font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='mm')
    draw.text((265, 768), "100%", font=get_font(20, 'black'), fill=TEXT_MAIN, anchor='mm')

    legend = [
        ("기존 시스템 UI 불만족", "복잡한 메뉴 뎁스와 느린 터치 반응 속도", "30%", (2, 132, 199)),
        ("부서별 엑셀 관리 파편화", "데이터 불일치 및 수기 취합 오류 빈번", "25%", SAM_BLUE),
        ("수작업 및 유선 구두 보고", "실시간 모니터링 불가 및 의사결정 지연", "25%", (99, 102, 241)),
        ("대기업형 구축 비용 부담", "수억 원대 SI 패키지 도입 예산 장벽", "20%", (245, 158, 11)),
    ]
    ly = 626
    for t, sub, pct, col in legend:
        draw.rounded_rectangle([422, ly, 916, ly + 62], radius=10, fill=SUB_CARD, outline=BORDER_LIGHT)
        draw.ellipse([438, ly + 17, 448, ly + 27], fill=col)
        draw.text((458, ly + 12), t, font=get_font(12, 'bold'), fill=TEXT_MAIN)
        draw.text((458, ly + 36), sub, font=get_font(10, 'regular'), fill=TEXT_SUB)
        draw.text((900, ly + 22), pct, font=get_font(15, 'black'), fill=col, anchor='rm')
        ly += 70

    draw.rounded_rectangle([128, 912, 916, 946], radius=8, fill=(239, 246, 255))
    draw.text((144, 929), "KEY INSIGHT", font=get_font(10, 'bold'), fill=SAM_BLUE, anchor='lm')
    draw.text((246, 929), "현장 불만 1순위는 '느린 UI 및 수기 병행' — 실시간 경량 반응형 시스템 전환 필수", font=get_font(10.8, 'medium'), fill=TEXT_MAIN, anchor='lm')

    # Bottom Right: CEO Horizontal Bar Chart Card
    draw_card(draw, [970, 544, 1820, 962], radius=18)
    draw_pill(draw, left_x=998, cy=578, text="경영진 서베이 · 120개사", font=get_font(10.5, 'bold'), theme='amber', pad_x=11, height=24)
    draw.text((1175, 578), "중소 제조사 CEO의 가장 큰 관리 애로사항", font=get_font(15, 'bold'), fill=TEXT_MAIN, anchor='lm')

    bars = [
        ("01", "미수금 · 자금 흐름 파악 불가", 37.8, SAM_BLUE),
        ("02", "실시간 생산 진척 모니터링", 26.8, (14, 165, 233)),
        ("03", "수주 / 발주 현황 실시간 동기화", 12.2, (59, 130, 246)),
        ("04", "타 부서 간 데이터 취합 지연", 12.2, (99, 102, 241)),
        ("05", "납기 관리 및 지연 공정 예측", 6.8, (148, 163, 184)),
        ("06", "작업자 근태 및 기준정보 관리", 4.2, (148, 163, 184)),
    ]
    by = 632
    for num, lbl, val, col in bars:
        draw.text((1002, by + 11), num, font=get_font(11, 'bold'), fill=TEXT_MUTE, anchor='lm')
        draw.text((1034, by + 11), lbl, font=get_font(11.8, 'semibold'), fill=TEXT_MAIN, anchor='lm')
        bx1, bx2 = 1272, 1730
        draw.rounded_rectangle([bx1, by + 3, bx2, by + 20], radius=8, fill=(241, 245, 249))
        fw = max(24, int((bx2 - bx1) * (val / 42.0)))
        draw.rounded_rectangle([bx1, by + 3, bx1 + fw, by + 20], radius=8, fill=col)
        draw.text((bx2 + 12, by + 11), f"{val:.1f}%", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        by += 44

    draw.rounded_rectangle([998, 912, 1792, 946], radius=8, fill=(255, 251, 235), outline=(253, 230, 138))
    draw.text((1014, 929), "CEO VOC", font=get_font(10, 'bold'), fill=SAM_AMBER, anchor='lm')
    draw.text((1095, 929), "\"퇴근 후에도 공장 가동률과 미수금 현황을 모바일로 한눈에 보는 것이 최대 소원\"", font=get_font(10.8, 'medium'), fill=TEXT_MAIN, anchor='lm')

    draw_footer(draw, 2)
    save_slide(base, 2)

# =============================================================
# SLIDE 03: ROLE-BASED ALL-IN-ONE UX
# =============================================================
def make_slide_03():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 3, "CORE UX ARCHITECTURE",
                "Role-Based All-in-One UX |", "역할별 맞춤 메뉴 · MES+ERP 통합 · 업종 프리셋",
                "별도 개별 프로그램 없이 대표이사의 모바일 즉시 의사결정부터 현장 작업자 실무까지 단일 플랫폼에서 완결하는 UX 아키텍처",
                right_badge=("ROLE-BASED UX", 'blue'))

    roles = [
        ("ROLE 01 · 대표이사 (CEO)", 'blue', SAM_BLUE, "전사 공정 한눈에 관제 & 모바일 즉시 의사결정",
         [("통합 관제", "MES(생산·가동률·납기)와 ERP(매출·손익·결재) 핵심 지표를 한 화면에서 직관 파악"),
          ("모바일 알림", "설비 이상·납기 지연·긴급 결재 등 주요 이슈를 모바일 실시간 알림으로 보고받고 즉시 승인"),
          ("비즈 가치", "현장 방문이나 엑셀 취합 대기 없이 언제 어디서든 1분 내 신속한 경영 판단 지원")]),
        ("ROLE 02 · 공장장 / 공정·품질 관리자", 'purple', SAM_PURPLE, "생산계획 · 작업지시 · 품질(SPC) 집중 관제 뷰",
         [("맞춤 메뉴", "스마트 간트 스케줄러·호기별 작업지시·자재 수급·부적합(CAPA) 관리 메뉴만 노출"),
          ("현장 동기화", "관제실 PC와 현장 10인치 태블릿이 실시간 연동되어 병목 공정 즉시 재배치·지시 배포"),
          ("비즈 가치", "불필요한 회계·인사 메뉴를 권한 단에서 차단해 현장 생산성·품질 관리에 100% 집중")]),
        ("ROLE 03 · 현장 작업자 / 영업·구매 담당자", 'teal', SAM_TEAL, "개별 프로그램 불필요 · 직무 전용 원스톱 업무",
         [("직무 전용", "작업자(1-Tap 실적·LOT 스캔) / 영업·구매(수주·발주·재고) 등 본인 역할 메뉴만 경량 노출"),
          ("원스톱 완결", "엑셀·별도 ERP·메신저를 오갈 필요 없이 단일 프로그램 안에서 담당 업무 100% 처리"),
          ("비즈 가치", "방진 장갑 터치 대응 대형 버튼(48px+)과 자동 연계 로직으로 교육 비용·오입력 리스크 최소화")])
    ]
    cw = 556
    gap = 26
    for i, (badge, th, accent, title, rows) in enumerate(roles):
        x1 = 100 + i * (cw + gap)
        x2 = x1 + cw
        draw_card(draw, [x1, 212, x2, 594], radius=18)
        draw.rounded_rectangle([x1 + 26, 232, x1 + 80, 238], radius=3, fill=accent)
        draw_pill(draw, left_x=x1 + 26, cy=264, text=badge, font=get_font(10.5, 'bold'), theme=th, pad_x=12, height=25)
        draw.text((x1 + 26, 294), title, font=get_font(14.5, 'bold'), fill=TEXT_MAIN)
        draw.line([(x1 + 26, 330), (x2 - 26, 330)], fill=BORDER_SOFT, width=1)

        ry = 346
        for k, v in rows:
            draw.rounded_rectangle([x1 + 26, ry, x2 - 26, ry + 70], radius=11, fill=SUB_CARD, outline=BORDER_LIGHT)
            draw_pill(draw, left_x=x1 + 38, cy=ry + 35, text=k, font=get_font(10, 'bold'), theme=th, pad_x=10, height=24)
            draw_multiline(draw, x1 + 136, ry + 14, v, get_font(10.8, 'regular'), TEXT_BODY, cw - 178, line_gap=5)
            ry += 78

    # Bottom Left: ALL-IN-ONE ARCHITECTURE
    draw_card(draw, [100, 618, 944, 962], radius=18)
    draw_pill(draw, left_x=128, cy=650, text="ALL-IN-ONE ARCHITECTURE", font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=24)
    draw.text((128, 678), "MES와 ERP를 모두 품은 단일 통합 플랫폼 구조", font=get_font(16, 'bold'), fill=TEXT_MAIN)
    draw.text((128, 706), "별도 개별 프로그램 없이 제조 현장(MES)과 경영 관리(ERP) 데이터를 하나의 엔진에서 실시간 통합", font=get_font(11, 'regular'), fill=TEXT_SUB)

    # MES box
    draw.rounded_rectangle([128, 742, 492, 872], radius=14, fill=(239, 246, 255), outline=(191, 219, 254))
    draw.text((150, 758), "MES · 제조 현장 실행", font=get_font(13, 'bold'), fill=SAM_BLUE)
    for j, item in enumerate(["•  생산 계획 · 작업지시 배포", "•  실시간 공정 실적 · 설비 OEE", "•  품질 검사(SPC) · LOT 이력 추적"]):
        draw.text((150, 790 + j * 25), item, font=get_font(11.2, 'medium'), fill=TEXT_BODY)

    # Plus icon
    draw.ellipse([504, 789, 540, 825], fill=SAM_BLUE)
    draw.text((522, 807), "+", font=get_font(16, 'black'), fill=(255, 255, 255), anchor='mm')

    # ERP box
    draw.rounded_rectangle([552, 742, 916, 872], radius=14, fill=(245, 243, 255), outline=(221, 214, 254))
    draw.text((574, 758), "ERP · 전사 경영 관리", font=get_font(13, 'bold'), fill=SAM_PURPLE)
    for j, item in enumerate(["•  견적 · 수주 · 매출 / 매입 관리", "•  BOM 소요량(MRP) · 구매 발주", "•  창고 재고 · 전자결재 · 인사/근태"]):
        draw.text((574, 790 + j * 25), item, font=get_font(11.2, 'medium'), fill=TEXT_BODY)

    # Bottom summary strip
    draw.rounded_rectangle([128, 888, 916, 940], radius=10, fill=DARK_CARD)
    draw.text((148, 914), "단일 플랫폼 실시간 동기화  →  현장 실적 입력 즉시 매출·재고·납기 대시보드 & 대표이사 모바일 자동 반영",
              font=get_font(11.2, 'semibold'), fill=(241, 245, 249), anchor='lm')

    # Bottom Right: INDUSTRY PRESET ENGINE
    draw_card(draw, [970, 618, 1820, 962], radius=18)
    draw_pill(draw, left_x=998, cy=650, text="INDUSTRY PRESET ENGINE", font=get_font(10.5, 'bold'), theme='teal', pad_x=12, height=24)
    draw.text((998, 678), "사업군 사전 조사 기반 업종별 커스텀 프리셋", font=get_font(16, 'bold'), fill=TEXT_MAIN)
    draw.text((998, 706), "고객사 업종과 공정 흐름을 진단해 최적화된 메뉴·권한·화면을 원클릭 프리셋으로 맞춤 제공", font=get_font(11, 'regular'), fill=TEXT_SUB)

    steps = [
        ("STEP 01", "사업군 · 공정 사전 조사", "고객사 업종·공정 흐름·\n직무 권한 구조 정밀 진단"),
        ("STEP 02", "역할 · 메뉴 커스텀 설계", "불필요 기능 제거 및 업종\n필수 MES+ERP 모듈 조합"),
        ("STEP 03", "업종 프리셋 즉시 배포", "커스텀 프리셋 원클릭 적용\n→ 도입 즉시 현장 가동"),
    ]
    sw = 248
    for i, (st, t, d) in enumerate(steps):
        sx = 998 + i * (sw + 25)
        draw.rounded_rectangle([sx, 742, sx + sw, 872], radius=14, fill=SUB_CARD, outline=BORDER_LIGHT)
        draw.text((sx + 18, 758), st, font=get_font(10.5, 'bold'), fill=SAM_TEAL)
        draw.text((sx + 18, 782), t, font=get_font(12.5, 'bold'), fill=TEXT_MAIN)
        draw_multiline(draw, sx + 18, 814, d, get_font(10.8, 'regular'), TEXT_SUB, sw - 36, line_gap=5)
        if i < 2:
            draw_arrow(draw, (sx + sw + 5, 807), (sx + sw + 20, 807), color=SAM_TEAL, width=2, head=7)

    # Preset pills bar
    draw.rounded_rectangle([998, 888, 1792, 940], radius=10, fill=(240, 253, 250), outline=(153, 246, 228))
    px = 1014
    for pt in ["사출 · 금형 프리셋", "정밀 가공 프리셋", "전자 조립 · SMT 프리셋", "식품 · 물류 프리셋"]:
        pw = draw_pill(draw, left_x=px, cy=914, text=pt, font=get_font(10, 'bold'), theme='teal', pad_x=11, height=24)
        px += pw + 10
    draw.text((1776, 914), "SI 도입 기간 80% 단축", font=get_font(11, 'bold'), fill=SAM_TEAL, anchor='rm')

    draw_footer(draw, 3)
    save_slide(base, 3)

# =============================================================
# SLIDE 04: IA & END-TO-END WORKFLOW
# =============================================================
def make_slide_04():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 4, "IA & WORKFLOW",
                "Information Architecture |", "역할별 권한 구조 설계와 수주~출하 End-to-End 플로우",
                "역할(CEO·담당자·작업자)별 접근 권한 정보 구조와 수주·생산·품질 분기·출하·매출 확인까지 이어지는 전체 업무 플로우를 설계했습니다.",
                right_badge=("RBAC & E2E FLOW", 'blue'))

    # Left Card: RBAC IA Tree
    draw_card(draw, [100, 212, 845, 962], radius=18)
    bw_ia = draw_pill(draw, left_x=128, cy=246, text="IA & ACCESS STRUCTURE", font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=24)
    draw.text((128 + bw_ia + 12, 246), "역할별 접근 권한 (RBAC) 및 모듈 계층 구조", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.rounded_rectangle([128, 276, 817, 886], radius=14, fill=SUB_CARD, outline=BORDER_LIGHT)

    # Root Node
    cx_root = 472
    draw.rounded_rectangle([cx_root - 135, 310, cx_root + 135, 368], radius=29, fill=DARK_CARD)
    draw.text((cx_root, 339), "SAM MES & ERP 시스템", font=get_font(14, 'bold'), fill=(255, 255, 255), anchor='mm')

    # Branch lines
    cols = [245, 472, 699]
    draw.line([(cx_root, 368), (cx_root, 400)], fill=(148, 163, 184), width=2)
    draw.line([(cols[0], 400), (cols[2], 400)], fill=(148, 163, 184), width=2)

    tree_data = [
        ("CEO", "전체 권한", "경영 총괄 · 전사 승인", SAM_BLUE, (239, 246, 255),
         "CEO 대시보드", "경영 현황 · KPI · 결재",
         "전체 모듈 접근", "모든 메뉴 · 전체 데이터"),
        ("담당자", "역할별 권한", "영업·생산·품질·자재·회계", SAM_TEAL, (240, 253, 250),
         "담당자 대시보드", "담당 업무 현황 중심",
         "담당 모듈 접근", "판매·생산·품질·자재·회계"),
        ("작업자 / 생산자", "제한 권한", "현장 태블릿·모바일 최적화", SAM_AMBER, (255, 251, 235),
         "작업자 전용 화면", "내 작업 지시 중심",
         "작업 기능 접근", "작업 시작·완료·불량 보고"),
    ]
    for cx, (r1, r2, r3, col, bg, d1, d2, m1, m2) in zip(cols, tree_data):
        draw_arrow(draw, (cx, 400), (cx, 430), color=(148, 163, 184), width=2, head=8)
        draw.rounded_rectangle([cx - 98, 430, cx + 98, 524], radius=14, fill=bg, outline=col, width=2)
        draw.text((cx, 452), r1, font=get_font(13.5, 'bold'), fill=col, anchor='mm')
        draw.text((cx, 478), r2, font=get_font(10.8, 'bold'), fill=TEXT_MAIN, anchor='mm')
        draw.text((cx, 502), r3, font=get_font(9.8, 'regular'), fill=TEXT_SUB, anchor='mm')

        draw_arrow(draw, (cx, 524), (cx, 588), color=(148, 163, 184), width=2, head=8)
        draw.rounded_rectangle([cx - 98, 588, cx + 98, 668], radius=14, fill=CARD_LIGHT, outline=col, width=1)
        draw.text((cx, 616), d1, font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='mm')
        draw.text((cx, 644), d2, font=get_font(10.2, 'regular'), fill=TEXT_SUB, anchor='mm')

        draw_arrow(draw, (cx, 668), (cx, 732), color=(148, 163, 184), width=2, head=8)
        draw.rounded_rectangle([cx - 98, 732, cx + 98, 816], radius=14, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.text((cx, 762), m1, font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='mm')
        draw.text((cx, 790), m2, font=get_font(10, 'regular'), fill=TEXT_SUB, anchor='mm')

    draw.rounded_rectangle([128, 900, 817, 944], radius=10, fill=(239, 246, 255), outline=(191, 219, 254))
    draw.text((472, 922), "역할(RBAC)에 따라 노출 메뉴와 대시보드를 자동 분리해 현장 인지 부하 및 오조작 리스크를 차단",
              font=get_font(11.2, 'bold'), fill=SAM_BLUE, anchor='mm')

    # Right Card: Order-to-Ship E2E Workflow
    draw_card(draw, [870, 212, 1820, 962], radius=18)
    bw_wf = draw_pill(draw, left_x=898, cy=246, text="ORDER-TO-SHIP WORKFLOW", font=get_font(10.5, 'bold'), theme='teal', pad_x=12, height=24)
    draw.text((898 + bw_wf + 12, 246), "수주 기반 생산·품질·출하 End-to-End 비즈니스 플로우", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.rounded_rectangle([898, 276, 1792, 886], radius=14, fill=SUB_CARD, outline=BORDER_LIGHT)

    def node_box(x, y, w, h, label, bg=CARD_LIGHT, border=BORDER_LIGHT, text_col=TEXT_MAIN, bw=1, r=12):
        draw.rounded_rectangle([x, y, x + w, y + h], radius=r, fill=bg, outline=border, width=bw)
        lines = label.split('\n')
        if len(lines) == 1:
            draw.text((x + w / 2, y + h / 2), label, font=get_font(11.5, 'bold'), fill=text_col, anchor='mm')
        else:
            draw.text((x + w / 2, y + h / 2 - 11), lines[0], font=get_font(11.2, 'bold'), fill=text_col, anchor='mm')
            draw.text((x + w / 2, y + h / 2 + 11), lines[1], font=get_font(11.2, 'bold'), fill=text_col, anchor='mm')

    # Col 1: Login -> Dashboard -> Quote -> Order -> WO
    node_box(926, 304, 128, 48, "로그인", bg=DARK_CARD, border=DARK_CARD, text_col=(255, 255, 255), r=24)
    draw_arrow(draw, (990, 352), (990, 404))
    node_box(922, 404, 136, 58, "역할별 대시보드\n진입", bg=(239, 246, 255), border=SAM_BLUE, text_col=SAM_BLUE, bw=2)
    draw_arrow(draw, (990, 462), (990, 518))
    node_box(922, 518, 136, 54, "견적 확인")
    draw_arrow(draw, (990, 572), (990, 632))
    node_box(922, 632, 136, 54, "수주 확정")
    draw_arrow(draw, (990, 686), (990, 756))
    node_box(922, 756, 136, 56, "작업지시 생성", bg=(239, 246, 255), border=SAM_BLUE, text_col=SAM_BLUE, bw=2)

    # Col 2: Worker Start -> Prod Log -> Inspection Request
    draw.line([(1058, 784), (1142, 784)], fill=(148, 163, 184), width=2)
    draw_arrow(draw, (1142, 784), (1142, 686))
    node_box(1078, 630, 128, 56, "작업자\n작업 시작", bg=(240, 253, 250), border=SAM_TEAL, text_col=SAM_TEAL, bw=2)
    draw_arrow(draw, (1142, 630), (1142, 572))
    node_box(1078, 518, 128, 54, "생산 실적 등록")
    draw_arrow(draw, (1142, 518), (1142, 460))
    node_box(1078, 406, 128, 54, "검사 요청")

    # Col 3: QC Inspect -> QC Result -> Pass/Fail Diamond
    draw_arrow(draw, (1206, 433), (1234, 433))
    node_box(1234, 406, 130, 54, "품질검사 진행")
    draw_arrow(draw, (1299, 460), (1299, 518))
    node_box(1234, 518, 130, 54, "검사 결과 등록")
    draw_arrow(draw, (1299, 572), (1299, 608))

    # Decision Diamond
    dx, dy = 1299, 658
    dpts = [(dx, dy - 50), (dx + 72, dy), (dx, dy + 50), (dx - 72, dy)]
    draw.polygon(dpts, fill=(255, 241, 242), outline=SAM_RED)
    draw.line(dpts + [dpts[0]], fill=SAM_RED, width=2)
    draw.text((dx, dy - 10), "합격 여부", font=get_font(10.8, 'bold'), fill=SAM_RED, anchor='mm')
    draw.text((dx, dy + 12), "판단?", font=get_font(10.8, 'bold'), fill=SAM_RED, anchor='mm')

    # Y·합격 path -> Ship Order -> Ship Done -> Revenue
    draw.line([(dx + 72, dy), (1390, dy), (1390, 433)], fill=SAM_BLUE, width=2)
    draw_arrow(draw, (1390, 433), (1410, 433), color=SAM_BLUE, width=2)
    draw_pill(draw, cx=1390, cy=580, text="Y · 합격", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=9, height=22)

    node_box(1410, 406, 118, 54, "출하 지시", bg=(239, 246, 255), border=SAM_BLUE, text_col=SAM_BLUE, bw=2)
    draw_arrow(draw, (1528, 433), (1546, 433), color=SAM_BLUE, width=2)
    node_box(1546, 406, 114, 54, "출하 완료", bg=(239, 246, 255), border=SAM_BLUE, text_col=SAM_BLUE, bw=2)
    draw_arrow(draw, (1660, 433), (1676, 433), color=SAM_BLUE, width=2)
    node_box(1676, 406, 102, 54, "매출/수금", bg=DARK_CARD, border=DARK_CARD, text_col=(255, 255, 255), r=27)

    # N·불합격 path -> NCR -> Rework -> Re-inspect
    draw.line([(dx, dy + 50), (dx, 784)], fill=SAM_RED, width=2)
    draw_arrow(draw, (dx, 784), (1388, 784), color=SAM_RED, width=2)
    draw_pill(draw, cx=1336, cy=732, text="N · 불합격", font=get_font(9.5, 'bold'), theme='red', solid=True, pad_x=9, height=22)

    node_box(1388, 756, 120, 56, "부적합 등록", bg=(255, 241, 242), border=SAM_RED, text_col=SAM_RED, bw=2)
    draw_arrow(draw, (1508, 784), (1530, 784), color=SAM_RED, width=2)
    node_box(1530, 756, 114, 56, "재작업 지시", bg=(255, 241, 242), border=SAM_RED, text_col=SAM_RED, bw=2)
    draw_arrow(draw, (1644, 784), (1666, 784), color=SAM_RED, width=2)
    node_box(1666, 756, 108, 56, "재검사", bg=(255, 241, 242), border=SAM_RED, text_col=SAM_RED, bw=2)

    # Context callout box
    draw.rounded_rectangle([1418, 526, 1774, 696], radius=14, fill=CARD_LIGHT, outline=(191, 219, 254), width=1)
    draw_pill(draw, left_x=1438, cy=556, text="END-TO-END UX DESIGN", font=get_font(9.5, 'bold'), theme='blue', pad_x=10, height=22)
    draw_multiline(draw, 1438, 582,
                   "단순 생산 실적 등록 화면이 아니라, 수주 이후 생산 실행 · 품질 판정(합격/부적합 분기) · 출하 · 매출/수금 확인까지 이어지는 전체 업무 맥락을 기준으로 엔드투엔드 비즈니스 프로세스를 설계했습니다.",
                   get_font(10.8, 'regular'), TEXT_BODY, 316, line_gap=6)

    draw.rounded_rectangle([898, 900, 1792, 944], radius=10, fill=(240, 253, 250), outline=(153, 246, 228))
    draw.text((1345, 922), "품질 판정(Y/N) 예외 분기까지 단일 프로세스로 통합해 생산·품질·출하·회계 간 데이터 단절을 해소",
              font=get_font(11.2, 'bold'), fill=SAM_TEAL, anchor='mm')

    draw_footer(draw, 4)
    save_slide(base, 4)

# =============================================================
# SLIDE 05: 5-STEP SERVICE UX FLOWCHART (Connected Pipeline)
# =============================================================
def make_slide_05():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 5, "MANUFACTURING FLOWCHART",
                "5-Step Service Flow |", "판단 분기와 실시간 검증을 포함한 5단계 UX 플로우차트",
                "수주 접수부터 MRP 소요량 검증, 작업지시 배포, 현장 실적 수집, 출하 품질 승인까지 정밀한 판단 기호로 연결했습니다.",
                right_badge=("5-STAGE PIPELINE", 'blue'))

    # Legend bar at top-right under header
    draw.rounded_rectangle([1310, 152, 1820, 192], radius=10, fill=CARD_LIGHT, outline=BORDER_LIGHT)
    draw_pill(draw, left_x=1326, cy=172, text="Start/End", font=get_font(9, 'bold'), theme='blue', solid=True, pad_x=9, height=20)
    draw.text((1406, 172), "시작/종료", font=get_font(9.5, 'medium'), fill=TEXT_SUB, anchor='lm')
    draw_pill(draw, left_x=1474, cy=172, text="Screen", font=get_font(9, 'bold'), theme='gray', pad_x=9, height=20)
    draw.text((1540, 172), "핵심 화면", font=get_font(9.5, 'medium'), fill=TEXT_SUB, anchor='lm')
    draw_pill(draw, left_x=1608, cy=172, text="Action", font=get_font(9, 'bold'), theme='blue', pad_x=9, height=20)
    draw.text((1672, 172), "작업 행동", font=get_font(9.5, 'medium'), fill=TEXT_SUB, anchor='lm')
    draw_pill(draw, left_x=1736, cy=172, text="Decision", font=get_font(9, 'bold'), theme='amber', pad_x=9, height=20)

    stages = [
        ("STAGE 01", "수주 접수", "영업본부", SAM_BLUE,
         [("start", "START", "고객사 주문 발주서 접수"),
          ("screen", "UI SCREEN", "영업 수주 등록 화면"),
          ("action", "ACTION", "품목 사양 및 수주 수량 입력"),
          ("decision", "DECISION", "납기 충족 가능한가?"),
          ("action", "ACTION", "BOM 소요량 자동 계산 (MRP)")]),
        ("STAGE 02", "계획 & 발주", "생산관리팀", SAM_INDIGO,
         [("screen", "UI SCREEN", "스마트 간트 스케줄러"),
          ("action", "ACTION", "호기별 생산 일정 드래그 배정"),
          ("decision", "DECISION", "자재 재고 충분한가?"),
          ("action", "ACTION", "부족 자재 구매 발주 자동 생성"),
          ("action", "ACTION", "작업 지시서 (Work Order) 승인")]),
        ("STAGE 03", "현장 투입", "공정 라인", SAM_CYAN,
         [("screen", "UI SCREEN", "호기별 디지털 작업표"),
          ("action", "ACTION", "작업자 로그인 & 지시서 확인"),
          ("action", "ACTION", "원자재 바코드 스캔 & LOT 매핑"),
          ("decision", "DECISION", "투입 자재 LOT 일치?"),
          ("action", "ACTION", "가공 / 조립 작업 개시 (가동)")]),
        ("STAGE 04", "실시간 가공", "오퍼레이터", SAM_TEAL,
         [("screen", "UI SCREEN", "현장 터치 1-Tap 실적 등록"),
          ("action", "ACTION", "양품 수량 & 불량 유형 터치 입력"),
          ("action", "ACTION", "설비 센서 OEE 텔레메트리 연동"),
          ("decision", "DECISION", "공정 불량 발생했는가?"),
          ("action", "ACTION", "부적합품 CAPA 모달 즉시 호출")]),
        ("STAGE 05", "검사 & 출하", "품질/물류팀", SAM_PURPLE,
         [("screen", "UI SCREEN", "최종 품질 검사 & 성적서"),
          ("action", "ACTION", "초·중·종물 AQL 규격 실측"),
          ("decision", "DECISION", "품질 합격 판정?"),
          ("action", "ACTION", "완제품 출하 바코드 라벨 인쇄"),
          ("end", "END", "물류 창고 입고 & 출하 완료")]),
    ]

    cw = 324
    gap = 25
    for idx, (st_lbl, title, dept, accent, nodes) in enumerate(stages):
        x1 = 100 + idx * (cw + gap)
        x2 = x1 + cw
        cx = (x1 + x2) // 2
        draw_card(draw, [x1, 212, x2, 962], radius=18)

        # Stage header banner
        draw.rounded_rectangle([x1 + 14, 226, x2 - 14, 286], radius=12, fill=SUB_CARD, outline=BORDER_LIGHT)
        bw_st = draw_pill(draw, left_x=x1 + 22, cy=256, text=st_lbl, font=get_font(9, 'bold'), theme='blue' if idx < 2 else ('cyan' if idx == 2 else ('teal' if idx == 3 else 'purple')), solid=True, pad_x=8, height=22)
        draw.text((x1 + 22 + bw_st + 9, 256), title, font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((x2 - 22, 256), dept, font=get_font(9.2, 'semibold'), fill=TEXT_MUTE, anchor='rm')

        # Horizontal connector chevron to next stage
        if idx < 4:
            draw_arrow(draw, (x2 + 3, 256), (x2 + gap - 3, 256), color=SAM_BLUE, width=2, head=8)

        ny = 314
        step_h = 128
        for j, (ntype, badge, txt) in enumerate(nodes):
            bh = 82
            if ntype in ("start", "end"):
                draw.rounded_rectangle([x1 + 22, ny, x2 - 22, ny + bh], radius=41, fill=SAM_BLUE)
                draw.text((cx, ny + 25), badge, font=get_font(9.5, 'bold'), fill=(191, 219, 254), anchor='mm')
                draw.text((cx, ny + 52), txt, font=get_font(12, 'bold'), fill=(255, 255, 255), anchor='mm')
            elif ntype == "screen":
                draw.rounded_rectangle([x1 + 22, ny, x2 - 22, ny + bh], radius=12, fill=SUB_CARD, outline=(203, 213, 225), width=1)
                draw.text((cx, ny + 24), f"[ {badge} ]", font=get_font(9.5, 'bold'), fill=TEXT_MUTE, anchor='mm')
                draw.text((cx, ny + 52), txt, font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='mm')
            elif ntype == "action":
                draw.rounded_rectangle([x1 + 22, ny, x2 - 22, ny + bh], radius=12, fill=(248, 251, 255), outline=SAM_BLUE, width=1)
                draw.text((cx, ny + 24), f"•  {badge}", font=get_font(9.5, 'bold'), fill=SAM_BLUE, anchor='mm')
                draw.text((cx, ny + 52), txt, font=get_font(11.5, 'semibold'), fill=TEXT_MAIN, anchor='mm')
            elif ntype == "decision":
                dpts = [(cx, ny - 2), (x2 - 18, ny + bh // 2), (cx, ny + bh + 2), (x1 + 18, ny + bh // 2)]
                draw.polygon(dpts, fill=(255, 251, 235))
                draw.line(dpts + [dpts[0]], fill=SAM_AMBER, width=2)
                draw.text((cx, ny + 28), f"? {badge}", font=get_font(9, 'bold'), fill=SAM_AMBER, anchor='mm')
                draw.text((cx, ny + 50), txt, font=get_font(11, 'bold'), fill=TEXT_MAIN, anchor='mm')

            if j < 4:
                draw_arrow(draw, (cx, ny + bh + 2), (cx, ny + step_h - 4), color=SAM_BLUE if ntype != "decision" else SAM_AMBER, width=2, head=8)
            ny += step_h

    draw_footer(draw, 5)
    save_slide(base, 5)

# =============================================================
# REUSABLE WALLPAD-GRADE 2x2 EDITORIAL SHOWCASE BUILDER
# (Zero dead whitespace: crisp bezel + 3-tile structured spec stack)
# =============================================================
def build_2x2_showcase(slide_num, cat, title_dark, title_accent, subtitle, right_badge, cards):
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, slide_num, cat, title_dark, title_accent, subtitle, right_badge=right_badge)

    positions = [
        (100, 210, 946, 574),
        (974, 210, 1820, 574),
        (100, 598, 946, 962),
        (974, 598, 1820, 962),
    ]
    for (x1, y1, x2, y2), item in zip(positions, cards):
        badge, b_theme, title, img_path, chrome_title, specs = item
        draw_card(draw, [x1, y1, x2, y2], radius=18)

        # Card top header bar (badge + title)
        bw = draw_pill(draw, left_x=x1 + 22, cy=y1 + 32, text=badge, font=get_font(10, 'bold'), theme=b_theme, solid=True, pad_x=11, height=24)
        draw.text((x1 + 22 + bw + 12, y1 + 32), title, font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

        # Left real screenshot inside crisp browser frame
        img_x = x1 + 22
        img_y = y1 + 58
        img_w = 508
        img_h = 286
        paste_browser_frame(base, img_path, img_x, img_y, img_w, img_h, title=chrome_title, dark_chrome=False, radius=12, fit='cover')

        # Right structured 3-tile spec stack (Wallpad Slide 10 pattern - ZERO dead space!)
        draw = ImageDraw.Draw(base)
        rx1 = img_x + img_w + 18
        rx2 = x2 - 22
        rw = rx2 - rx1
        sy = img_y
        tile_h = 88
        for k, v in specs:
            draw.rounded_rectangle([rx1, sy, rx2, sy + tile_h], radius=11, fill=SUB_CARD, outline=BORDER_LIGHT)
            draw.text((rx1 + 14, sy + 13), k, font=get_font(11.2, 'bold'), fill=SAM_BLUE if b_theme == 'blue' else (SAM_TEAL if b_theme == 'teal' else (SAM_PURPLE if b_theme == 'purple' else SAM_AMBER)))
            draw_multiline(draw, rx1 + 14, sy + 36, v, get_font(10.2, 'regular'), TEXT_BODY, rw - 28, line_gap=4)
            sy += tile_h + 11

    draw_footer(draw, slide_num)
    save_slide(base, slide_num)

# =============================================================
# SLIDE 06: UI WIREFRAME 4종 (Zero Dead Space)
# =============================================================
def make_slide_06():
    wf = os.path.join(ASSETS_DIR, "wireframes")
    cards = [
        ("WIREFRAME 01", 'blue', "수주 · 견적 관리 테이블", os.path.join(wf, "wf_01_order.png"), "SAM — 수주 목록 Wireframe",
         [("상단 4대 KPI 요약", "당월 수주액·출하대기·생산대기 핵심 지표 상단 고정"),
          ("다중 필터링 & 검색", "상태 칩(수주확정/생산완료) + 통합 검색 바 배치"),
          ("로트·발주처·납기 그리드", "대량 수주 데이터의 우선순위 및 출고 예정일 즉각 판독")]),
        ("WIREFRAME 02", 'teal', "현장 맞춤형 1-Tap 작업자 UI", os.path.join(wf, "wf_02_worker.png"), "SAM — 작업자 화면 Wireframe",
         [("할일·작업중·긴급 4단 현황", "작업자 로그인 즉시 오늘 처리할 건수만 상단 요약"),
          ("우선순위 카드형 지시서", "1순위 긴급 배지·납기일·담당자·특이사항 한눈에 배치"),
          ("장갑 터치 대응 대형 CTA", "48px+ 전량완료·자재투입·이슈보고 원터치 액션")]),
        ("WIREFRAME 03", 'purple', "품질 검사 등록 폼", os.path.join(wf, "wf_03_qc.png"), "SAM — 검사 등록 Wireframe",
         [("IQC·PQC·FQC 단계 분기", "수입/중간/제품 검사 유형에 따른 동적 입력 폼 구성"),
          ("LOT NO 자동 품목 연동", "바코드 스캔 시 품목·수량 자동 매핑으로 휴먼 에러 차단"),
          ("검사 기준·규정 하단 테이블", "항목별 합격 기준·측정 방법을 화면 내 상시 참조")]),
        ("WIREFRAME 04", 'amber', "품질 검사 및 출하 판정", os.path.join(wf, "wf_04_ship.png"), "SAM — 출하 목록 Wireframe",
         [("출고불가 경고 배너 선노출", "검사 미완료·세금계산서 미발행 건 출고 차단 안내"),
          ("등급·출하가능·배차 배지", "A등급·출하가능/불가·직접배차 상태 컬러 코딩"),
          ("출고대기~배송완료 원스톱", "출하 지시부터 배차·배송 완료까지 단일 테이블 제어")]),
    ]
    build_2x2_showcase(
        6, "UI WIREFRAME",
        "UI Wireframe |", "제조 핵심 4대 업무 화면 구조 및 사용성 사전 검증",
        "수주부터 생산·품질 검사·출하까지 이어지는 제조 비즈니스 로직을 바탕으로 데이터 테이블·입력 폼·현장 작업 뷰의 기본 구조를 사전 검증했습니다.",
        ("WIREFRAME 4종", 'blue'), cards
    )

# =============================================================
# SLIDE 07: DESIGN SYSTEM (Wallpad Slide 07 Gold Standard!)
# =============================================================
def make_slide_07():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 7, "DESIGN SYSTEM · TOKEN ARCHITECTURE",
                "Design System |", "표준 토큰과 아토믹 컴포넌트로 구축한 엔터프라이즈 시스템",
                "Pretendard 타이포그래피·시맨틱 컬러·4px 그리드·WCAG AAA 고대비 토큰과 PC/태블릿/모바일 공용 4대 핵심 UI 컴포넌트",
                right_badge=("ATOMIC COMPONENT KIT", 'blue'))

    # --- TOP ROW: 3 Equal Foundation Cards (Wallpad Slide 07 Exact Rhythm) ---
    # 01 TYPOGRAPHY
    draw_card(draw, [100, 212, 650, 536], radius=18)
    bw_t1 = draw_pill(draw, left_x=126, cy=246, text="01 · TYPOGRAPHY", font=get_font(10, 'bold'), theme='dark', pad_x=11, height=24)
    draw.text((126 + bw_t1 + 12, 246), "Pretendard · LH 140%", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    draw.text((128, 274), "Token", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    draw.text((254, 274), "Size", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    draw.text((322, 274), "Weight", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    draw.text((406, 274), "Usage", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    draw.line([(126, 294), (624, 294)], fill=BORDER_LIGHT, width=1)

    typo_rows = [
        ("display/xl", "24px", "Bold", "당일 출하 · 전사 KPI 수치", 15, 'bold'),
        ("heading/lg", "20px", "Bold", "페이지 타이틀 · 모듈 헤더", 13.5, 'bold'),
        ("title/md", "16px", "SemiBold", "카드 타이틀 · 작업지시 번호", 12, 'semibold'),
        ("body/base", "14px", "Medium", "테이블 셀 · 입력 폼 기본 텍스트", 11, 'medium'),
        ("body/sm", "13px", "Regular", "보조 설명 · 공정 상태 메타", 10.5, 'regular'),
        ("caption/xs", "12px", "Medium", "배지 · LOT 코드 · 타임스탬프", 10, 'medium'),
    ]
    ty = 304
    for tok, sz, wt, use, fsz, fw in typo_rows:
        draw.text((128, ty + 14), tok, font=get_font(fsz, fw), fill=TEXT_MAIN, anchor='lm')
        draw.text((254, ty + 14), sz, font=get_font(10.5, 'semibold'), fill=SAM_BLUE, anchor='lm')
        draw.text((322, ty + 14), wt, font=get_font(10.5, 'medium'), fill=TEXT_BODY, anchor='lm')
        draw.text((406, ty + 14), use, font=get_font(10.2, 'regular'), fill=TEXT_SUB, anchor='lm')
        if ty < 480:
            draw.line([(126, ty + 34), (624, ty + 34)], fill=BORDER_SOFT, width=1)
        ty += 37

    # 02 COLOR & ICON GRID
    draw_card(draw, [676, 212, 1244, 536], radius=18)
    bw_t2 = draw_pill(draw, left_x=702, cy=246, text="02 · COLOR & ICON GRID", font=get_font(10, 'bold'), theme='dark', pad_x=11, height=24)
    draw.text((702 + bw_t2 + 12, 246), "시맨틱 컬러 10종 · 24dp Lucide", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    swatches = [
        ("brand/primary", "#0051FF", SAM_BLUE),
        ("brand/hover", "#2563EB", SAM_INDIGO),
        ("status/info", "#0284C7", SAM_CYAN),
        ("status/success", "#10B981", SAM_GREEN),
        ("status/warning", "#F59E0B", (245, 158, 11)),
        ("status/danger", "#EF4444", (239, 68, 68)),
        ("surface/dark", "#0F172A", DARK_CARD),
        ("surface/panel", "#1E293B", (30, 41, 59)),
        ("neutral/600", "#475569", TEXT_SUB),
        ("neutral/200", "#E2E8F0", BORDER_LIGHT),
    ]
    for i, (nm, hx, col) in enumerate(swatches):
        r, c = divmod(i, 5)
        sx = 702 + c * 104
        sy = 276 + r * 66
        draw.rounded_rectangle([sx, sy, sx + 92, sy + 30], radius=8, fill=col)
        draw.text((sx, sy + 35), nm, font=get_font(8.5, 'bold'), fill=TEXT_MAIN)
        draw.text((sx, sy + 49), hx, font=get_font(8.2, 'regular'), fill=TEXT_MUTE)

    # Bottom SAM S-Symbol + 24dp Icon Spec box
    draw.rounded_rectangle([702, 414, 1218, 514], radius=12, fill=SUB_CARD, outline=BORDER_LIGHT)
    # S squircle emblem
    draw.rounded_rectangle([722, 428, 794, 500], radius=18, fill=SAM_BLUE)
    draw.text((758, 464), "S", font=get_font(30, 'black'), fill=(255, 255, 255), anchor='mm')
    draw.text((814, 434), "SAM Squircle Emblem & 24×24dp Lucide Grid", font=get_font(11.5, 'bold'), fill=TEXT_MAIN)
    draw.text((814, 458), "•  WCAG 2.1 AAA 8.4:1 고대비 비율 준수 (야간 관제·공장 조명 대응)", font=get_font(10, 'regular'), fill=TEXT_SUB)
    draw.text((814, 480), "•  24×24dp · Stroke 2.0px 벡터 아이콘 13개 모듈 1:1 코드 동기화", font=get_font(10, 'regular'), fill=TEXT_SUB)

    # 03 LAYOUT & SPACING
    draw_card(draw, [1270, 212, 1820, 536], radius=18)
    bw_t3 = draw_pill(draw, left_x=1296, cy=246, text="03 · LAYOUT & SPACING", font=get_font(10, 'bold'), theme='dark', pad_x=11, height=24)
    draw.text((1296 + bw_t3 + 12, 246), "4px 그리드 · 래디어스 · 섀도우", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    draw.text((1296, 276), "SPACING · 4px Base Grid", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    sp_vals = [("4px", 10), ("8px", 18), ("16px", 30), ("24px", 44), ("32px", 56), ("48px", 72)]
    sx = 1296
    for lbl, bw in sp_vals:
        draw.rounded_rectangle([sx, 302, sx + bw, 314], radius=4, fill=SAM_BLUE if bw >= 30 else (100, 116, 139))
        draw.text((sx, 322), lbl, font=get_font(9.5, 'bold'), fill=TEXT_MAIN)
        sx += max(bw + 16, 68)

    draw.text((1296, 356), "BORDER RADIUS", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    rads = [("sm · 4px", 4), ("base · 8px", 8), ("lg · 12px", 12), ("xl · 16px", 16), ("full · 999", 20)]
    rx = 1296
    for lbl, r in rads:
        draw.rounded_rectangle([rx, 380, rx + 92, 424], radius=r, fill=SUB_CARD, outline=BORDER_LIGHT, width=1)
        draw.text((rx + 46, 402), lbl, font=get_font(9.5, 'bold'), fill=TEXT_BODY, anchor='mm')
        rx += 100

    draw.text((1296, 444), "TOUCH TARGET & THEME", font=get_font(9.5, 'bold'), fill=TEXT_MUTE)
    draw.rounded_rectangle([1296, 468, 1540, 514], radius=10, fill=(239, 246, 255), outline=(191, 219, 254))
    draw.text((1418, 491), "방진 장갑 대응 48px+ CTA", font=get_font(10.5, 'bold'), fill=SAM_BLUE, anchor='mm')
    draw.rounded_rectangle([1554, 468, 1794, 514], radius=10, fill=DARK_CARD)
    draw.text((1674, 491), "Dark / Light 1-Tap Switch", font=get_font(10.5, 'bold'), fill=SAM_SKY, anchor='mm')

    # --- BOTTOM ROW: 04 SAM UI COMPONENT LIBRARY (4 Sub-panels incl. Dark Mode!) ---
    draw_card(draw, [100, 560, 1820, 962], radius=18)
    bw_c4 = draw_pill(draw, left_x=126, cy=594, text="04 · SAM UI COMPONENT LIBRARY", font=get_font(10.5, 'bold'), theme='blue', solid=True, pad_x=12, height=25)
    draw.text((126 + bw_c4 + 14, 594), "13개 제조 모듈 전 화면에 표준 적용된 4대 핵심 컴포넌트 (버튼·배지·텔레메트리·다크 관제 토스트)", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Panel A: Action CTAs & Filter Chips
    draw.rounded_rectangle([126, 624, 530, 938], radius=14, fill=SUB_CARD, outline=BORDER_LIGHT)
    draw.text((146, 642), "A. Action CTAs · Filter Tabs", font=get_font(12, 'bold'), fill=TEXT_MAIN)
    draw.rounded_rectangle([146, 678, 326, 722], radius=10, fill=SAM_BLUE)
    draw.text((236, 700), "공정 시작 (Primary)", font=get_font(11, 'bold'), fill=(255, 255, 255), anchor='mm')
    draw.rounded_rectangle([338, 678, 510, 722], radius=10, fill=CARD_LIGHT, outline=SAM_BLUE, width=2)
    draw.text((424, 700), "일정 재조정", font=get_font(11, 'bold'), fill=SAM_BLUE, anchor='mm')

    draw.rounded_rectangle([146, 734, 326, 778], radius=10, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw.text((236, 756), "엑셀 내보내기", font=get_font(11, 'bold'), fill=TEXT_BODY, anchor='mm')
    draw.rounded_rectangle([338, 734, 510, 778], radius=10, fill=SAM_RED)
    draw.text((424, 756), "비상 정지 (Stop)", font=get_font(11, 'bold'), fill=(255, 255, 255), anchor='mm')

    draw.text((146, 800), "Process Stage Filter Tabs", font=get_font(10, 'medium'), fill=TEXT_SUB)
    fx = 146
    for i, ft in enumerate(["전체", "SMT 실장", "조립 #1", "검사 대기", "출하"]):
        fw = draw_pill(draw, left_x=fx, cy=836, text=ft, font=get_font(9.5, 'bold'), theme='blue' if i == 0 else 'gray', solid=(i == 0), pad_x=11, height=26)
        fx += fw + 7

    # LOT Search input
    draw.rounded_rectangle([146, 868, 510, 916], radius=10, fill=CARD_LIGHT, outline=SAM_BLUE, width=1)
    draw.text((162, 892), "LOT-2026-X889  ·  품목/작업지시 검색", font=get_font(10.5, 'medium'), fill=TEXT_MAIN, anchor='lm')
    draw_pill(draw, left_x=434, cy=892, text="SCAN", font=get_font(9, 'bold'), theme='blue', pad_x=10, height=22)

    # Panel B: Status Badges · Toggles · Progress
    draw.rounded_rectangle([548, 624, 952, 938], radius=14, fill=SUB_CARD, outline=BORDER_LIGHT)
    draw.text((568, 642), "B. Status Badges · Toggles · Progress", font=get_font(12, 'bold'), fill=TEXT_MAIN)
    badges = [("설비 정상 가동", 'green'), ("공정 대기중", 'amber'), ("비상 알람 정지", 'red'), ("품질 검사 진행", 'blue'), ("ERP 실시간 연동", 'cyan'), ("Multi-Tenant", 'purple')]
    for i, (bt, bth) in enumerate(badges):
        r, c = divmod(i, 2)
        draw_pill(draw, left_x=568 + c * 184, cy=692 + r * 36, text=bt, font=get_font(10, 'bold'), theme=bth, pad_x=12, height=26)

    draw.text((568, 800), "Control Switches", font=get_font(10, 'medium'), fill=TEXT_SUB)
    # Toggle ON / OFF
    draw.rounded_rectangle([568, 822, 620, 848], radius=13, fill=SAM_BLUE)
    draw.ellipse([596, 825, 617, 845], fill=(255, 255, 255))
    draw.text((630, 835), "자동 알림 ON", font=get_font(10.5, 'semibold'), fill=TEXT_MAIN, anchor='lm')

    draw.rounded_rectangle([754, 822, 806, 848], radius=13, fill=(203, 213, 225))
    draw.ellipse([757, 825, 778, 845], fill=(255, 255, 255))
    draw.text((816, 835), "라인 잠금 OFF", font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    draw.text((568, 868), "공정 달성률 (OEE Target 92%)", font=get_font(10, 'medium'), fill=TEXT_SUB)
    draw.rounded_rectangle([568, 892, 888, 908], radius=8, fill=(226, 232, 240))
    draw.rounded_rectangle([568, 892, 850, 908], radius=8, fill=SAM_BLUE)
    draw.text((934, 900), "88%", font=get_font(11.5, 'black'), fill=SAM_BLUE, anchor='rm')

    # Panel C: KPI Telemetry Widget
    draw.rounded_rectangle([970, 624, 1374, 938], radius=14, fill=SUB_CARD, outline=BORDER_LIGHT)
    draw.text((990, 642), "C. KPI Telemetry · Quality Card", font=get_font(12, 'bold'), fill=TEXT_MAIN)

    draw.rounded_rectangle([990, 676, 1354, 796], radius=12, fill=CARD_LIGHT, outline=BORDER_LIGHT)
    draw.text((1010, 692), "실시간 생산 OEE 종합 효율", font=get_font(10.5, 'medium'), fill=TEXT_SUB)
    draw_pill(draw, left_x=1274, cy=700, text="LIVE OP", font=get_font(9, 'bold'), theme='green', pad_x=10, height=20)
    draw.text((1010, 722), "94.8%", font=get_font(22, 'black'), fill=TEXT_MAIN)
    draw.text((1128, 734), "목표 92% (+2.8%p)", font=get_font(10.5, 'bold'), fill=SAM_TEAL)
    draw.text((1010, 766), "시간가동률 98.2%  ·  양품률 99.4%  ·  성능 97.1%", font=get_font(9.8, 'regular'), fill=TEXT_SUB)

    draw.rounded_rectangle([990, 812, 1354, 916], radius=12, fill=(236, 253, 245), outline=(167, 243, 208))
    draw.text((1010, 828), "BOM 자동 검증 상태", font=get_font(10.5, 'bold'), fill=(5, 150, 105))
    draw.text((1010, 856), "✓  표준 자재 출고 승인 완료 (LOT-250812)", font=get_font(11, 'bold'), fill=TEXT_MAIN)
    draw.text((1010, 882), "원자재 12종 선입선출 매핑 · 결품 0건", font=get_font(10, 'regular'), fill=TEXT_BODY)

    # Panel D: Dark Control Mode System Bar & Toasts (Wallpad Slide 07 Dark Contrast Panel!)
    draw.rounded_rectangle([1392, 624, 1794, 938], radius=14, fill=DARK_CARD)
    draw.text((1412, 642), "D. Dark Control Mode · Alerts", font=get_font(12, 'bold'), fill=(248, 250, 252))
    draw.text((1412, 672), "Executive Dark Toast Notification", font=get_font(9.8, 'medium'), fill=TEXT_MUTE)

    draw.rounded_rectangle([1412, 696, 1774, 764], radius=12, fill=DARK_PANEL, outline=DARK_BORDER)
    draw.ellipse([1428, 723, 1442, 737], fill=SAM_GREEN)
    draw.text((1454, 712), "작업지시 #WO-042 현장 배포 완료", font=get_font(11, 'bold'), fill=(255, 255, 255))
    draw.text((1454, 736), "대표이사 모바일 알림 · ERP 재고 즉시 동기화", font=get_font(9.5, 'regular'), fill=TEXT_MUTE)
    draw_pill(draw, left_x=1706, cy=730, text="확인", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=12, height=24)

    draw.text((1412, 782), "Emergency Line Alert Bar (#E11D48)", font=get_font(9.8, 'medium'), fill=TEXT_MUTE)
    draw.rounded_rectangle([1412, 806, 1774, 854], radius=10, fill=SAM_RED)
    draw.text((1430, 830), "!  라인 #03 설비 이상 정지 — 긴급 승인 대기", font=get_font(10.8, 'bold'), fill=(255, 255, 255), anchor='lm')

    # Dark status pills
    px = 1412
    for dt, dth in [("OEE 94.8%", 'green'), ("NET LIVE", 'blue'), ("CAPA 0", 'teal'), ("ALERT 1", 'red')]:
        pw = draw_pill(draw, left_x=px, cy=896, text=dt, font=get_font(9.5, 'bold'), theme=dth, solid=True, pad_x=11, height=26)
        px += pw + 8

    draw_footer(draw, 7)
    save_slide(base, 7)

# =============================================================
# SLIDE 08: CODE GOVERNANCE & CUSTOM WIDGET BUILDER
# =============================================================
def make_slide_08():
    sc = os.path.join(ASSETS_DIR, "showcase")
    cards = [
        ("UX POLICY", 'blue', "4대 공통 템플릿 UX 정책", os.path.join(sc, "ds_policy.png"), "SAM — 공통 UX 정책 가이드",
         [("4대 표준 템플릿", "CommonList / Form / Edit / Detail 패턴을 13개 모듈에 일관 적용"),
          ("헤더·버튼 위치 고정", "페이지 상단 타이틀·필터·CTA 좌표를 표준화해 학습 곡선 최소화"),
          ("개발·기획 공용 문서화", "앱 내부에 UX 정책을 내장해 신규 모듈 추가 시 100% 일관성 유지")]),
        ("DESIGN SYSTEM", 'cyan', "앱 내장 디자인시스템 관리", os.path.join(sc, "ds_colors.png"), "SAM — 디자인시스템 관리",
         [("실시간 토큰 거버넌스", "Primary·Secondary·Semantic 컬러와 타이포 토큰을 시스템 내 관리"),
          ("컴포넌트 추출·스타일 테스트", "실동작 UI 컴포넌트를 즉시 미리보기하고 코드 스니펫 추출 지원"),
          ("디자인-코드 1:1 동기화", "Figma 토큰 변경과 프론트엔드 CSS 변수 간 불일치 원천 차단")]),
        ("WIDGET BUILDER", 'purple', "맞춤형 대시보드 위젯 추가", os.path.join(sc, "widget_add.png"), "SAM — 대시보드 위젯 추가",
         [("직무별 원클릭 조합", "매출·생산·품질·인사·결재 카테고리별 필요 위젯만 자유롭게 추가"),
          ("너비·순서 커스텀", "위젯 배치 순서 및 1/2·전체 너비 구성을 드래그·클릭으로 즉시 편집"),
          ("역할별 맞춤 보드 저장", "대표이사·공장장·담당자 각자의 의사결정 보드를 개별 저장")]),
        ("GRID SCALE", 'teal', "위젯 높이 배수(1x~6x) 제어", os.path.join(sc, "widget_height.png"), "SAM — 위젯 높이 설정",
         [("1x 기준 단위 슬라이더", "1x 기준 높이(20~200px) 조절 시 2x~6x 배수 그리드 자동 산출"),
          ("해상도별 밀도 최적화", "관제 대형 모니터부터 노트북·태블릿까지 정보 밀도 유연 대응"),
          ("원클릭 초기화·즉시 반영", "기본값(120px) 원클릭 복원 및 저장 즉시 대시보드 레이아웃 갱신")]),
    ]
    build_2x2_showcase(
        8, "CODE-BASED DESIGN SYSTEM",
        "Design Governance |", "코드 기반 내장형 거버넌스와 커스텀 위젯 빌더",
        "4대 공통 템플릿 UX 정책과 실시간 컬러·컴포넌트 관리 도구를 시스템 내부에 직접 구축하고, 사용자 맞춤형 위젯 높이(1x~6x) 제어를 지원합니다.",
        ("CODE GOVERNANCE", 'blue'), cards
    )

# =============================================================
# REUSABLE DARK-CONTROL FEATURE SPOTLIGHT (Slides 09 & 10)
# Clean #F8FAFC Light Canvas + Dramatic Obsidian Dark Browser
# =============================================================
def build_spotlight_slide(slide_num, cat, title_dark, title_accent, subtitle, right_badge,
                          left_pill, left_theme, left_title, left_sub, features,
                          img_path, browser_title):
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, slide_num, cat, title_dark, title_accent, subtitle, right_badge=right_badge)

    # Left Feature Column Card (100..596)
    draw_card(draw, [100, 212, 596, 962], radius=18)
    draw_pill(draw, left_x=126, cy=248, text=left_pill, font=get_font(10, 'bold'), theme=left_theme, solid=True, pad_x=12, height=25)
    draw.text((126, 276), left_title, font=get_font(18, 'bold'), fill=TEXT_MAIN)
    draw_multiline(draw, 126, 314, left_sub, get_font(11.2, 'regular'), TEXT_SUB, 444, line_gap=5)
    draw.line([(126, 372), (570, 372)], fill=BORDER_LIGHT, width=1)

    fy = 392
    accent_col = SAM_BLUE if left_theme == 'blue' else SAM_TEAL
    for idx, (ft, fd) in enumerate(features):
        draw.rounded_rectangle([126, fy, 570, fy + 126], radius=13, fill=SUB_CARD, outline=BORDER_LIGHT)
        draw.rounded_rectangle([126, fy + 16, 132, fy + 110], radius=3, fill=accent_col)
        draw.text((148, fy + 16), f"0{idx + 1}", font=get_font(10, 'bold'), fill=TEXT_MUTE)
        draw.text((178, fy + 14), ft, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        draw_multiline(draw, 148, fy + 46, fd, get_font(10.8, 'regular'), TEXT_BODY, 404, line_gap=5)
        fy += 139

    # Right Obsidian Dark Showcase Frame (624..1820)
    # Dark outer showcase container for premium contrast
    draw.rounded_rectangle([624, 212, 1820, 962], radius=20, fill=DARK_CARD, outline=DARK_BORDER, width=1)
    # Subtle ambient cobalt glow inside dark panel
    draw.text((654, 240), "DARK CONTROL MODE  ·  LIVE PRODUCTION SCREEN", font=get_font(10, 'bold'), fill=SAM_SKY)
    draw_pill(draw, left_x=1636, cy=246, text="WCAG AAA 8.4:1", font=get_font(9.5, 'bold'), theme='sky_dark', pad_x=11, height=22)

    paste_browser_frame(base, img_path, 652, 274, 1140, 660, title=browser_title, dark_chrome=True, radius=14, fit='cover')

    draw = ImageDraw.Draw(base)
    draw_footer(draw, slide_num)
    save_slide(base, slide_num)

# =============================================================
# SLIDE 09: PRODUCTION SCHEDULER (Clean Light Canvas + Dark Frame)
# =============================================================
def make_slide_09():
    build_spotlight_slide(
        9, "CORE FUNCTION · SCHEDULER",
        "Production Scheduler |", "권한 기반 동적 UI & 인텔리전트 공정 스케줄러",
        "접속 권한별 메뉴 자동 필터링(RBAC)과 수주 납기·설비 부하 기반 간트차트 실시간 호기별 배포를 구현했습니다.",
        ("DARK CONTROL MODE", 'dark'),
        "RBAC & 공정 혁신", 'blue',
        "직무별 맞춤 뷰 & 작업 지시",
        "대표는 전사 인사·손익·공정을 한눈에 총괄 관제하고, 각 현장 담당자에게는 권한에 최적화된 업무 화면만 제공합니다.",
        [("권한별(RBAC) 동적 사이드바", "대표 로그인 시 13개 전 모듈 활성화, 현장 작업자는 불필요한 메뉴를 차단하고 실적·비가동 화면만 자동 공급"),
         ("스마트 간트차트 일정 조정", "라인별 가동 현황과 잔여 케파를 시각화하여 마우스 드래그 앤 드롭으로 작업 순서를 즉시 재배치"),
         ("자재 부족 사전 알림 (MRP)", "작업 지시 발행 전 필요한 원자재의 재고 유무를 자동 검증해 결품으로 인한 라인 정지 사전 예방"),
         ("멀티 디바이스 원격 즉각 대처", "대표는 출장·퇴근 중에도 모바일·태블릿으로 긴급 비가동 및 결재 요청을 실시간 확인하고 원클릭 승인")],
        os.path.join(MOCKUPS_DIR, "screen_03_production_dark.png"),
        "CodeBridgeX SAM MES — 생산관리 & 작업지시 현황 (Dark Control Mode)"
    )

# =============================================================
# SLIDE 10: QC & LOT TRACEABILITY (Clean Light Canvas + Dark Frame)
# =============================================================
def make_slide_10():
    build_spotlight_slide(
        10, "CORE FUNCTION · QUALITY & LOT",
        "Quality & Traceability |", "원자재 입고부터 납품까지 100% 추적 가능한 무결점 품질 체계",
        "SPC 관리도, 공정별 AQL 검사, 부적합품 시정조치(CAPA) 및 원터치 LOT 역추적 뷰어를 단일 화면에 통합했습니다.",
        ("QUALITY GATE · SPC", 'teal'),
        "품질 경영 핵심 기능", 'teal',
        "품질 검사 & LOT 추적",
        "수입 검사, 공정 검사, 출하 검사를 일원화하여 불량률을 42% 감소시키고, 클레임 발생 시 1초 만에 전체 이력을 역추적합니다.",
        [("3단계 품질 게이트 (수입·공정·출하)", "검사 기준서(Inspection Standard) 마스터 기반 공정별 자동 합부 판정 및 측정 데이터 실시간 기록"),
         ("실시간 SPC 통계 관리도", "X-bar R 관리도 및 공정 능력 지수(Cpk) 실시간 분석으로 이상 징후 발생 전 사전 경보 발령"),
         ("N단 LOT Full-Traceability", "완제품 시리얼 번호 조회 시 사용된 원자재 LOT, 담당 작업자, 가동 설비, 검사 성적서를 1-Tap 조회"),
         ("부적합품 CAPA 시정 조치", "불량 발생 즉시 원인 분석 모달 구동 및 폐기/재작업 결재 라인 자동 연동으로 불량 유출 원천 차단")],
        os.path.join(MOCKUPS_DIR, "screen_04_quality_dark.png"),
        "CodeBridgeX SAM MES — 품질관리 & 수입/공정 검사 현황 (Dark Control Mode)"
    )

# =============================================================
# SLIDE 11: MULTI-DEVICE PRODUCTION UI (Dark PC + Light Tablet + Dark Mobile)
# =============================================================
def make_slide_11():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 11, "MULTI-DEVICE PRODUCTION UI",
                "Role-Based Multi-Device |", "역할별 맞춤 화면 · 다크/라이트 멀티 테마 · 3대 실물 구현",
                "대표이사(다크 PC·모바일)부터 현장 작업자(고명도 라이트 태블릿)까지 로그인 역할과 환경에 따라 화면·테마가 자동 최적화됩니다.",
                right_badge=("3-DEVICE DUAL THEME", 'dark'))

    # Col 1 (Left: 100..652): 2 Stacked Dark Desktop Screens
    draw_card(draw, [100, 212, 652, 578], radius=18, fill=DARK_CARD, outline=DARK_BORDER)
    bw1 = draw_pill(draw, left_x=122, cy=242, text="DESKTOP · DARK", font=get_font(9.5, 'bold'), theme='sky_dark', pad_x=10, height=22)
    draw.text((122 + bw1 + 10, 242), "01. 대표이사 PC · 전사 MES+ERP 대시보드", font=get_font(12, 'bold'), fill=(248, 250, 252), anchor='lm')
    paste_browser_frame(base, os.path.join(MOCKUPS_DIR, "render_desktop_dashboard_dark.png"),
                        122, 264, 508, 294, title="SAM — Executive Dashboard", dark_chrome=True, radius=11, fit='cover')

    draw = ImageDraw.Draw(base)
    draw_card(draw, [100, 598, 652, 962], radius=18, fill=DARK_CARD, outline=DARK_BORDER)
    bw2 = draw_pill(draw, left_x=122, cy=628, text="DESKTOP · DARK", font=get_font(9.5, 'bold'), theme='sky_dark', pad_x=10, height=22)
    draw.text((122 + bw2 + 10, 628), "02. 관리자 PC · 생산 공정 & 작업지시", font=get_font(12, 'bold'), fill=(248, 250, 252), anchor='lm')
    paste_browser_frame(base, os.path.join(MOCKUPS_DIR, "screen_03_production_dark.png"),
                        122, 650, 508, 292, title="SAM — Production Control", dark_chrome=True, radius=11, fit='cover')

    # Col 2 (Center: 676..1396): Bright Light 10" Field Worker Tablet + 3 Feature Cards
    draw = ImageDraw.Draw(base)
    draw_card(draw, [676, 212, 1396, 962], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT)
    bw3 = draw_pill(draw, left_x=702, cy=244, text="WORKER · LIGHT", font=get_font(9.5, 'bold'), theme='teal', solid=True, pad_x=11, height=24)
    draw.text((702 + bw3 + 12, 244), "03. 현장 작업자 10\" 태블릿 (고명도 라이트 모드)", font=get_font(13.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.text((702, 272), "작업자 로그인 시 경영/ERP 사이드바를 자동 숨기고 대형 카드형 작업 목록만 노출", font=get_font(10.8, 'regular'), fill=TEXT_SUB)

    paste_tablet_bezel(base, os.path.join(MOCKUPS_DIR, "render_tablet_worker_light.jpg"),
                       702, 304, 668, 446, bezel=13, radius=22)

    draw = ImageDraw.Draw(base)
    w_feats = [
        ("작업자 전용 경량 UI", "경영/ERP 메뉴 자동 숨김 · 작업완료·이슈보고 필수 액션만 배치"),
        ("다크·라이트 멀티 테마", "관제실 야간 다크모드와 밝은 공장 현장 라이트모드 1-Tap 전환"),
        ("현장 실적 → 대표 즉시 동기화", "방진 장갑 대응 대형 CTA 완료 시 전사 대시보드·모바일 실시간 반영"),
    ]
    fw_card = 214
    for i, (wt, wd) in enumerate(w_feats):
        wx = 702 + i * (fw_card + 13)
        draw.rounded_rectangle([wx, 772, wx + fw_card, 938], radius=12, fill=SUB_CARD, outline=BORDER_LIGHT)
        draw.ellipse([wx + 14, 790, wx + 22, 798], fill=SAM_TEAL)
        draw.text((wx + 30, 784), wt, font=get_font(10.8, 'bold'), fill=TEXT_MAIN)
        draw_multiline(draw, wx + 14, 814, wd, get_font(9.8, 'regular'), TEXT_BODY, fw_card - 28, line_gap=5)

    # Col 3 (Right: 1420..1820): Dark Executive Mobile + 3 Alert Pills
    draw_card(draw, [1420, 212, 1820, 962], radius=18, fill=DARK_CARD, outline=DARK_BORDER)
    bw4 = draw_pill(draw, left_x=1444, cy=244, text="MOBILE · DARK", font=get_font(9.5, 'bold'), theme='purple', solid=True, pad_x=10, height=24)
    draw.text((1444 + bw4 + 10, 244), "04. 대표이사 모바일", font=get_font(13, 'bold'), fill=(248, 250, 252), anchor='lm')
    draw.text((1444, 272), "어디서든 주요 이슈 알림 보고 & 즉시 의사결정", font=get_font(10.5, 'regular'), fill=TEXT_MUTE)

    paste_phone_bezel(base, os.path.join(MOCKUPS_DIR, "render_mobile_dashboard_dark.png"),
                      1495, 304, 250, 446, bezel=9, radius=30)

    draw = ImageDraw.Draw(base)
    m_feats = [
        ("실시간 주요 이슈 알림", "설비 이상·납기 지연·긴급 결재 즉시 푸시", SAM_GREEN),
        ("모바일 즉시 의사결정", "외근 중에도 공정·매출 확인 후 원터치 승인", SAM_SKY),
        ("개별 프로그램 불필요", "단일 앱에서 전사 관제 및 현장 실적 완결", SAM_PURPLE),
    ]
    my = 772
    for mt, md, mc in m_feats:
        draw.rounded_rectangle([1444, my, 1796, my + 50], radius=10, fill=DARK_PANEL, outline=DARK_BORDER)
        draw.ellipse([1458, my + 21, 1466, my + 29], fill=mc)
        draw.text((1476, my + 10), mt, font=get_font(10.5, 'bold'), fill=(248, 250, 252))
        draw.text((1476, my + 29), md, font=get_font(9.5, 'regular'), fill=TEXT_MUTE)
        my += 58

    draw_footer(draw, 11)
    save_slide(base, 11)

# =============================================================
# SLIDE 12: ROLE-BASED 4 DASHBOARDS (Zero Dead Space)
# =============================================================
def make_slide_12():
    sc = os.path.join(ASSETS_DIR, "showcase")
    cards = [
        ("CEO VIEW", 'blue', "대표이사 전사 대시보드", os.path.join(sc, "role_ceo.png"), "SAM — 대표이사 전사 대시보드",
         [("당일 매출·순손익·미수금", "전사 경영 핵심 4대 KPI를 대시보드 최상단에 실시간 집계"),
          ("6단계 전 프로세스 관제", "견적→수주→생산→검사→출고→완료 진행 건수 한눈에 파악"),
          ("거래처별 진행률 프로그레스", "주요 납품처별 공정 달성률과 지연 경고를 즉시 식별")]),
        ("SALES VIEW", 'cyan', "판매 담당자 대시보드", os.path.join(sc, "role_sales.png"), "SAM — 판매 담당자 대시보드",
         [("월간 목표 대비 달성률", "매출 목표 대비 현재 실적(85%)을 직관적 게이지로 시각화"),
          ("승인대기 견적 12건 추적", "미승인 견적·수주 요청을 우선순위별로 상단 고정 노출"),
          ("판매·출고 전용 간소화 메뉴", "불필요한 설비·품질 메뉴를 숨기고 영업 집중도 극대화")]),
        ("PRODUCTION", 'purple', "생산 관리자 현황판", os.path.join(sc, "role_prod.png"), "SAM — 생산 현황판",
         [("공장별 멀티 탭 전환", "스크린·슬랫·절곡·재고 공장별 현황을 1-Tap으로 즉시 전환"),
          ("긴급(7건)·지연(5건) 경고", "납기 임박·지연 작업을 레드 배지로 강조해 병목 즉각 대응"),
          ("작업자별 부하 분산 배정", "작업자별 진행/완료 건수를 비교해 작업지시 균등 배정")]),
        ("QC VIEW", 'teal', "품질 담당자 대시보드", os.path.join(sc, "role_qc.png"), "SAM — 품질 담당자 대시보드",
         [("오늘 검사·합격률 4대 KPI", "대기·진행·완료·합격률(75.0%) 현황을 실시간 요약"),
          ("IQC·PQC·FQC 유형별 분리", "수입·공정·최종 검사 건수를 단계별로 명확히 구분 관리"),
          ("검사 대기 품목 즉시 착수", "대기 리스트에서 원클릭으로 검사 등록 화면 진입 지원")]),
    ]
    build_2x2_showcase(
        12, "ROLE-BASED DASHBOARDS",
        "Role Dashboards |", "대표이사·판매·생산·품질, 4대 직무별 실시간 맞춤 대시보드",
        "대표이사·판매·생산관리·품질 담당자 각 직무의 핵심 의사결정 지표와 우선 과업만 선별 노출해 업무 몰입도를 극대화했습니다.",
        ("4-ROLE DASHBOARDS", 'blue'), cards
    )

# =============================================================
# SLIDE 13: QUOTATION, BOM & DOCUMENT AUTOMATION (Zero Dead Space)
# =============================================================
def make_slide_13():
    sc = os.path.join(ASSETS_DIR, "showcase")
    cards = [
        ("SIMULATION", 'blue', "실시간 견적 시뮬레이션", os.path.join(sc, "auto_quote.png"), "SAM — 견적 시뮬레이션",
         [("실시간 단가·마진율 산출", "모델·오픈사이즈·제작치수 입력 즉시 예상 단가·마진 계산"),
          ("우측 견적 금액 라이브 패널", "할인액·부가세·총 합계금액을 스크롤 고정 패널에서 상시 확인"),
          ("견적 저장·PDF·발송 원클릭", "시뮬레이션 완료 즉시 공식 견적서 발행 및 고객 발송 연계")]),
        ("AUTO BOM", 'teal', "부품구성표(BOM) 자동 산출", os.path.join(sc, "auto_bom.png"), "SAM — BOM 자동 산출",
         [("규격 기반 공식 자동화", "WD+140 / HO+350 제작 공식으로 원단·가이드레일·모터 자동 산출"),
          ("품목별 산출수량·금액 연동", "규격 변경 시 하위 자재 소요량과 원가가 실시간 자동 재계산"),
          ("수기 계산 오류 원천 차단", "엑셀 수식 파손 및 자재 누락으로 인한 원가 손실 제로화")]),
        ("ONE-CLICK DOC", 'purple', "계약서·발주서 원클릭 발행", os.path.join(sc, "auto_doc.png"), "SAM — 발주서 원클릭 발행",
         [("멀티 채널 즉시 발송", "PDF·이메일·팩스·카카오톡·인쇄 5대 채널 원클릭 전송 지원"),
          ("로트번호·결재란 자동 매핑", "수주·견적 데이터를 바탕으로 작성·검토·승인 결재란 자동 생성"),
          ("문서 작성 공수 90% 절감", "반복적인 문서 복사·수정 없이 검증된 DB 값으로 공식 서류 발급")]),
        ("TEMPLATE", 'amber', "수입검사 템플릿·결재라인 편집", os.path.join(sc, "auto_tpl.png"), "SAM — 문서 템플릿 편집",
         [("발주처 맞춤 서식 편집", "고객사 톤앤매너에 맞춰 성적서 양식·기본 정보 필드 자유 구성"),
          ("작성·검토·승인 결재라인", "부서·직급별 전자결재 단계를 드래그·추가로 유연하게 커스터마이징"),
          ("고객사별 품질 성적서 대응", "대기업·건설사 발주처의 상이한 납품 성적서 규격 100% 대응")]),
    ]
    build_2x2_showcase(
        13, "BOM & DOCUMENT AUTOMATION",
        "Auto BOM & Docs |", "견적·BOM 단가 산출부터 계약·발주·결재 문서 원클릭 자동화",
        "수작업 엑셀 견적과 문서 발행 공정을 시스템 내부로 통합해, 규격 입력만으로 BOM·단가 산출부터 PDF·팩스·카카오톡 발송까지 원스톱 처리합니다.",
        ("WORKFLOW AUTOMATION", 'blue'), cards
    )

# =============================================================
# SLIDE 14: OUTCOMES & STAR RETROSPECTIVE (Wallpad Slide 15 Gold Standard!)
# =============================================================
def make_slide_14():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, 14, "OUTCOMES & RETROSPECTIVE",
                "Outcomes & Retrospective |", "24시간 수기 집계에서 1초 실시간 관제로 완성한 프로덕트 가치",
                "제조 현장 파일럿 도입 전후 4대 정량 지표와 GenAI 설계 파이프라인·역할별 멀티 디바이스 아키텍처 핵심 회고",
                right_badge=("PROJECT OUTCOMES", 'blue'))

    # --- TOP: 4 Crisp KPI Cards (Wallpad Slide 15 Exact Rhythm) ---
    kpis = [
        ("REAL-TIME SYNC", SAM_BLUE, "1초", "수기 집계 24시간 → 99.9% 단축"),
        ("DEFECT REDUCTION", SAM_TEAL, "-42%", "공정 불량률 3.8% → 1.2% 개선"),
        ("ON-TIME DELIVERY", SAM_PURPLE, "98.7%", "납기 준수율 +14.5%p 향상"),
        ("AI WORKFLOW & UX", SAM_AMBER, "-50%", "GenAI 설계 공수 50% · 교육 2일 단축"),
    ]
    kw = 412
    kgap = 24
    for i, (lbl, col, val, sub) in enumerate(kpis):
        x1 = 100 + i * (kw + kgap)
        x2 = x1 + kw
        draw_card(draw, [x1, 212, x2, 348], radius=18)
        draw.rounded_rectangle([x1 + 26, 238, x1 + 54, 244], radius=3, fill=col)
        draw.text((x1 + 64, 241), lbl, font=get_font(10.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((x1 + 26, 260), val, font=get_font(30, 'black'), fill=TEXT_MAIN)
        draw.text((x1 + 26, 314), sub, font=get_font(10.8, 'medium'), fill=TEXT_SUB)

    # --- MIDDLE: Before (White) -> After (Dramatic Obsidian Dark!) ---
    # Before Card (Left: 100..932)
    draw_card(draw, [100, 372, 932, 628], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT)
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · LEGACY EXCEL & SI", font=get_font(10, 'bold'), theme='gray', pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "종이 전표·엑셀 파편화·설비 비가동 지연", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    before_rows = [
        ("실적 집계", "익일 오전 엑셀 수기 취합 (평균 24시간 이상 정산 지연)"),
        ("품질 · 추적", "공정 불량률 3.8% · 원자재 LOT 역추적 및 원인 파악 3일 소요"),
        ("이상 대처", "설비 정지 시 유선·구두 보고 의존 (대표/공장장 인지 45분 지연)"),
    ]
    ry = 446
    for k, v in before_rows:
        draw.line([(128, ry), (904, ry)], fill=BORDER_SOFT, width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((246, ry + 26), v, font=get_font(11.5, 'regular'), fill=TEXT_BODY, anchor='lm')
        ry += 54

    # Center Arrow Badge
    draw.ellipse([936, 478, 984, 526], fill=SAM_BLUE)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(255, 255, 255), anchor='mm')

    # After Card (Right: 988..1820 — Dramatic Obsidian Dark #0F172A!)
    draw_card(draw, [988, 372, 1820, 628], radius=18, fill=DARK_CARD, outline=DARK_BORDER)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · SAM MES & ERP SAAS", font=get_font(10, 'bold'), theme='blue', solid=True, pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "1초 단일 파이프라인 & 역할별 3-Device 관제", font=get_font(14.5, 'bold'), fill=(255, 255, 255), anchor='lm')

    after_rows = [
        ("실적 집계", "현장 1-Tap 터치 즉시 전사 ERP·대시보드 1초 실시간 동기화"),
        ("품질 · 추적", "3단계 품질 게이트 & N단 LOT 역추적으로 불량률 1.2% 대폭 개선"),
        ("이상 대처", "대표이사 모바일·태블릿 텔레메트리 관제로 비가동 0.1초 인지·승인"),
    ]
    ry = 446
    for k, v in after_rows:
        draw.line([(1016, ry), (1792, ry)], fill=(30, 41, 59), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=SAM_SKY, anchor='lm')
        draw.text((1134, ry + 26), v, font=get_font(11.5, 'semibold'), fill=(241, 245, 249), anchor='lm')
        ry += 54

    # --- BOTTOM: Unified 4-Column STAR Retrospective Card ---
    draw_card(draw, [100, 652, 1820, 962], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'), theme='dark', solid=True, pad_x=12, height=24)
    draw.text((128 + bw_s + 12, 688), "복잡한 제조 도메인을 역할별 UX와 코드 기반 디자인 시스템으로 풀어낸 핵심 회고", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=BORDER_SOFT, width=1)

    stars = [
        ("01 · SITUATION", SAM_RED, "엑셀 파편화와 레거시 SI 장벽",
         "중소 제조 현장은 부서별 엑셀 수작업으로 24시간 정산 지연이 반복되고 있었으며, 복잡한 기존 SI 화면 탓에 현장 작업자의 오조작과 시스템 기피가 심각했습니다."),
        ("02 · TASK", SAM_BLUE, "역할별 통합 SaaS & 3-Device 표준화",
         "CEO·관리자·작업자 3계층 권한(RBAC)을 분리하고, 견적~출하 End-to-End 워크플로우와 PC 다크·현장 10인치 라이트·모바일 멀티 테마를 단일 시스템으로 설계해야 했습니다."),
        ("03 · ACTION", SAM_TEAL, "4대 공통 템플릿 & GenAI 파이프라인",
         "13개 모듈에 CommonList/Form/Edit/Detail 4대 정책과 1x~6x 위젯 빌더를 내장하고, 방진 장갑용 48px+ 터치 UI와 GenAI 프로토타이핑 파이프라인을 직접 구축했습니다."),
        ("04 · RESULT", SAM_PURPLE, "공수 50% 단축 & 상용 배포 완수",
         "화면 설계 공수를 50% 단축하며 13개 핵심 모듈을 상용 배포했고, 현장 실적 집계 1초 전환·불량률 42% 감소·작업자 교육 기간 2일 단축이라는 실질적 성과를 입증했습니다."),
    ]
    sw = 398
    sgap = 24
    for i, (st, col, title, body) in enumerate(stars):
        sx = 128 + i * (sw + sgap)
        draw.text((sx, 738), st, font=get_font(10.5, 'bold'), fill=col)
        draw.text((sx, 764), title, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        draw_multiline(draw, sx, 798, body, get_font(10.8, 'regular'), TEXT_BODY, sw - 8, line_gap=6)

    draw_footer(draw, 14)
    save_slide(base, 14)

# =============================================================
# SLIDE 15: LIVE INTERACTIVE PROTOTYPE HUB (Clean Dark Finale)
# Coordinates mapped 1:1 to mes_solution/index.html click overlays!
# =============================================================
def make_slide_15():
    base = Image.new('RGBA', (W, H), (*DARK_BG, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([60, 180, 920, 980], fill=(0, 81, 255, 38))
    gd.ellipse([980, 120, 1860, 740], fill=(14, 165, 233, 28))
    glow = glow.filter(ImageFilter.GaussianBlur(140))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    draw_header(draw, 15, "LIVE INTERACTIVE PROTOTYPE",
                "Interactive Simulator |", "웹 브라우저에서 바로 조작하는 스마트 팩토리 실시간 시뮬레이터",
                "정적인 슬라이드를 넘어 데스크톱, 10인치 태블릿, 모바일 뷰포트에서 전사 생산·품질 파이프라인을 직접 조작해 보세요.",
                right_badge=("LIVE PROTOTYPE", 'blue'), dark=True)

    # Left Device Composite (mapped to overlay left:5.21% top:21.67% width:34.38% height:69.07% -> x=100..760, y=234..980)
    paste_tablet_bezel(base, os.path.join(MOCKUPS_DIR, "render_tablet_dashboard_dark.png"),
                       196, 234, 560, 418, bezel=12, radius=24)
    paste_phone_bezel(base, os.path.join(MOCKUPS_DIR, "render_mobile_dashboard_dark.png"),
                      116, 314, 242, 476, bezel=9, radius=32)

    draw = ImageDraw.Draw(base)
    # Bottom-left spec card
    draw_card(draw, [100, 818, 760, 962], radius=16, fill=DARK_CARD, outline=DARK_BORDER)
    bw_r = draw_pill(draw, left_x=122, cy=848, text="RESPONSIVE DUAL SIMULATOR", font=get_font(9.5, 'bold'), theme='sky_dark', pad_x=11, height=22)
    draw.text((122 + bw_r + 14, 848), "10\" Tablet 4:3  ·  Handheld Mobile 19.5:9", font=get_font(10.5, 'medium'), fill=TEXT_MUTE, anchor='lm')
    specs = [
        ("현장 최적화 듀얼 폼팩터 :", "공장 라인 10인치 태블릿 마운트부터 이동형 모바일 뷰포트까지 100% 최적화"),
        ("13개 표준 비즈니스 모듈 :", "수주/출고, 간트차트 생산스케줄러, 3단계 품질 게이트, 바코드 LOT 추적 즉시 실행"),
        ("엔터프라이즈 프라이빗 보안 :", "데이터 외부 유출 없는 로컬 세션 스토리지 기반 안전한 실시간 가상 데모 지원"),
    ]
    sy = 876
    for k, v in specs:
        draw.text((122, sy), k, font=get_font(10, 'bold'), fill=SAM_SKY)
        draw.text((294, sy), v, font=get_font(10, 'regular'), fill=(203, 213, 225))
        sy += 24

    # Right Master Launcher Card (x=800..1820, y=234..348 -> matches left:41.67% top:21.67% width:53.13% height:10.56%)
    draw.rounded_rectangle([800, 234, 1820, 348], radius=16, fill=SAM_BLUE, outline=SAM_SKY, width=1)
    draw_pill(draw, left_x=828, cy=262, text="MASTER LAUNCHER", font=get_font(9.5, 'bold'), theme='dark', solid=True, pad_x=11, height=22)
    draw.text((828, 286), "웹 브라우저에서 SAM MES 전체 솔루션 인터랙티브 실행하기  →", font=get_font(16, 'bold'), fill=(255, 255, 255))
    draw.text((828, 318), "실시간 텔레메트리 대시보드, 간트 공정 제어, 모바일 바코드 LOT 추적을 클릭 한 번으로 즉시 체험하세요.", font=get_font(10.8, 'regular'), fill=(219, 234, 254))
    draw.rounded_rectangle([1594, 266, 1794, 316], radius=25, fill=DARK_BG, outline=SAM_SKY, width=1)
    draw.text((1694, 291), "RUN PROTOTYPE  →", font=get_font(11.5, 'bold'), fill=(255, 255, 255), anchor='mm')

    # 4 Interactive Step Cards (y=358, 440, 522, 604; h=74 -> matches top:33.15%, 40.74%, 48.33%, 55.93%)
    steps = [
        ("STEP 01", 'blue', "01. 경영 종합 대시보드 & OEE 관제", "전사 매출·수주 실시간 텔레메트리 관제 및 호기별 가동률(OEE) 위젯 커스텀 조작"),
        ("STEP 02", 'cyan', "02. 스마트 생산 공정 스케줄러 (Gantt)", "드래그 앤 드롭 작업지시 배정, 공정 간 병목 감지 및 실시간 완료 실적 피드백"),
        ("STEP 03", 'purple', "03. 3단계 품질 게이트 & 실시간 SPC 관리도", "수입·공정·출하 검사 성적서 등록 및 이상 징후 발생 시 1초 내 즉시 라인 비상 정지"),
        ("STEP 04", 'teal', "04. 자재/재고 실사 & 1-Tap 바코드 LOT 추적", "창고 로케이션 맵 조회, 선입선출 자재 불출 검증 및 원자재 투입 이력 원클릭 역추적"),
    ]
    sy = 358
    for st, th, t, d in steps:
        draw_card(draw, [800, sy, 1820, sy + 74], radius=12, fill=DARK_CARD, outline=DARK_BORDER)
        bw = draw_pill(draw, left_x=822, cy=sy + 26, text=st, font=get_font(9.5, 'bold'), theme=th, solid=True, pad_x=10, height=22)
        draw.text((822 + bw + 14, sy + 26), t, font=get_font(13, 'bold'), fill=(248, 250, 252), anchor='lm')
        draw.text((822, sy + 48), d, font=get_font(10.2, 'regular'), fill=TEXT_MUTE)
        draw.rounded_rectangle([1684, sy + 20, 1796, sy + 54], radius=10, fill=DARK_PANEL, outline=SAM_SKY, width=1)
        draw.text((1740, sy + 37), "체험하기 →", font=get_font(10.5, 'bold'), fill=SAM_SKY, anchor='mm')
        sy += 82

    # Bottom QR Scan Card (x=800..1820, y=716..962 -> matches top:66.30% height:23.52%)
    draw_card(draw, [800, 716, 1820, 962], radius=16, fill=DARK_CARD, outline=DARK_BORDER)
    proto_url = "https://koyotejw-ux.github.io/auto_portfolio/mes_solution/prototype.html"
    qr = qrcode.QRCode(version=2, error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=8, border=2)
    qr.add_data(proto_url)
    qr.make(fit=True)
    qr_img = qr.make_image(fill_color="#0F172A", back_color="#FFFFFF").convert('RGBA').resize((196, 196), Image.Resampling.NEAREST)
    # White rounded backing for QR
    draw.rounded_rectangle([828, 741, 1024, 937], radius=14, fill=(255, 255, 255))
    base.paste(qr_img, (828, 741), rounded_mask((196, 196), 14))

    draw = ImageDraw.Draw(base)
    draw_pill(draw, left_x=1054, cy=762, text="MOBILE INSTANT SCAN & LIVE DEPLOY", font=get_font(9.5, 'bold'), theme='sky_dark', pad_x=11, height=22)
    draw.text((1054, 788), "스마트폰 카메라로 QR 코드를 스캔하세요", font=get_font(16, 'bold'), fill=(255, 255, 255))
    draw.text((1054, 818), "별도의 앱 설치 없이 모바일·태블릿 브라우저에서 인터랙티브 프로토타입이 즉시 구동됩니다.", font=get_font(10.8, 'regular'), fill=TEXT_MUTE)

    draw.rounded_rectangle([1054, 854, 1790, 900], radius=10, fill=DARK_BG, outline=DARK_BORDER)
    draw.text((1074, 877), "LIVE URL", font=get_font(9.5, 'bold'), fill=SAM_SKY, anchor='lm')
    draw.text((1156, 877), proto_url, font=get_font(10.8, 'medium'), fill=(226, 232, 240), anchor='lm')

    draw.text((1054, 922), "✓  GitHub Pages 프로덕션 무중단 배포 완료   ·   WCAG 2.1 AAA 고대비 접근성   ·   반응형 100% 검증",
              font=get_font(10.2, 'semibold'), fill=SAM_GREEN)

    draw_footer(draw, 15, dark=True)
    save_slide(base, 15)

def main():
    makers = [
        make_slide_01, make_slide_02, make_slide_03, make_slide_04, make_slide_05,
        make_slide_06, make_slide_07, make_slide_08, make_slide_09, make_slide_10,
        make_slide_11, make_slide_12, make_slide_13, make_slide_14, make_slide_15,
    ]
    for fn in makers:
        fn()
    print("ALL 15 SAM MES & ERP SLIDES BUILT SUCCESSFULLY!")

if __name__ == "__main__":
    main()
