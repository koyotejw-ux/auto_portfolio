import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT_DIR = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT_DIR, "ynk_korea")
SLICED_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# Obsidian Dark Portfolio System + YNK Signature Palette
BG_DARK = (7, 11, 20)           # #070B14
CARD_DARK = (14, 22, 37)        # #0E1625
CARD_DARK_2 = (19, 29, 49)      # #131D31
BORDER_DARK = (36, 52, 79)      # #24344F
BORDER_SUBTLE = (28, 41, 64)    # #1C2940
TEXT_WHITE = (248, 250, 252)    # #F8FAFC
TEXT_MUTED = (148, 163, 184)    # #94A3B8
TEXT_DIM = (100, 116, 139)      # #64748B

YNK_EMERALD = (16, 185, 129)    # #10B981 YNK Signature Green
YNK_MINT = (52, 211, 153)       # #34D399 Light Emerald
ROHAN_ROSE = (244, 63, 94)      # #F43F5E Accent Rose
GOLD_ACCENT = (245, 158, 11)    # #F59E0B Gold Accent
CYAN_ACCENT = (56, 189, 248)    # #38BDF8 Sky Cyan

TOTAL_SLIDES = 7

def get_font(size, weight='bold'):
    candidates = {
        'black': ["Pretendard-Black.otf", "Pretendard-Black.ttf", "malgunbd.ttf", "arialbd.ttf"],
        'bold': ["Pretendard-Bold.otf", "Pretendard-Bold.ttf", "malgunbd.ttf", "arialbd.ttf"],
        'semibold': ["Pretendard-SemiBold.otf", "Pretendard-Bold.otf", "malgunbd.ttf", "arialbd.ttf"],
        'medium': ["Pretendard-Medium.otf", "Pretendard-Medium.ttf", "malgun.ttf", "arial.ttf"],
        'regular': ["Pretendard-Regular.otf", "Pretendard-Regular.ttf", "malgun.ttf", "arial.ttf"],
    }
    font_paths = [
        r"C:\Windows\Fonts",
        r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts",
        os.path.join(ROOT_DIR, "assets", "fonts"),
    ]
    for fn in candidates.get(weight, candidates['regular']):
        for d in font_paths:
            fp = os.path.join(d, fn)
            if os.path.exists(fp):
                try:
                    return ImageFont.truetype(fp, int(size * 1.33))
                except Exception:
                    pass
    return ImageFont.load_default()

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

def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, theme='emerald', pad_x=12, height=24, solid=False):
    themes = {
        'emerald': {
            'bg': YNK_EMERALD if solid else (10, 42, 37),
            'border': YNK_EMERALD,
            'text': (255, 255, 255) if solid else YNK_MINT
        },
        'rose': {
            'bg': ROHAN_ROSE if solid else (48, 16, 28),
            'border': ROHAN_ROSE,
            'text': (255, 255, 255) if solid else (251, 113, 133)
        },
        'gold': {
            'bg': GOLD_ACCENT if solid else (45, 31, 10),
            'border': GOLD_ACCENT,
            'text': (15, 23, 42) if solid else (251, 191, 36)
        },
        'cyan': {
            'bg': CYAN_ACCENT if solid else (12, 36, 56),
            'border': CYAN_ACCENT,
            'text': (15, 23, 42) if solid else (125, 211, 252)
        },
        'slate': {
            'bg': (30, 41, 59),
            'border': BORDER_DARK,
            'text': (203, 213, 225)
        }
    }
    th = themes.get(theme, themes['emerald'])
    tw = draw.textlength(text, font=font)
    bw = int(round(tw + pad_x * 2))
    if left_x is not None:
        x1, x2 = left_x, left_x + bw
    else:
        x1, x2 = cx - bw // 2, cx + bw // 2
    y1, y2 = cy - height // 2, cy + height // 2
    draw.rounded_rectangle([x1, y1, x2, y2], radius=height // 2, fill=th['bg'], outline=th['border'], width=1)
    draw.text(((x1 + x2) // 2, cy), text, font=font, fill=th['text'], anchor='mm')
    return bw

def make_bg_with_glow(accent1=(16, 185, 129, 28), accent2=(244, 63, 94, 18)):
    base = Image.new('RGBA', (W, H), (*BG_DARK, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([1120, -120, 2060, 680], fill=accent1)
    gd.ellipse([-180, 560, 680, 1240], fill=accent2)
    glow = glow.filter(ImageFilter.GaussianBlur(140))
    return Image.alpha_composite(base, glow)

def draw_header(draw, slide_num, cat, title_white, title_accent, subtitle, right_label="YNK KOREA · UX/UI"):
    draw.line([(100, 48), (1820, 48)], fill=BORDER_SUBTLE, width=1)
    draw_pill(draw, left_x=100, cy=78, text=f"{slide_num:02d}  {cat}", font=get_font(10.5, 'bold'), theme='emerald', pad_x=12, height=26)
    rb_font = get_font(10, 'bold')
    rb_w = int(round(draw.textlength(right_label, font=rb_font) + 28))
    draw_pill(draw, left_x=1820 - rb_w, cy=78, text=right_label, font=rb_font, theme='emerald', solid=True, pad_x=14, height=26)

    f_t = get_font(34, 'bold')
    if "|" in title_white:
        left_part = title_white.split("|")[0].rstrip()
        w_left = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_WHITE)
        sep_x = int(round(100 + w_left + 16))
        draw.line([(sep_x, 125), (sep_x, 152)], fill=BORDER_DARK, width=2)
        draw.text((sep_x + 16, 118), title_accent, font=f_t, fill=YNK_MINT)
    else:
        w_l = draw.textlength(title_white, font=f_t)
        draw.text((100, 118), title_white, font=f_t, fill=TEXT_WHITE)
        draw.text((100 + w_l, 118), title_accent, font=f_t, fill=YNK_MINT)
    draw.text((100, 166), subtitle, font=get_font(14, 'regular'), fill=TEXT_MUTED)

def draw_footer(draw, slide_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_SUBTLE, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "YNK KOREA · SERVICE UX/UI"
    draw.text((100, 1018), brand, font=f_b, fill=YNK_MINT)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 18, 1018), "·   로한(ROHAN) · 씰온라인 · 스팅온라인 · 크레파스온라인", font=get_font(10.5, 'medium'), fill=TEXT_DIM)
    draw.text((1060, 1018), "게임 포털 · Flash AS2.0/3.0 웹게임 · 3D 인터랙션 아카이브  |  2008.07 – 2010.10", font=get_font(10, 'medium'), fill=TEXT_DIM, anchor='mt')
    draw.text((1820, 1018), f"PAGE {slide_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_MUTED, anchor='rt')

def paste_framed(base_rgba, img_path, x, y, max_w, max_h, radius=10, shadow=True, border=BORDER_DARK, center_x=True, center_y=True):
    im = Image.open(img_path).convert('RGBA')
    sc = min(max_w / im.width, max_h / im.height)
    tw, th = max(1, int(round(im.width * sc))), max(1, int(round(im.height * sc)))
    res = im.resize((tw, th), Image.Resampling.LANCZOS)
    px = x + (max_w - tw) // 2 if center_x else x
    py = y + (max_h - th) // 2 if center_y else y

    if shadow:
        pad = 26
        sh = Image.new('RGBA', (tw + pad * 2, th + pad * 2), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([pad, pad + 6, pad + tw, pad + th + 6], radius=radius, fill=(0, 0, 0, 150))
        sh = sh.filter(ImageFilter.GaussianBlur(14))
        base_rgba.alpha_composite(sh, (px - pad, py - pad))

    mask = Image.new('L', (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw, th], radius=radius, fill=255)
    base_rgba.paste(res, (px, py), mask)

    if border is not None:
        d = ImageDraw.Draw(base_rgba)
        d.rounded_rectangle([px, py, px + tw, py + th], radius=radius, outline=border, width=1)
    return px, py, tw, th

def draw_bottom_insights(draw, items, by=798, bh=162):
    sw = (1720 - 48) // 3
    for idx, (tag, desc, th) in enumerate(items):
        sx = 100 + idx * (sw + 24)
        draw.rounded_rectangle([sx, by, sx + sw, by + bh], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=sx + 22, cy=by + 30, text=tag, font=get_font(10.5, 'bold'), theme=th, pad_x=10, height=24)
        lines = wrap_text(desc, get_font(11.5, 'regular'), sw - 44, draw)
        dy = by + 58
        for l in lines[:3]:
            draw.text((sx + 22, dy), l, font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
            dy += 22

# -------------------------------------------------------------
# SLIDE 01: HERO COVER
# -------------------------------------------------------------
def make_slide_01():
    base = make_bg_with_glow((16, 185, 129, 34), (244, 63, 94, 22))
    draw = ImageDraw.Draw(base)

    draw.line([(100, 48), (1820, 48)], fill=BORDER_SUBTLE, width=1)
    draw_pill(draw, left_x=100, cy=78, text="YNK KOREA · SERVICE UX/UI & WEB GAME", font=get_font(11, 'bold'), theme='emerald', pad_x=14, height=28)
    draw.text((1820, 78), "2008.07 – 2010.10  ·  Senior UX/UI Designer  ·  참여율 100%", font=get_font(11.5, 'medium'), fill=TEXT_MUTED, anchor='rm')

    draw.text((100, 146), "GAME PORTAL · FLASH WEB GAME · 3D INTERACTION · PROMOTION", font=get_font(12, 'bold'), fill=YNK_MINT)
    draw.text((100, 180), "YNK KOREA", font=get_font(52, 'black'), fill=TEXT_WHITE)
    draw.text((100, 250), "SERVICE UX/UI", font=get_font(44, 'black'), fill=YNK_MINT)

    sub1 = "로한(ROHAN) · 씰온라인 · 스팅온라인 · 크레파스온라인 4대 라이브 게임의"
    sub2 = "웹게임(시공의 탑) · 공식 포털 리뉴얼 · 플래시 미니게임 · 프로모션 통합 UX/UI 아카이브입니다."
    draw.text((100, 326), sub1, font=get_font(13.5, 'regular'), fill=TEXT_MUTED)
    draw.text((100, 354), sub2, font=get_font(13.5, 'semibold'), fill=TEXT_WHITE)

    # 3 Core Pillars on Left
    pillars = [
        ("01", "웹게임 UI & 3D", "로한 시공의 탑 웹게임 UI & AS3.0·3D 주사위",
         "로한 브랜드 아이덴티티를 웹게임으로 확장하고, ActionScript 3.0 인터랙션 및 3D 주사위 모델링·애니메이션을 직접 구현했습니다.", "emerald"),
        ("02", "포털 리뉴얼", "4대 게임 공식 웹사이트 비주얼 & 리뉴얼",
         "로한 HERO 챕터 AS-IS→TO-BE 개편과 씰온라인·스팅온라인·크레파스온라인 맞춤형 포털 비주얼 및 탐색 구조를 최적화했습니다.", "cyan"),
        ("03", "티저 · 프로모션", "마이크로 티저 · 플래시 미니게임 · 대형 프로모션",
         "스팅온라인 희노애락 티저, 플래시 미니게임(EP.1), ROT 길드 토너먼트·타로카드 가차 등 참여형 캠페인을 전담 제작했습니다.", "rose"),
    ]
    py = 420
    for idx, (num, tag, title, desc, th) in enumerate(pillars):
        draw.rounded_rectangle([100, py, 860, py + 114], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([118, py + 16, 152, py + 44], radius=7, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        draw.text((135, py + 30), num, font=get_font(11, 'bold'), fill=YNK_MINT, anchor='mm')
        bw = draw_pill(draw, left_x=164, cy=py + 30, text=tag, font=get_font(10, 'bold'), theme=th, pad_x=10, height=24)
        draw.text((164 + bw + 14, py + 30), title, font=get_font(13.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
        lines = wrap_text(desc, get_font(11.5, 'regular'), 700, draw)
        ly = py + 58
        for l in lines[:2]:
            draw.text((118, ly), l, font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
            ly += 20
        py += 130

    # Right Hero Stage: Single Flagship Project Showcase (ROHAN HERO Portal) (x=905..1820, y=136..792)
    sx, sy, sw, sh = 905, 136, 915, 656
    draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=22, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=sx + 28, cy=sy + 32, text="YNK KOREA · FLAGSHIP PROJECT", font=get_font(10, 'bold'), theme='emerald', solid=True, pad_x=12, height=24)
    draw.text((sx + sw - 28, sy + 32), "ROHAN (로한) 공식 포털 리뉴얼", font=get_font(11, 'bold'), fill=TEXT_DIM, anchor='rm')

    # Single Large Crisp Desktop Showcase
    paste_framed(base, os.path.join(SLICED_DIR, "web_rohan_tobe.png"), sx + 34, sy + 66, sw - 68, 476, radius=14, shadow=True, border=YNK_EMERALD)

    # Clean Bottom Flagship Caption Bar inside stage
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([sx + 34, sy + 558, sx + sw - 34, sy + sh - 22], radius=14, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    bw_c = draw_pill(draw, left_x=sx + 54, cy=sy + 596, text="REPRESENTATIVE WORK", font=get_font(9.5, 'bold'), theme='gold', pad_x=10, height=22)
    draw.text((sx + 54 + bw_c + 14, sy + 584), "로한(ROHAN) HERO 챕터 공식 포털 전면 리뉴얼", font=get_font(13.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
    draw.text((sx + 54 + bw_c + 14, sy + 608), "와이드 히어로 비주얼 · 직관적 Game Start · R-Tong 퀵링크 및 모션 UI 구축", font=get_font(10.5, 'regular'), fill=TEXT_MUTED, anchor='lm')

    # Bottom Spec Bar (y=830..954)
    bar_y, bar_h = 830, 124
    draw.rounded_rectangle([100, bar_y, 1820, bar_y + bar_h], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    col_w = 1720 // 4
    specs = [
        ("COMPANY & PERIOD", "YNK KOREA (2008.07 – 2010.10)", "온라인 게임 서비스 UX/UI 디자인 총괄"),
        ("ROLE & CONTRIBUTION", "Senior UX/UI Designer · 100%", "프로젝트 리서치 · UX 시나리오 · UI · 모션 전담"),
        ("TECH & ENVIRONMENT", "WEB · FLASH AS 2.0/3.0 · 3D", "PC·모바일 대응 · 3D 모델링/맵핑 · 인터랙션 구현"),
        ("CORE DELIVERABLES", "웹게임 · 포털 · 티저 · 프로모션", "로한 시공의 탑 · 4대 포털 · 스팅 플래시 · 5종 캠페인")
    ]
    for i, (cat, vb, vd) in enumerate(specs):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, bar_y + 22), (cx, bar_y + bar_h - 22)], fill=BORDER_SUBTLE, width=1)
        draw.text((cx + 28, bar_y + 22), cat, font=get_font(10, 'bold'), fill=YNK_MINT)
        draw.text((cx + 28, bar_y + 48), vb, font=get_font(13, 'bold'), fill=TEXT_WHITE)
        draw.text((cx + 28, bar_y + 80), vd, font=get_font(10.5, 'regular'), fill=TEXT_MUTED)

    draw_footer(draw, 1)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")

# -------------------------------------------------------------
# SLIDE 02: ROHAN WEB GAME UI CONCEPT & DESIGN SYSTEM (FROM P43)
# -------------------------------------------------------------
def make_slide_02():
    base = make_bg_with_glow((16, 185, 129, 26), (245, 158, 11, 20))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 2, "ROHAN WEB GAME · DESIGN SYSTEM",
        "로한 시공의 탑 | ", "웹게임 UI 디자인 컨셉 & 시스템 정의",
        "원작 MMORPG '로한(ROHAN)'의 브랜드 아이덴티티를 웹게임 환경에 맞춰 다채롭고 심플한 UI 시스템으로 재정의했습니다."
    )

    cy, ch = 215, 745
    # Left Card: Design System (x=100, w=540)
    lx, lw = 100, 540
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=lx + 24, cy=cy + 32, text="DESIGN SYSTEM SPECIFICATION", font=get_font(10, 'bold'), theme='emerald', solid=True, pad_x=12, height=24)

    # 1. CONCEPT
    draw.text((lx + 24, cy + 68), "01. CONCEPT", font=get_font(11.5, 'bold'), fill=YNK_MINT)
    draw.text((lx + 24, cy + 94), "로한 브랜드와 연결되면서 다채롭고 심플한 컨셉 수립", font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
    kws = [("Colorful", "rose"), ("Simple", "emerald"), ("Brand", "gold")]
    for i, (kw, th) in enumerate(kws):
        cx_k = lx + 102 + i * 168
        draw.ellipse([cx_k - 58, cy + 132, cx_k + 58, cy + 248], fill=CARD_DARK_2, outline=YNK_EMERALD if th=='emerald' else (ROHAN_ROSE if th=='rose' else GOLD_ACCENT), width=2)
        draw.text((cx_k, cy + 190), kw, font=get_font(13, 'bold'), fill=TEXT_WHITE, anchor='mm')

    draw.line([(lx + 24, cy + 272), (lx + lw - 24, cy + 272)], fill=BORDER_SUBTLE, width=1)

    # 2. ICON (6 sliced icons)
    draw.text((lx + 24, cy + 290), "02. ICON SYSTEM", font=get_font(11.5, 'bold'), fill=YNK_MINT)
    draw.text((lx + 24, cy + 316), "로한 본편과 동일한 아이콘 스타일로 IP 시각적 연속성 부여", font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
    for i in range(6):
        ix = lx + 24 + i * 82
        iy = cy + 352
        draw.rounded_rectangle([ix, iy, ix + 68, iy + 68], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, f"rohan_icon_{i+1}.png"), ix + 9, iy + 9, 50, 50, radius=6, shadow=False, border=None)

    draw = ImageDraw.Draw(base)
    draw.line([(lx + 24, cy + 442), (lx + lw - 24, cy + 442)], fill=BORDER_SUBTLE, width=1)

    # 3. COLOR
    draw.text((lx + 24, cy + 460), "03. COLOR PALETTE", font=get_font(11.5, 'bold'), fill=YNK_MINT)
    draw.text((lx + 24, cy + 486), "게임 내 핵심 UI 컬러와 매칭하여 몰입감 있는 톤앤매너 구축", font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
    swatches = [
        ((94, 234, 212), "#5EEAD4"),
        ((38, 53, 68), "#263544"),
        ((225, 29, 72), "#E11D48"),
        ((19, 78, 74), "#134E4A"),
        ((168, 162, 158), "#A8A29E"),
        ((231, 211, 190), "#E7D3BE"),
    ]
    for i, (rgb, hexcode) in enumerate(swatches):
        sx_c = lx + 56 + i * 84
        draw.ellipse([sx_c - 26, cy + 522, sx_c + 26, cy + 574], fill=rgb, outline=BORDER_DARK, width=1)
        draw.text((sx_c, cy + 590), hexcode, font=get_font(8.5, 'medium'), fill=TEXT_DIM, anchor='mm')

    draw.line([(lx + 24, cy + 616), (lx + lw - 24, cy + 616)], fill=BORDER_SUBTLE, width=1)

    # 4. FONT
    draw.text((lx + 24, cy + 634), "04. TYPOGRAPHY", font=get_font(11.5, 'bold'), fill=YNK_MINT)
    draw.text((lx + 24, cy + 660), "심플하면서도 게임 포인트가 살아나는 고딕 · 디스플레이 서체 조합", font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
    fonts_spec = [("돋움체", "가나다 1234"), ("RIXGO", "UI 본문·라벨"), ("HOTPIZZA", "TITLE ENG"), ("FT8B", "NUMERIC")]
    for i, (fn, fd) in enumerate(fonts_spec):
        fx = lx + 24 + i * 124
        draw.rounded_rectangle([fx, cy + 690, fx + 114, cy + 728], radius=8, fill=CARD_DARK_2, outline=BORDER_SUBTLE, width=1)
        draw.text((fx + 57, cy + 709), fn, font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    # Right Card: 4 Sliced Game Screens (x=664, w=1156)
    rx, rw = 664, 1156
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_r = draw_pill(draw, left_x=rx + 24, cy=cy + 32, text="CORE WEB GAME SCREENS", font=get_font(10, 'bold'), theme='gold', solid=True, pad_x=12, height=24)
    draw.text((rx + 24 + bw_r + 14, cy + 32), "실제 서비스 구현 UI 4종 (전투 · 캐릭터선택 · 마이페이지 · 로그인)", font=get_font(12, 'bold'), fill=TEXT_WHITE, anchor='lm')

    # Top Feature: Battle Screen (large centered)
    paste_framed(base, os.path.join(SLICED_DIR, "rohan_ui_battle.png"), rx + 26, cy + 62, 560, 412, radius=12, border=GOLD_ACCENT)
    # Right side callout next to Battle screen
    draw = ImageDraw.Draw(base)
    bx, bw_info = rx + 610, rw - 634
    draw.rounded_rectangle([bx, cy + 62, bx + bw_info, cy + 474], radius=14, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=bx + 22, cy=cy + 92, text="MAIN BATTLE HUD", font=get_font(9.5, 'bold'), theme='rose', pad_x=10, height=22)
    draw.text((bx + 22, cy + 118), "전투화면 (시공의 탑 스테이지)", font=get_font(15, 'bold'), fill=TEXT_WHITE)
    battle_pts = [
        ("좌·우 대칭 대결 구도", "플레이어(좌)와 몬스터 카드(우)를 대칭 배치하고 중앙 EXP 획득·전투 이펙트를 집중시켰습니다."),
        ("상단 스테이지 진행바", "현재 층수(Stage)와 잔여 턴·큐브를 한눈에 파악하는 청록색 진행바를 최상단에 고정했습니다."),
        ("하단 전투 로그 & 보상 슬롯", "실시간 데미지 로그와 획득 아이템 6슬롯, 마이페이지·인벤토리 퀵바를 하단에 집약했습니다.")
    ]
    by_p = cy + 162
    for pt, pd in battle_pts:
        draw.text((bx + 22, by_p), f"•  {pt}", font=get_font(11.5, 'bold'), fill=YNK_MINT)
        lines = wrap_text(pd, get_font(10.5, 'regular'), bw_info - 44, draw)
        ly = by_p + 24
        for l in lines[:3]:
            draw.text((bx + 36, ly), l, font=get_font(10.5, 'regular'), fill=TEXT_MUTED)
            ly += 19
        by_p += 96

    # Bottom 3 Screens Row (y=cy+494..cy+726)
    sub_screens = [
        ("캐릭터 선택 (3-Slot & Coin)", "rohan_ui_char.png"),
        ("마이페이지 (스탯 · 인벤토리)", "rohan_ui_mypage.png"),
        ("로그인 (시공의 탑 ROHAN)", "rohan_ui_login.png"),
    ]
    sw3 = (rw - 48 - 32) // 3
    for i, (stitle, sfn) in enumerate(sub_screens):
        sx3 = rx + 24 + i * (sw3 + 16)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([sx3, cy + 494, sx3 + sw3, cy + ch - 18], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, sfn), sx3 + 12, cy + 504, sw3 - 24, 186, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((sx3 + sw3 // 2, cy + ch - 34), stitle, font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    draw_footer(draw, 2)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")

# -------------------------------------------------------------
# SLIDE 03: ROHAN WEB GAME AS3.0 & 3D INTERACTION (FROM P44)
# -------------------------------------------------------------
def make_slide_03():
    base = make_bg_with_glow((16, 185, 129, 26), (56, 189, 248, 22))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 3, "INTERACTION & 3D MOTION · AS 3.0",
        "로한 시공의 탑 | ", "AS 3.0 인터랙션 & 3D 주사위 애니메이션",
        "모든 인터랙션과 애니메이션을 ActionScript 3.0으로 직접 구현하고, 3D 주사위는 직접 모델링·맵핑 후 모션을 부여해 개발했습니다."
    )

    cy, ch = 215, 563
    draw.rounded_rectangle([100, cy, 1820, cy + ch], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_top = draw_pill(draw, left_x=126, cy=cy + 34, text="GAMEPLAY INTERACTION FLOW (4 STEPS)", font=get_font(10, 'bold'), theme='rose', solid=True, pad_x=12, height=24)
    draw.text((126 + bw_top + 14, cy + 34), "클릭 → 3D 주사위 롤링 → 진행바 이동 → 카드 획득 & 몬스터 전투 전환 시퀀스", font=get_font(12, 'bold'), fill=TEXT_WHITE, anchor='lm')

    # 4 Step Cards horizontally with arrows between them
    steps = [
        ("STEP 01", "화면 클릭 & 주사위 굴리기", "rohan_anim_step1.png", "중앙 'CLICK 주사위 굴리기' 트리거 클릭 시 턴 진행 시작", "emerald"),
        ("STEP 02", "3D 주사위 롤링 애니메이션", "rohan_anim_dice.png", "직접 3D 모델링·맵핑한 주사위 2개의 물리 회전 연출", "gold"),
        ("STEP 03", "주사위 합산(6×2) 진행바 이동", "rohan_anim_step3.png", "결과값 숫자 임팩트 표시와 함께 상단 진행바 실시간 이동", "cyan"),
        ("STEP 04", "카드 획득 & 몬스터 전투 진입", "rohan_anim_step4.png", "도착 칸의 카드를 오픈하며 몬스터 카드일 경우 즉시 전투 전개", "rose"),
    ]
    # Widths: 4 cards + 3 arrow gaps (36px each) inside 1668px
    card_w = (1668 - 3 * 36) // 4  # 390px each
    for i, (st, title, fn, desc, th) in enumerate(steps):
        sx = 126 + i * (card_w + 36)
        sy_c = cy + 68
        sh_c = ch - 92
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([sx, sy_c, sx + card_w, sy_c + sh_c], radius=14, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=sx + 18, cy=sy_c + 26, text=st, font=get_font(9.5, 'bold'), theme=th, pad_x=10, height=22)
        draw.text((sx + 18, sy_c + 48), title, font=get_font(12.5, 'bold'), fill=TEXT_WHITE)

        # Artwork frame
        if i == 1:
            # 3D dice on dark radial stage
            draw.rounded_rectangle([sx + 18, sy_c + 82, sx + card_w - 18, sy_c + 362], radius=12, fill=(6, 18, 30), outline=GOLD_ACCENT, width=1)
            paste_framed(base, os.path.join(SLICED_DIR, fn), sx + 28, sy_c + 92, card_w - 56, 260, radius=8, shadow=False, border=None)
        else:
            paste_framed(base, os.path.join(SLICED_DIR, fn), sx + 18, sy_c + 82, card_w - 36, 280, radius=10, shadow=True)

        draw = ImageDraw.Draw(base)
        lines = wrap_text(desc, get_font(11, 'regular'), card_w - 36, draw)
        ly = sy_c + 382
        for l in lines[:3]:
            draw.text((sx + 18, ly), l, font=get_font(11, 'regular'), fill=TEXT_MUTED)
            ly += 20

        # Arrow to next step
        if i < 3:
            ax = sx + card_w + 18
            ay = sy_c + 220
            draw.polygon([(ax - 8, ay - 12), (ax + 8, ay), (ax - 8, ay + 12)], fill=YNK_MINT)

    draw = ImageDraw.Draw(base)
    draw_bottom_insights(draw, [
        ("01. ActionScript 3.0 직접 개발", "단순 정적 시안에 머무르지 않고 모든 버튼 상태·진행바 이동·카드 오픈·전투 이펙트를 AS 3.0 코드로 직접 구현해 의도한 손맛을 100% 살렸습니다.", "emerald"),
        ("02. 3D 주사위 모델링 & 맵핑", "웹게임의 핵심 재미 요소인 주사위 굴리기에 입체감과 타격감을 더하기 위해 3D 오브젝트를 직접 모델링·맵핑하고 프레임 애니메이션을 제작했습니다.", "gold"),
        ("03. 직관적 턴제 피드백 루프", "클릭 → 롤링 → 수치 강조(6×2) → 전투 전환까지 지연 없는 시각적 인과관계를 설계해 웹 브라우저에서도 경쾌한 RPG 몰입감을 제공했습니다.", "rose")
    ])

    draw_footer(draw, 3)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")

# -------------------------------------------------------------
# SLIDE 04: LIVE WEBSITE RENEWAL & 4 GAME PORTALS (FROM P45)
# -------------------------------------------------------------
def make_slide_04():
    base = make_bg_with_glow((16, 185, 129, 26), (56, 189, 248, 20))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 4, "LIVE PORTAL RENEWAL · 4 GAME IPS",
        "운영 웹사이트 리뉴얼 | ", "로한 AS-IS → TO-BE & 4대 게임 포털",
        "서비스 중인 4대 게임 공식 웹사이트의 챕터별 메인 비주얼 리뉴얼, 컨텐츠 구조 개선 및 모션 UI 작업을 전담했습니다."
    )

    cy, ch = 215, 563
    # Left Main Card: ROHAN AS-IS -> TO-BE (x=100, w=1160)
    lx, lw = 100, 1160
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_l = draw_pill(draw, left_x=lx + 24, cy=cy + 32, text="ROHAN PORTAL RENEWAL", font=get_font(10, 'bold'), theme='emerald', solid=True, pad_x=12, height=24)
    draw.text((lx + 24 + bw_l + 14, cy + 32), "챕터 업데이트(HERO)에 맞춘 메인 비주얼 컨셉 & 애니메이션 전면 개편", font=get_font(12, 'bold'), fill=TEXT_WHITE, anchor='lm')

    # AS-IS sub-card (left inside lx)
    draw.rounded_rectangle([lx + 24, cy + 68, lx + 370, cy + ch - 24], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=lx + 40, cy=cy + 94, text="AS-IS · 기존 포털", font=get_font(9.5, 'bold'), theme='slate', pad_x=10, height=22)
    paste_framed(base, os.path.join(SLICED_DIR, "web_rohan_asis.png"), lx + 38, cy + 122, 318, 224, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    asis_notes = [
        "• 복잡한 배너·공지 과밀 배치",
        "• 다크 판타지 히어로 임팩트 부족",
        "• 신규 챕터 소구력 및 동선 분산"
    ]
    ay = cy + 370
    for n in asis_notes:
        draw.text((lx + 40, ay), n, font=get_font(10.5, 'regular'), fill=TEXT_MUTED)
        ay += 24

    # Arrow AS-IS -> TO-BE
    ax = lx + 394
    ay_m = cy + 306
    for off, col in [(-10, BORDER_DARK), (0, YNK_EMERALD), (10, YNK_MINT)]:
        draw.polygon([(ax + off - 6, ay_m - 11), (ax + off + 6, ay_m), (ax + off - 6, ay_m + 11)], fill=col)

    # TO-BE sub-card (right inside lx)
    draw.rounded_rectangle([lx + 422, cy + 68, lx + lw - 24, cy + ch - 24], radius=12, fill=CARD_DARK_2, outline=YNK_EMERALD, width=1)
    bw_tb = draw_pill(draw, left_x=lx + 440, cy=cy + 94, text="TO-BE · HERO 챕터 리뉴얼", font=get_font(9.5, 'bold'), theme='emerald', solid=True, pad_x=10, height=22)
    draw.text((lx + 440 + bw_tb + 12, cy + 94), "와이드 히어로 비주얼 · 직관적 Game Start · R-Tong 퀵링크", font=get_font(10.5, 'medium'), fill=TEXT_MUTED, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "web_rohan_tobe.png"), lx + 438, cy + 118, lw - 478, ch - 156, radius=10, shadow=True, border=BORDER_DARK)

    # Right Column: 3 Other Game Portals (x=1284, w=536)
    draw = ImageDraw.Draw(base)
    rx, rw = 1284, 536
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=rx + 22, cy=cy + 32, text="MULTI-IP PORTAL VISUALS (3)", font=get_font(9.5, 'bold'), theme='cyan', solid=True, pad_x=10, height=24)

    portals = [
        ("씰온라인 (Seal Online)", "캐주얼 판타지", "동화적 일러스트와 경쾌한 이벤트 배너 위계 구성", "web_seal.png", "gold"),
        ("스팅온라인 (STING)", "밀리터리 FPS", "모노톤·택티컬 UI와 강렬한 Game Start CTA 배치", "web_sting.png", "rose"),
        ("크레파스온라인", "캐주얼 아케이드", "시원한 스카이 블루 톤과 비행 캐릭터 히어로 연출", "web_crepas.png", "cyan"),
    ]
    for i, (pt, pg, pd, pfn, pth) in enumerate(portals):
        py_r = cy + 64 + i * 162
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([rx + 20, py_r, rx + rw - 20, py_r + 148], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, pfn), rx + 32, py_r + 12, 206, 124, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        tx = rx + 252
        draw_pill(draw, left_x=tx, cy=py_r + 28, text=pg, font=get_font(9, 'bold'), theme=pth, pad_x=8, height=20)
        draw.text((tx, py_r + 48), pt, font=get_font(12, 'bold'), fill=TEXT_WHITE)
        lines = wrap_text(pd, get_font(10.5, 'regular'), rx + rw - 32 - tx, draw)
        ly = py_r + 76
        for l in lines[:3]:
            draw.text((tx, ly), l, font=get_font(10.5, 'regular'), fill=TEXT_MUTED)
            ly += 18

    draw = ImageDraw.Draw(base)
    draw_bottom_insights(draw, [
        ("01. 로한 HERO 챕터 전면 개편", "어두운 중세 성채와 영웅 캐릭터를 중심으로 와이드 히어로 영역을 확장하고, 로그인·Game Start·공지·Quick Link의 시선 흐름을 재정비했습니다.", "emerald"),
        ("02. 4대 IP 장르별 톤앤매너", "다크 MMORPG(로한) · 밀리터리 FPS(스팅) · 캐주얼(씰·크레파스) 등 각 게임의 핵심 타깃과 세계관에 맞춘 포털 비주얼을 독립 설계했습니다.", "cyan"),
        ("03. 운영 효율 중심 정보 구조", "라이브 서비스 중 수시로 발생하는 공지·이벤트·패치노트 업데이트를 안정적으로 수용하는 모듈형 그리드와 애니메이션 배너 영역을 구축했습니다.", "gold")
    ])

    draw_footer(draw, 4)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")

# -------------------------------------------------------------
# SLIDE 05: MICRO TEASER, WEAPON GUIDE & FLASH MINIGAME (FROM P46)
# -------------------------------------------------------------
def make_slide_05():
    base = make_bg_with_glow((244, 63, 94, 24), (16, 185, 129, 22))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 5, "MICRO TEASER & FLASH MINIGAME",
        "마이크로 티저 & 플래시 미니게임 | ", "스팅온라인 · 크레파스온라인",
        "신규 업데이트 몰입감을 높이는 마이크로 티저 사이트, 무기 스탯 가이드, 컨텐츠 페이지 및 풀 플래시 미니게임을 제작했습니다."
    )

    cy, ch = 215, 563
    # Left 2x2 Grid (x=100..1130, w=1030)
    lx, lw = 100, 1030
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_l = draw_pill(draw, left_x=lx + 24, cy=cy + 30, text="MICRO TEASER & CONTENT UI", font=get_font(9.5, 'bold'), theme='cyan', solid=True, pad_x=10, height=22)
    draw.text((lx + 24 + bw_l + 12, cy + 30), "스팅온라인 '희노애락' 마이크로 티저 · 컨텐츠 페이지 & 애니메이션", font=get_font(11.5, 'bold'), fill=TEXT_WHITE, anchor='lm')

    grid4 = [
        ("스팅온라인 희노애락 티저 — 메인", "teaser_sting_main.png", "rose"),
        ("스팅온라인 희노애락 티저 — 락(ROCK & ROLL)", "teaser_sting_rock.png", "rose"),
        ("크레파스온라인 컨텐츠 디자인 & 애니메이션", "content_crepas.png", "cyan"),
        ("스팅온라인 컨텐츠 페이지 & 애니메이션", "content_sting.png", "emerald"),
    ]
    cw2 = (lw - 48 - 20) // 2
    ch2 = (ch - 72 - 16) // 2
    for idx, (gt, gfn, gth) in enumerate(grid4):
        col, row = idx % 2, idx // 2
        gx = lx + 24 + col * (cw2 + 20)
        gy = cy + 56 + row * (ch2 + 16)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([gx, gy, gx + cw2, gy + ch2], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, gfn), gx + 12, gy + 10, cw2 - 24, ch2 - 42, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((gx + cw2 // 2, gy + ch2 - 16), gt, font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    # Right Feature Column: Weapon Guide + Full Flash Minigame (x=1154..1820, w=666)
    draw = ImageDraw.Draw(base)
    rx, rw = 1154, 666
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_r = draw_pill(draw, left_x=rx + 24, cy=cy + 30, text="INTERACTIVE GUIDE & FLASH GAME", font=get_font(9.5, 'bold'), theme='rose', solid=True, pad_x=10, height=22)
    draw.text((rx + 24 + bw_r + 12, cy + 30), "무기 스탯 가이드 & 풀 플래시 미니게임", font=get_font(11.5, 'bold'), fill=TEXT_WHITE, anchor='lm')

    # Top: Weapon Guide
    draw.rounded_rectangle([rx + 22, cy + 56, rx + rw - 22, cy + 234], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "guide_sting_weapon.png"), rx + 34, cy + 66, rw - 68, 134, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((rx + rw // 2, cy + 216), "스팅온라인 무기 가이드 — 6축 레이더 스탯 차트 & 제원 UI", font=get_font(10.5, 'bold'), fill=TEXT_MUTED, anchor='mm')

    # Bottom: Full Flash Minigame
    draw.rounded_rectangle([rx + 22, cy + 250, rx + rw - 22, cy + ch - 18], radius=12, fill=CARD_DARK_2, outline=ROHAN_ROSE, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "flash_sting_minigame.png"), rx + 34, cy + 260, rw - 68, 250, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((rx + rw // 2, cy + ch - 34), "STING THE FLASH: EPISODE 1 — 풀 플래시 슈팅 미니게임 UX/UI 제작", font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    draw_bottom_insights(draw, [
        ("01. '희노애락' 스토리텔링 티저", "4명의 캐릭터와 감정 키워드(희·노·애·락)를 인터랙티브 마이크로 사이트로 풀어내 신규 FPS 업데이트에 대한 기대감을 극대화했습니다.", "rose"),
        ("02. 풀 플래시 미니게임 직접 제작", "웹 브라우저에서 키보드(R 재장전·Spacebar)와 마우스로 즉시 플레이할 수 있는 'STING THE FLASH EP.1' 미니게임을 설계·구현했습니다.", "emerald"),
        ("03. 직관적 무기 가이드 & 컨텐츠 UI", "무기별 6축 레이더 그래프와 제원 비교 UI, 크레파스·스팅 컨텐츠 게시판 애니메이션까지 실사용 편의성과 재미를 동시에 높였습니다.", "cyan")
    ])

    draw_footer(draw, 5)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_05.png"), quality=95)
    print("Generated slide_05.png")

# -------------------------------------------------------------
# SLIDE 06: SERVICE WEBSITE PROMOTIONS (FROM P47)
# -------------------------------------------------------------
def make_slide_06():
    base = make_bg_with_glow((245, 158, 11, 24), (244, 63, 94, 22))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 6, "SERVICE PROMOTIONS · 5 CAMPAIGNS",
        "전면 & 컨텐츠 프로모션 | ", "로한 · 씰온라인 · 스팅온라인 5종",
        "사이트 접속 시 시선을 압도하는 전면 프로모션부터 참여형 테스트·클랜매치·타로카드 가차 프로모션까지 전방위 캠페인을 제작했습니다."
    )

    cy, ch = 215, 563
    # Col 1: 2 Gate Promotion Takeovers (x=100, w=680)
    c1x, c1w = 100, 680
    draw.rounded_rectangle([c1x, cy, c1x + c1w, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw1 = draw_pill(draw, left_x=c1x + 22, cy=cy + 28, text="GATE PROMOTION (2)", font=get_font(9.5, 'bold'), theme='gold', solid=True, pad_x=10, height=22)
    draw.text((c1x + 22 + bw1 + 10, cy + 28), "가로형 전면 게이트 프로모션", font=get_font(12.5, 'bold'), fill=TEXT_WHITE, anchor='lm')

    # ROT
    draw.rounded_rectangle([c1x + 20, cy + 52, c1x + c1w - 20, cy + 292], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "promo_rot.png"), c1x + 32, cy + 62, c1w - 64, 198, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((c1x + c1w // 2, cy + 276), "ROT (Rohan Guild Tournament) 게이트 프로모션", font=get_font(11.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    # Seal Summer
    draw.rounded_rectangle([c1x + 20, cy + 306, c1x + c1w - 20, cy + ch - 18], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "promo_seal_summer.png"), c1x + 32, cy + 316, c1w - 64, 206, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((c1x + c1w // 2, cy + ch - 34), "씰온라인 '씰(실)하게 놀자!!' 여름방학 게이트 프로모션", font=get_font(11.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    # Col 2: Clan Match + GM Order (x=804, w=512)
    c2x, c2w = 804, 512
    draw.rounded_rectangle([c2x, cy, c2x + c2w, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=c2x + 22, cy=cy + 28, text="FPS & GM CONTENT PROMOS (2)", font=get_font(9.5, 'bold'), theme='rose', solid=True, pad_x=10, height=22)

    draw.rounded_rectangle([c2x + 20, cy + 52, c2x + c2w - 20, cy + 362], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "promo_clan_match.png"), c2x + 32, cy + 62, c2w - 64, 268, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((c2x + c2w // 2, cy + 346), "스팅온라인 CLAN MATCH 최강 클랜전 프로모션", font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    draw.rounded_rectangle([c2x + 20, cy + 376, c2x + c2w - 20, cy + ch - 18], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "promo_gm_order.png"), c2x + 32, cy + 386, c2w - 64, 134, radius=8, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((c2x + c2w // 2, cy + ch - 34), "GM 스피어스의 지령 — 유머러스 GM 소통 프로모션", font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    # Col 3: Tarot Card Gacha (x=1340, w=480)
    c3x, c3w = 1340, 480
    draw.rounded_rectangle([c3x, cy, c3x + c3w, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=c3x + 22, cy=cy + 28, text="INTERACTIVE GACHA PROMO", font=get_font(9.5, 'bold'), theme='emerald', solid=True, pad_x=10, height=22)
    draw.rounded_rectangle([c3x + 20, cy + 52, c3x + c3w - 20, cy + ch - 18], radius=12, fill=CARD_DARK_2, outline=YNK_EMERALD, width=1)
    paste_framed(base, os.path.join(SLICED_DIR, "promo_tarot_gacha.png"), c3x + 34, cy + 64, c3w - 68, 444, radius=10, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.text((c3x + c3w // 2, cy + ch - 34), "씰온라인 '바바라의 타로카드를 뽑아라!' 인터랙티브 가차", font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    draw_bottom_insights(draw, [
        ("01. 전면 게이트 프로모션", "로한 길드 토너먼트(다크 골드)와 씰온라인 여름방학(유형 테스트) 등 접속 즉시 클릭을 유도하는 게이트 비주얼 설계", "gold"),
        ("02. 장르 맞춤 스토리 & 위트", "스팅온라인 CLAN MATCH의 밀리터리 포스터 무드와 GM 스피어스 지령의 유머러스 연출로 커뮤니티 호응 확보", "rose"),
        ("03. 참여형 타로 가차 UX", "3장의 타로카드를 직접 선택해 보상을 확인하는 인터랙티브 가차 UI와 구슬 트래커로 재방문율 강화", "emerald")
    ])

    draw_footer(draw, 6)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_06.png"), quality=95)
    print("Generated slide_06.png")

# -------------------------------------------------------------
# SLIDE 07: OUTCOMES & STAR RETROSPECTIVE (RECALIBRATED HIERARCHY)
# -------------------------------------------------------------
def make_slide_07():
    base = make_bg_with_glow((16, 185, 129, 28), (245, 158, 11, 20))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 7, "OUTCOMES & STAR RETROSPECTIVE",
        "Outcomes & STAR | ", "YNK 코리아 서비스·웹게임 UX/UI 성과 및 회고",
        "4대 라이브 게임 포털, 웹게임(AS 3.0 · 3D), 플래시 미니게임 및 게이트 프로모션 핵심 성과 요약"
    )

    # TIER 1: 4 CRISP KPI CARDS (Wallpad Slide 15 Gold Standard: y=212..348)
    kw = (1720 - 72) // 4
    kpis = [
        ("FLAGSHIP IPS", YNK_MINT, "4 Games", "로한 · 씰온라인 · 스팅 · 크레파스 전담"),
        ("TECH STACK", GOLD_ACCENT, "AS2.0 + 3D", "웹게임 3D 주사위 · 스팅 플래시 직접 구현"),
        ("ORG IMPACT", CYAN_ACCENT, "신규 조직", "로한 시공의 탑 성공으로 전담 조직 신설 기여"),
        ("CONTRIBUTION", ROHAN_ROSE, "100%", "UX/UI Designer 단독 전담 (2년 4개월)")
    ]
    for i, (kb, col, kv, kd) in enumerate(kpis):
        kx = 100 + i * (kw + 24)
        draw.rounded_rectangle([kx, 212, kx + kw, 348], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([kx + 26, 238, kx + 54, 244], radius=3, fill=col)
        draw.text((kx + 64, 241), kb, font=get_font(10.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((kx + 26, 260), kv, font=get_font(30, 'black'), fill=TEXT_WHITE)
        draw.text((kx + 26, 314), kd, font=get_font(10.8, 'medium'), fill=TEXT_MUTED)

    # TIER 2: BEFORE -> AFTER CONTRAST BLOCK (y=372..628)
    draw.rounded_rectangle([100, 372, 932, 628], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · LEGACY PORTALS", font=get_font(10, 'bold'), theme='slate', pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "고정형 포털 · 정적 배너 · 웹 콘텐츠 한계", font=get_font(14.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
    for j, (k, v) in enumerate([
        ("포털 탐색", "노후화된 정보 구조와 분산된 메뉴로 신규 유입·접속 전환 저하"),
        ("인터랙션", "정적 이미지 위주 티저·프로모션으로 유저 체류 시간 한계"),
        ("IP 확장", "PC 클라이언트 중심 운영으로 웹 기반 참여형 콘텐츠 부재")
    ]):
        ry = 446 + j * 54
        draw.line([(128, ry), (904, ry)], fill=BORDER_SUBTLE, width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_DIM, anchor='lm')
        draw.text((240, ry + 26), v, font=get_font(11.5, 'regular'), fill=TEXT_MUTED, anchor='lm')

    draw.ellipse([936, 478, 984, 526], fill=YNK_EMERALD)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(15, 23, 42), anchor='mm')

    draw.rounded_rectangle([988, 372, 1820, 628], radius=18, fill=(10, 32, 34), outline=YNK_EMERALD, width=2)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · INTERACTIVE WEB & 3D", font=get_font(10, 'bold'), theme='emerald', solid=True, pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "4대 포털 리뉴얼 · 웹게임 · 게이트 프로모션 표준", font=get_font(14.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
    for j, (k, v) in enumerate([
        ("포털 탐색", "로한 HERO 챕터 전면 개편 및 4대 IP 장르별 맞춤 포털 구축"),
        ("인터랙션", "스팅 풀 플래시 미니게임 · 희노애락 티저 · 게이트 프로모션 5종"),
        ("IP 확장", "로한 시공의 탑 웹게임(3D 주사위·AS2.0) 구현 → 신규 조직 신설 기여")
    ]):
        ry = 446 + j * 54
        draw.line([(1016, ry), (1792, ry)], fill=(20, 64, 58), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=YNK_MINT, anchor='lm')
        draw.text((1128, ry + 26), v, font=get_font(11.5, 'semibold'), fill=TEXT_WHITE, anchor='lm')

    # TIER 3: UNIFIED 4-COLUMN STAR RETROSPECTIVE (y=652..962)
    draw.rounded_rectangle([100, 652, 1820, 962], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'), theme='emerald', solid=True, pad_x=12, height=24)
    draw.text((128 + bw_s + 14, 688), "UX 기획과 3D·Flash 인터랙션 직접 구현을 결합한 YNK코리아 핵심 회고", font=get_font(14, 'bold'), fill=TEXT_WHITE, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=BORDER_SUBTLE, width=1)

    stars = [
        ("01 · SITUATION", YNK_MINT, "4대 이종 게임 포털 & 웹 확장",
         "다크 MMORPG(로한)·FPS(스팅)·캐주얼(씰·크레파스) 4개 라이브 게임의 포털 접근성 개선과 신규 웹게임 확장이 필요한 상황이었습니다."),
        ("02 · TASK", CYAN_ACCENT, "브랜드 연속성 + 고완성도 모션",
         "각 IP 세계관을 지키며 탐색 구조를 최적화하고, 웹게임('시공의 탑')과 플래시 미니게임('스팅 EP.1')을 직접 구현해야 했습니다."),
        ("03 · ACTION", GOLD_ACCENT, "UX 설계 · 3D 주사위 · AS 직접 개발",
         "로한 시공의 탑 UI와 3D 주사위·AS 인터랙션을 직접 개발하고, 4대 포털 리뉴얼·희노애락 티저·게이트 프로모션 5종을 구축했습니다."),
        ("04 · RESULT", ROHAN_ROSE, "전 영역 100% 완수 & 조직 신설 기여",
         "2년 4개월간 포털·웹게임·티저·프로모션을 성공 런칭하며 신규 웹게임 조직 신설에 기여하고 멀티롤 디자이너 역량을 확립했습니다.")
    ]
    sw = 398
    for idx, (st, col, shead, sdesc) in enumerate(stars):
        sx = 128 + idx * (sw + 24)
        draw.text((sx, 738), st, font=get_font(10.5, 'bold'), fill=col)
        draw.text((sx, 764), shead, font=get_font(13, 'bold'), fill=TEXT_WHITE)
        lines = wrap_text(sdesc, get_font(10.8, 'regular'), sw - 8, draw)
        ly = 798
        for l in lines[:5]:
            draw.text((sx, ly), l, font=get_font(10.8, 'regular'), fill=TEXT_MUTED)
            ly += 22

    draw_footer(draw, 7)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_07.png"), quality=95)
    print("Generated slide_07.png")

# -------------------------------------------------------------
# HUB THUMBNAIL & APP ICON GENERATOR
# -------------------------------------------------------------
def make_hub_assets():
    # 1. Clean 1200x750 Hub Thumbnail
    tw, th = 1200, 750
    thumb = Image.new('RGBA', (tw, th), (*BG_DARK, 255))
    glow = Image.new('RGBA', (tw, th), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([600, -100, 1280, 520], fill=(16, 185, 129, 50))
    gd.ellipse([-120, 320, 540, 880], fill=(244, 63, 94, 34))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    thumb = Image.alpha_composite(thumb, glow)

    # Main Desktop Rohan Portal
    paste_framed(thumb, os.path.join(SLICED_DIR, "web_rohan_tobe.png"), 64, 72, 740, 510, radius=16, border=YNK_EMERALD)
    # Floating Top-Right: Sting Flash Minigame
    paste_framed(thumb, os.path.join(SLICED_DIR, "flash_sting_minigame.png"), 726, 56, 410, 306, radius=14, border=ROHAN_ROSE)
    # Floating Bottom-Right: Rohan Web Game Battle
    paste_framed(thumb, os.path.join(SLICED_DIR, "rohan_ui_battle.png"), 616, 338, 520, 360, radius=14, border=GOLD_ACCENT)

    thumb_path = os.path.join(ROOT_DIR, "assets", "ynk_korea_clean_devices.png")
    thumb.convert('RGB').save(thumb_path, "PNG")
    print(f"Generated hub thumbnail -> {thumb_path}")

    # 2. App Icon (256x256)
    icon = Image.new('RGBA', (256, 256), (10, 22, 34, 255))
    ig = ImageDraw.Draw(icon)
    ig.rounded_rectangle([8, 8, 248, 248], radius=52, fill=(14, 26, 40, 255), outline=YNK_EMERALD, width=4)
    ig.text((128, 108), "YNK", font=get_font(44, 'black'), fill=YNK_MINT, anchor='mm')
    ig.text((128, 168), "UX/UI", font=get_font(22, 'bold'), fill=TEXT_WHITE, anchor='mm')
    icon_path = os.path.join(ROOT_DIR, "assets", "ynk_korea_app_icon.png")
    icon.save(icon_path, "PNG")
    print(f"Generated app icon -> {icon_path}")

if __name__ == '__main__':
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()
    make_slide_05()
    make_slide_06()
    make_slide_07()
    # Preserve unified hub thumbnails built by build_unified_hub_thumbnails.py

    pdf_path = os.path.join(BASE_DIR, "YNK_Korea_Service_UXUI_Portfolio.pdf")
    slides = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert('RGB') for i in range(1, TOTAL_SLIDES + 1)]
    slides[0].save(pdf_path, save_all=True, append_images=slides[1:], resolution=100.0)
    print(f"Successfully compiled {len(slides)} slides -> {pdf_path}")
