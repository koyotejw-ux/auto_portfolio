import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT_DIR = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT_DIR, "agency_web_3d")
SLICED_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# Obsidian Dark Mode + Agency Indigo/Cyan/Violet Palette
BG_DARK = (7, 11, 20)           # #070B14
CARD_DARK = (14, 22, 37)        # #0E1625
CARD_DARK_2 = (19, 29, 49)      # #131D31
BORDER_DARK = (36, 52, 79)      # #24344F
BORDER_SUBTLE = (28, 41, 64)    # #1C2940
TEXT_WHITE = (248, 250, 252)    # #F8FAFC
TEXT_MUTED = (148, 163, 184)    # #94A3B8
TEXT_DIM = (100, 116, 139)      # #64748B

ACC_INDIGO = (99, 102, 241)     # #6366F1 Primary Indigo
ACC_VIOLET = (167, 139, 250)    # #A78BFA Soft Violet
ACC_CYAN = (56, 189, 248)       # #38BDF8 Sky Cyan
ACC_AMBER = (245, 158, 11)      # #F59E0B Warm Amber
ACC_EMERALD = (52, 211, 153)    # #34D399 Mint

TOTAL_SLIDES = 5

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

def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, theme='indigo', pad_x=12, height=24, solid=False):
    themes = {
        'indigo': {
            'bg': ACC_INDIGO if solid else (26, 27, 62),
            'border': ACC_INDIGO,
            'text': (255, 255, 255) if solid else ACC_VIOLET
        },
        'cyan': {
            'bg': ACC_CYAN if solid else (12, 36, 56),
            'border': ACC_CYAN,
            'text': (15, 23, 42) if solid else (125, 211, 252)
        },
        'amber': {
            'bg': ACC_AMBER if solid else (45, 31, 10),
            'border': ACC_AMBER,
            'text': (15, 23, 42) if solid else (251, 191, 36)
        },
        'emerald': {
            'bg': ACC_EMERALD if solid else (10, 42, 37),
            'border': ACC_EMERALD,
            'text': (15, 23, 42) if solid else ACC_EMERALD
        },
    }
    th = themes.get(theme, themes['indigo'])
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

def make_bg_with_glow(accent1=(99, 102, 241, 32), accent2=(56, 189, 248, 22)):
    base = Image.new('RGBA', (W, H), (*BG_DARK, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([1120, -120, 2060, 680], fill=accent1)
    gd.ellipse([-180, 560, 680, 1240], fill=accent2)
    glow = glow.filter(ImageFilter.GaussianBlur(140))
    return Image.alpha_composite(base, glow)

def draw_header(draw, slide_num, cat, title_white, title_accent, subtitle, right_label="BM소프트 / CND · UX/UI"):
    draw.line([(100, 48), (1820, 48)], fill=BORDER_SUBTLE, width=1)
    draw_pill(draw, left_x=100, cy=78, text=f"{slide_num:02d}  {cat}", font=get_font(10.5, 'bold'), theme='cyan', pad_x=12, height=26)
    rb_font = get_font(10, 'bold')
    rb_w = int(round(draw.textlength(right_label, font=rb_font) + 28))
    draw_pill(draw, left_x=1820 - rb_w, cy=78, text=right_label, font=rb_font, theme='cyan', solid=True, pad_x=14, height=26)

    f_t = get_font(34, 'bold')
    if "|" in title_white:
        left_part = title_white.split("|")[0].rstrip()
        w_left = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_WHITE)
        sep_x = int(round(100 + w_left + 16))
        draw.line([(sep_x, 125), (sep_x, 152)], fill=BORDER_DARK, width=2)
        draw.text((sep_x + 16, 118), title_accent, font=f_t, fill=ACC_CYAN)
    else:
        w_l = draw.textlength(title_white, font=f_t)
        draw.text((100, 118), title_white, font=f_t, fill=TEXT_WHITE)
        draw.text((100 + w_l, 118), title_accent, font=f_t, fill=ACC_CYAN)
    draw.text((100, 166), subtitle, font=get_font(14, 'regular'), fill=TEXT_MUTED)

def draw_footer(draw, slide_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_SUBTLE, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "BM소프트 / CND · AGENCY UX/UI & 3D"
    draw.text((100, 1018), brand, font=f_b, fill=ACC_CYAN)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 18, 1018), "·   WAPL e-Sports · 기업/브랜드 웹 12종 · 3D 투시도", font=get_font(10.5, 'medium'), fill=TEXT_DIM)
    draw.text((1060, 1018), "에이전시 풀스택 웹 UX/UI · 3ds Max 공간 시뮬레이션  |  2005.12 – 2008.07", font=get_font(10, 'medium'), fill=TEXT_DIM, anchor='mt')
    draw.text((1820, 1018), f"PAGE {slide_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_MUTED, anchor='rt')

def paste_framed(base_rgba, img_path, x, y, max_w, max_h, radius=10, shadow=True, border=BORDER_DARK, center_x=True, center_y=True):
    im = Image.open(img_path).convert('RGBA')
    sc = min(max_w / im.width, max_h / im.height)
    tw, th = max(1, int(round(im.width * sc))), max(1, int(round(im.height * sc)))
    res = im.resize((tw, th), Image.Resampling.LANCZOS)
    px = x + (max_w - tw) // 2 if center_x else x
    py = y + (max_h - th) // 2 if center_y else y

    if shadow:
        pad = 24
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
    base = make_bg_with_glow((99, 102, 241, 36), (56, 189, 248, 24))
    draw = ImageDraw.Draw(base)

    draw.line([(100, 48), (1820, 48)], fill=BORDER_SUBTLE, width=1)
    draw_pill(draw, left_x=100, cy=78, text="BM소프트 / CND · AGENCY SERVICE UX/UI & 3D", font=get_font(11, 'bold'), theme='cyan', pad_x=14, height=28)
    draw.text((1820, 78), "2005.11 – 2008.07  ·  UX/UI Designer  ·  기여도 100%", font=get_font(11.5, 'medium'), fill=TEXT_MUTED, anchor='rm')

    draw.text((100, 146), "WEB AGENCY · E-SPORTS · CORPORATE WEB · 3D INTERIOR · OOH", font=get_font(12, 'bold'), fill=ACC_CYAN)
    draw.text((100, 180), "BM소프트 / CND", font=get_font(50, 'black'), fill=TEXT_WHITE)
    draw.text((100, 250), "SERVICE UX/UI & 3D", font=get_font(42, 'black'), fill=ACC_CYAN)

    sub1 = "에이전시 신규 의뢰 웹사이트 구축·운영부터 공간 인테리어 3D 투시도·오프라인 간판/월 광고까지"
    sub2 = "고객 니즈 분석과 다수의 시안 제안을 통해 완성한 멀티 도메인 UX/GUI & 3D 아카이브입니다."
    draw.text((100, 326), sub1, font=get_font(13.5, 'regular'), fill=TEXT_MUTED)
    draw.text((100, 354), sub2, font=get_font(13.5, 'semibold'), fill=TEXT_WHITE)

    pillars = [
        ("01", "e-Sports · 사업부", "WAPL 스타크래프트 대회 · CND 인테리어/스포츠",
         "스타크래프트 대회 웹사이트·실시간 대진표와 CND 인테리어·스포츠 사업부 공식 포털의 정보 구조 및 UX/GUI를 구축했습니다.", "indigo"),
        ("02", "기업 · 브랜드 웹", "비츠로테크 · CSD · 피쉬아이 · 생협 · 대현",
         "제조·B2B·마케팅·생활협동조합 등 이종 산업군 클라이언트의 핵심 니즈를 인터뷰로 도출해 맞춤형 기업 웹사이트를 제작했습니다.", "cyan"),
        ("03", "3D · 오프라인", "인테리어 3D 투시도 4종 & 간판·WALL 광고",
         "웹을 넘어 상업·오피스·리테일 공간 3D 투시도 모델링/렌더링과 외식 브랜드 간판·벽면 그래픽까지 시각 영역을 확장했습니다.", "amber"),
    ]
    py = 420
    for idx, (num, tag, title, desc, th) in enumerate(pillars):
        draw.rounded_rectangle([100, py, 860, py + 114], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([118, py + 16, 152, py + 44], radius=7, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        draw.text((135, py + 30), num, font=get_font(11, 'bold'), fill=ACC_CYAN, anchor='mm')
        bw = draw_pill(draw, left_x=164, cy=py + 30, text=tag, font=get_font(10, 'bold'), theme=th, pad_x=10, height=24)
        draw.text((164 + bw + 14, py + 30), title, font=get_font(13.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
        lines = wrap_text(desc, get_font(11.5, 'regular'), 700, draw)
        ly = py + 58
        for l in lines[:2]:
            draw.text((118, ly), l, font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
            ly += 20
        py += 130

    # Right Hero Stage: 1 Flagship Project per Company (BM소프트 + CND) (x=905..1820, y=136..792)
    sx, sy, sw, sh = 905, 136, 915, 656
    draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=22, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=sx + 28, cy=sy + 32, text="FLAGSHIP BY COMPANY (2)", font=get_font(10, 'bold'), theme='indigo', solid=True, pad_x=12, height=24)
    draw.text((sx + sw - 28, sy + 32), "BM소프트 · CND 각 사 대표 프로젝트", font=get_font(11, 'bold'), fill=TEXT_DIM, anchor='rm')

    # 2 Clean Stacked Flagship Cards (1 for BM소프트, 1 for CND)
    flagships = [
        ("BM소프트 대표작", "WAPL 스타크래프트 대회 공식 웹사이트", "e-Sports 대회 포털 & 실시간 토너먼트 대진표 UX/GUI", "bm_wapl_main.png", "indigo", ACC_INDIGO),
        ("CND 대표작", "CND 인테리어 사업부 공식 웹사이트", "프리미엄 건축·인테리어 브랜드 포털 & 사업안내 UX/GUI", "cnd_interior_main.png", "emerald", ACC_EMERALD),
    ]
    card_h = 274
    for idx, (ctag, ctitle, cdesc, cfn, cth, cborder) in enumerate(flagships):
        cy_f = sy + 64 + idx * (card_h + 22)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([sx + 26, cy_f, sx + sw - 26, cy_f + card_h], radius=16, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        # Left: Large crisp screenshot
        paste_framed(base, os.path.join(SLICED_DIR, cfn), sx + 44, cy_f + 18, 430, card_h - 36, radius=10, shadow=True, border=cborder)
        # Right: Clean Company Flagship Metadata
        draw = ImageDraw.Draw(base)
        tx = sx + 498
        draw_pill(draw, left_x=tx, cy=cy_f + 46, text=ctag, font=get_font(10, 'bold'), theme=cth, solid=True, pad_x=12, height=24)
        lines_t = wrap_text(ctitle, get_font(16, 'bold'), sx + sw - 46 - tx, draw)
        ty_t = cy_f + 78
        for lt in lines_t[:2]:
            draw.text((tx, ty_t), lt, font=get_font(16, 'bold'), fill=TEXT_WHITE)
            ty_t += 28
        lines_d = wrap_text(cdesc, get_font(11.5, 'regular'), sx + sw - 46 - tx, draw)
        dy_d = ty_t + 10
        for ld in lines_d[:3]:
            draw.text((tx, dy_d), ld, font=get_font(11.5, 'regular'), fill=TEXT_MUTED)
            dy_d += 21
        draw.line([(tx, cy_f + card_h - 46), (sx + sw - 48, cy_f + card_h - 46)], fill=BORDER_SUBTLE, width=1)
        meta_ft = "PC WEB · C# · 기여도 100%" if idx == 0 else "PC WEB · BRAND UX/GUI · 기여도 100%"
        draw.text((tx, cy_f + card_h - 26), meta_ft, font=get_font(10, 'bold'), fill=ACC_CYAN if idx == 0 else ACC_EMERALD, anchor='lm')

    # Bottom Spec Bar
    bar_y, bar_h = 830, 124
    draw.rounded_rectangle([100, bar_y, 1820, bar_y + bar_h], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    col_w = 1720 // 4
    specs = [
        ("AGENCY & PERIOD", "BM소프트 / CND (2005.11 – 2008.07)", "2년 9개월간 에이전시 신규·운영 프로젝트 총괄"),
        ("ROLE & CONTRIBUTION", "UX/UI Designer · 기여도 100%", "고객 인터뷰 · 시나리오 수립 · 시안 제안 · 최종 구축"),
        ("TECH & ENVIRONMENT", "PC WEB · C# · 3D Modeling", "웹 UI/GUI · C# 연동 · 3D 공간 투시도 · 옥외 그래픽"),
        ("ARCHIVE SCOPE", "12 Webs · 4 3D · 2 Offline", "e-Sports · 기업 포털 · 웹진 · 3D 인테리어 · 간판/월 광고")
    ]
    for i, (cat, vb, vd) in enumerate(specs):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, bar_y + 22), (cx, bar_y + bar_h - 22)], fill=BORDER_SUBTLE, width=1)
        draw.text((cx + 28, bar_y + 22), cat, font=get_font(10, 'bold'), fill=ACC_CYAN)
        draw.text((cx + 28, bar_y + 48), vb, font=get_font(13, 'bold'), fill=TEXT_WHITE)
        draw.text((cx + 28, bar_y + 80), vd, font=get_font(10.5, 'regular'), fill=TEXT_MUTED)

    draw_footer(draw, 1)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")

# -------------------------------------------------------------
# SLIDE 02: E-SPORTS & DIVISION PORTALS (FROM P78)
# -------------------------------------------------------------
def make_slide_02():
    base = make_bg_with_glow((99, 102, 241, 28), (52, 211, 153, 20))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 2, "NEW UX/GUI 01 · BM소프트 & CND",
        "BM소프트 & CND | ", "e-Sports 대회 · 인테리어 · 스포츠 사업부 UX/GUI",
        "WAPL 스타크래프트 대회 포털/대진표와 CND 인테리어·스포츠 사업부 메인 및 상세 페이지를 각 도메인 특성에 맞춰 설계했습니다."
    )

    cy, ch = 215, 563
    cols = [
        ("BM소프트 · WAPL e-Sports", "스타크래프트 대회 웹사이트 & 대진표", "indigo",
         ("WAPL 스타크래프트 대회 메인", "bm_wapl_main.png"),
         ("iMBC Amateur Game 랜드매스 대진표", "bm_wapl_bracket.png")),
        ("CND · 인테리어 사업부", "프리미엄 건축·인테리어 포털", "emerald",
         ("인테리어 사업부 — 메인 페이지", "cnd_interior_main.png"),
         ("인테리어 사업부 — 사업안내 서브", "cnd_interior_biz.png")),
        ("CND · 스포츠 사업부", "스포츠 마케팅 공식 웹사이트", "cyan",
         ("스포츠 사업부 — 메인 페이지", "cnd_sports_main.png"),
         ("스포츠 사업부 — 마케팅 소개 서브", "cnd_sports_intro.png")),
    ]
    cw = (1720 - 48) // 3
    for i, (ctag, ctitle, cth, top_item, bot_item) in enumerate(cols):
        cx = 100 + i * (cw + 24)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=cx + 22, cy=cy + 28, text=ctag, font=get_font(9.5, 'bold'), theme=cth, solid=True, pad_x=10, height=22)
        draw.text((cx + 22, cy + 50), ctitle, font=get_font(12, 'bold'), fill=TEXT_WHITE)

        for r_idx, (stitle, sfn) in enumerate([top_item, bot_item]):
            ry = cy + 80 + r_idx * 238
            rh = 224
            draw = ImageDraw.Draw(base)
            draw.rounded_rectangle([cx + 20, ry, cx + cw - 20, ry + rh], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
            paste_framed(base, os.path.join(SLICED_DIR, sfn), cx + 32, ry + 10, cw - 64, rh - 40, radius=8, shadow=True)
            draw = ImageDraw.Draw(base)
            draw.text((cx + cw // 2, ry + rh - 15), stitle, font=get_font(10.5, 'bold'), fill=TEXT_MUTED, anchor='mm')

    draw = ImageDraw.Draw(base)
    draw_bottom_insights(draw, [
        ("01. WAPL e-Sports 대회 UX", "다크 메탈릭 톤의 게임 포털과 16강·32강 토너먼트 흐름을 한눈에 추적할 수 있는 랜드매스 대진표 UI를 직관적으로 구현했습니다.", "indigo"),
        ("02. CND 인테리어 프리미엄 무드", "딥 포레스트 그린과 공간 사진 콜라주를 조화시켜 건축·인테리어 전문 기업만의 세련되고 신뢰감 있는 브랜드 이미지를 전달했습니다.", "emerald"),
        ("03. CND 스포츠 사업부 청량 톤", "밝은 그린 필드와 화이트 여백, 넘버링 중심의 깔끔한 사업 소개 레이아웃으로 스포츠 마케팅의 역동성과 가독성을 동시에 확보했습니다.", "cyan")
    ])

    draw_footer(draw, 2)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")

# -------------------------------------------------------------
# SLIDE 03: CORPORATE & BRAND WEBSITES (FROM P79)
# -------------------------------------------------------------
def make_slide_03():
    base = make_bg_with_glow((56, 189, 248, 28), (99, 102, 241, 22))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 3, "NEW UX/GUI 02 · CORPORATE & BRAND",
        "CND 에이전시 | ", "기업 · 브랜드 · 웹진 6대 웹사이트 UX/GUI",
        "제조·전기(비츠로테크), 디자인·마케팅(CSD·피쉬아이), 생활협동조합 웹진, 대현 등 이종 산업군 클라이언트에 최적화된 웹을 구축했습니다."
    )

    cy, ch = 215, 563
    draw.rounded_rectangle([100, cy, 1820, cy + ch], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)

    grid6 = [
        ("비츠로테크 — 메인 포털", "B2B 제조 · 컬러 탭 내비게이션", "cnd_vitzro_main.png", "cyan"),
        ("CSD (csd.co.kr)", "블루 스튜디오 · 미니멀 브랜드 웹", "cnd_csd.png", "indigo"),
        ("피쉬아이 (FISHEYE)", "Design Marketing Group 인터랙티브 웹", "cnd_fisheye.png", "indigo"),
        ("비츠로테크 — 회사소개 서브", "CEO 인사말 · 2단 정보 계층 UI", "cnd_vitzro_about.png", "cyan"),
        ("생협 웹진 (1월호)", "에디토리얼 매거진 · 4섹션 탭 웹진", "cnd_coop_webzine.png", "emerald"),
        ("대현 (DAEHYUN ST)", "친환경 미래 비전 · 기업 공식 사이트", "cnd_daehyun.png", "amber"),
    ]
    cw3 = (1672 - 40) // 3
    ch2 = (ch - 44 - 20) // 2
    for idx, (gt, gd, gfn, gth) in enumerate(grid6):
        col, row = idx % 3, idx // 3
        gx = 124 + col * (cw3 + 20)
        gy = cy + 22 + row * (ch2 + 20)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([gx, gy, gx + cw3, gy + ch2], radius=14, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, gfn), gx + 14, gy + 12, cw3 - 28, ch2 - 58, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((gx + 18, gy + ch2 - 38), gt, font=get_font(11.5, 'bold'), fill=TEXT_WHITE)
        draw.text((gx + 18, gy + ch2 - 18), gd, font=get_font(9.5, 'regular'), fill=TEXT_MUTED)

    draw = ImageDraw.Draw(base)
    draw_bottom_insights(draw, [
        ("01. 클라이언트 니즈 기반 맞춤형 시안", "고객사 인터뷰와 업종 리서치를 통해 제조업(비츠로테크·대현)의 신뢰감부터 크리에이티브 에이전시(피쉬아이)의 감각까지 폭넓게 구현했습니다.", "cyan"),
        ("02. 직관적 정보 설계(IA) & 가독성", "제품 검색·회사소개·웹진 기사 목록 등 방대한 기업 정보를 컬러 코딩 탭과 명확한 그리드 구조로 정리해 탐색 효율을 높였습니다.", "indigo"),
        ("03. 에디토리얼 & 브랜드 톤 변주", "생협 웹진의 따뜻한 사진 중심 매거진 레이아웃과 CSD의 모던한 블루 오브제 연출 등 매체 성격별 시각 전략을 정교하게 차별화했습니다.", "emerald")
    ])

    draw_footer(draw, 3)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")

# -------------------------------------------------------------
# SLIDE 04: 3D INTERIOR & OFFLINE BRANDING (FROM P80)
# -------------------------------------------------------------
def make_slide_04():
    base = make_bg_with_glow((245, 158, 11, 28), (99, 102, 241, 22))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 4, "3D INTERIOR & OFFLINE BRANDING",
        "CND 3D · 오프라인 | ", "공간 인테리어 3D 투시도 & 간판·WALL 광고",
        "웹 UI/GUI를 넘어 상업·오피스·리테일 공간 3D 투시도 제작과 외식 브랜드 간판 및 벽면(WALL) 그래픽 디자인까지 수행했습니다."
    )

    cy, ch = 215, 563
    # Top Row: Offline Sign & Wall Ad (y=215..465, h=250)
    ty, th = 215, 250
    # Left: Signboard (w=990)
    draw.rounded_rectangle([100, ty, 1090, ty + th], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw1 = draw_pill(draw, left_x=124, cy=ty + 28, text="OFFLINE SIGNBOARD", font=get_font(9.5, 'bold'), theme='amber', solid=True, pad_x=10, height=22)
    draw.text((124 + bw1 + 12, ty + 28), "참숯불구이전문점 '화로가 이야기' 라페스타점 간판 디자인", font=get_font(12, 'bold'), fill=TEXT_WHITE, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "sign_hwaroga.png"), 124, ty + 52, 942, 180, radius=10, shadow=True, border=ACC_AMBER)

    # Right: Wall Ad (x=1114..1820, w=706)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([1114, ty, 1820, ty + th], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw2 = draw_pill(draw, left_x=1138, cy=ty + 28, text="WALL GRAPHIC AD", font=get_font(9.5, 'bold'), theme='indigo', solid=True, pad_x=10, height=22)
    draw.text((1138 + bw2 + 12, ty + 28), "neo 오뎅가문 #02 — 시네마 컨셉 WALL 광고 디자인", font=get_font(11.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "wall_odeng.png"), 1138, ty + 50, 658, 184, radius=10, shadow=True, border=ACC_INDIGO)

    # Bottom Row: 4 3D Interior Renderings (y=485..778, h=293)
    draw = ImageDraw.Draw(base)
    by3, bh3 = 485, 293
    draw.rounded_rectangle([100, by3, 1820, by3 + bh3], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw3 = draw_pill(draw, left_x=124, cy=by3 + 28, text="3D INTERIOR & ARCHITECTURE RENDERINGS (4)", font=get_font(9.5, 'bold'), theme='cyan', solid=True, pad_x=10, height=22)
    draw.text((124 + bw3 + 12, by3 + 28), "CND 인테리어 사업부 상업 공간 · 외관 파사드 · 오피스 · 리테일 매장 3D 투시도 직접 제작", font=get_font(11.5, 'bold'), fill=TEXT_WHITE, anchor='lm')

    int3ds = [
        ("01. 상업 공간 복도 & 라운지 3D", "int3d_1_lounge.png"),
        ("02. 건축 외관 파사드 & 데크 3D", "int3d_2_exterior.png"),
        ("03. BIG 6 오피스 & 회의실 3D", "int3d_3_big6.png"),
        ("04. 리테일 매장 아이소메트릭 3D", "int3d_4_retail.png"),
    ]
    cw4 = (1672 - 60) // 4
    for i, (t3, fn3) in enumerate(int3ds):
        x3 = 124 + i * (cw4 + 20)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([x3, by3 + 52, x3 + cw4, by3 + bh3 - 16], radius=12, fill=CARD_DARK_2, outline=BORDER_DARK, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, fn3), x3 + 10, by3 + 60, cw4 - 20, 182, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((x3 + cw4 // 2, by3 + bh3 - 30), t3, font=get_font(10.5, 'bold'), fill=TEXT_WHITE, anchor='mm')

    draw = ImageDraw.Draw(base)
    draw_bottom_insights(draw, [
        ("01. 3D 공간 모델링 & 투시도 역량", "내부 복도·외관 파사드·브랜드 오피스(BIG 6)·리테일 매장 아이소메트릭까지 3D 공간감과 재질·조명 표현을 직접 모델링 및 렌더링했습니다.", "cyan"),
        ("02. 외식 브랜드 간판 & WALL 그래픽", "전통 먹선·낙관 모티브의 '화로가 이야기' 간판과 영화 포스터 패러디 컨셉의 'neo 오뎅가문 #02' 벽면 광고로 오프라인 시인성을 극대화했습니다.", "amber"),
        ("03. 온·오프라인 크로스 미디어 확장", "디지털 웹 UX/UI에 국한되지 않고 3D 공간·옥외 그래픽까지 아우르는 폭넓은 비주얼 디렉션 역량을 에이전시 실무에서 입증했습니다.", "indigo")
    ])

    draw_footer(draw, 4)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")

# -------------------------------------------------------------
# SLIDE 05: OUTCOMES & STAR RETROSPECTIVE (RECALIBRATED HIERARCHY)
# -------------------------------------------------------------
def make_slide_05():
    base = make_bg_with_glow((99, 102, 241, 30), (56, 189, 248, 22))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 5, "OUTCOMES & STAR RETROSPECTIVE",
        "Outcomes & STAR | ", "BM소프트 · CND 에이전시 UX/UI · 3D 성과 및 회고",
        "이종 산업군 웹사이트 구축, e-Sports 포털, 공간 3D 투시도 및 오프라인 브랜딩 핵심 성과 요약"
    )

    # TIER 1: 4 CRISP KPI CARDS (Wallpad Slide 15 Gold Standard: y=212..348)
    kw = (1720 - 72) // 4
    kpis = [
        ("WEB PROJECTS", ACC_CYAN, "12+ Sites", "e-Sports · 제조 B2B · 인테리어 · 웹진"),
        ("3D & OFFLINE", ACC_AMBER, "6 Works", "인테리어 3D 투시도 4종 · 간판 · WALL 광고"),
        ("METHODOLOGY", ACC_VIOLET, "1:1 Needs", "고객 인터뷰 · UX 시나리오 · 다중 시안 제안"),
        ("CONTRIBUTION", ACC_EMERALD, "100%", "UX/UI · 3D 단독 전담 (2005.12 – 2008.07)")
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
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · CLIENT PAIN POINTS", font=get_font(10, 'bold'), theme='indigo', pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "추상적 발주 요구 · 다업종 분산 · 3D 외주 한계", font=get_font(14.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
    for j, (k, v) in enumerate([
        ("요구 정의", "이종 산업 클라이언트의 모호한 니즈와 비정형 콘텐츠 구조"),
        ("리그 운영", "아마추어 e-Sports 대회 일정·대진표의 수동 관리 불편"),
        ("공간 영업", "평면 도면만으로는 인테리어 실계약 설득 및 공간감 전달 한계")
    ]):
        ry = 446 + j * 54
        draw.line([(128, ry), (904, ry)], fill=BORDER_SUBTLE, width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_DIM, anchor='lm')
        draw.text((240, ry + 26), v, font=get_font(11.5, 'regular'), fill=TEXT_MUTED, anchor='lm')

    draw.ellipse([936, 478, 984, 526], fill=ACC_CYAN)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(15, 23, 42), anchor='mm')

    draw.rounded_rectangle([988, 372, 1820, 628], radius=18, fill=(10, 26, 44), outline=ACC_CYAN, width=2)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · WEB + 3D FULL-STACK", font=get_font(10, 'bold'), theme='cyan', solid=True, pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "맞춤형 웹 12종 · 3D 투시도 4종 · 옥외 브랜딩 완결", font=get_font(14.5, 'bold'), fill=TEXT_WHITE, anchor='lm')
    for j, (k, v) in enumerate([
        ("요구 정의", "고객 인터뷰 기반 UX 시나리오 & 다중 시안 제안으로 합의 단축"),
        ("리그 운영", "WAPL 대회 포털·실시간 토너먼트 대진표 UX 0 to 1 성공 런칭"),
        ("공간 영업", "3ds Max 공간 투시도 4종·간판·WALL 광고로 실계약 성사 기여")
    ]):
        ry = 446 + j * 54
        draw.line([(1016, ry), (1792, ry)], fill=(20, 52, 78), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=ACC_CYAN, anchor='lm')
        draw.text((1128, ry + 26), v, font=get_font(11.5, 'semibold'), fill=TEXT_WHITE, anchor='lm')

    # TIER 3: UNIFIED 4-COLUMN STAR RETROSPECTIVE (y=652..962)
    draw.rounded_rectangle([100, 652, 1820, 962], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'), theme='cyan', solid=True, pad_x=12, height=24)
    draw.text((128 + bw_s + 14, 688), "다양한 산업군 웹사이트와 3D·오프라인 브랜딩까지 아우르며 다진 핵심 회고", font=get_font(14, 'bold'), fill=TEXT_WHITE, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=BORDER_SUBTLE, width=1)

    stars = [
        ("01 · SITUATION", ACC_CYAN, "다업종 신규 구축 동시 진행",
         "e-Sports 대회(WAPL), 제조 B2B(비츠로테크·대현), 인테리어·스포츠 사업부, 웹진, 외식 브랜드 등 이종 산업 프로젝트가 동시 진행되었습니다."),
        ("02 · TASK", ACC_VIOLET, "추상적 니즈의 빠른 시나리오화",
         "고객사별 상이한 비즈니스 목표를 빠르게 파악해 명확한 UX 시나리오와 설득력 있는 다중 시안으로 구체화해야 했습니다."),
        ("03 · ACTION", ACC_AMBER, "인터뷰 시안 · 웹+3D+옥외 제작",
         "고객 인터뷰로 다수의 시안을 제안해 합의를 이끌고, PHP 기반 웹 UX/UI와 3ds Max 인테리어 투시도 4종·간판·WALL 광고까지 직접 제작했습니다."),
        ("04 · RESULT", ACC_EMERALD, "12+ 웹 · 6건 3D/옥외 100% 완수",
         "전 프로젝트를 단독 완수해 웹사이트 수주와 인테리어 실계약 성사에 기여하며, 어떤 도메인에서도 빠르게 구조화·시각화하는 역량을 확립했습니다.")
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

    draw_footer(draw, 5)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_05.png"), quality=95)
    print("Generated slide_05.png")

# -------------------------------------------------------------
# HUB THUMBNAIL & APP ICON GENERATOR
# -------------------------------------------------------------
def make_hub_assets():
    tw, th = 1200, 750
    thumb = Image.new('RGBA', (tw, th), (*BG_DARK, 255))
    glow = Image.new('RGBA', (tw, th), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([580, -100, 1280, 520], fill=(99, 102, 241, 52))
    gd.ellipse([-120, 320, 540, 880], fill=(56, 189, 248, 38))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    thumb = Image.alpha_composite(thumb, glow)

    paste_framed(thumb, os.path.join(SLICED_DIR, "bm_wapl_main.png"), 56, 66, 560, 326, radius=14, border=ACC_INDIGO)
    paste_framed(thumb, os.path.join(SLICED_DIR, "cnd_interior_main.png"), 636, 66, 508, 296, radius=14, border=ACC_EMERALD)
    paste_framed(thumb, os.path.join(SLICED_DIR, "cnd_vitzro_main.png"), 56, 412, 508, 296, radius=14, border=ACC_CYAN)
    paste_framed(thumb, os.path.join(SLICED_DIR, "int3d_2_exterior.png"), 584, 382, 560, 326, radius=14, border=ACC_AMBER)

    thumb_path = os.path.join(ROOT_DIR, "assets", "agency_web_3d_clean_devices.png")
    thumb.convert('RGB').save(thumb_path, "PNG")
    print(f"Generated hub thumbnail -> {thumb_path}")

    icon = Image.new('RGBA', (256, 256), (10, 18, 34, 255))
    ig = ImageDraw.Draw(icon)
    ig.rounded_rectangle([8, 8, 248, 248], radius=52, fill=(14, 24, 46, 255), outline=ACC_INDIGO, width=4)
    ig.text((128, 106), "BM·CND", font=get_font(34, 'black'), fill=ACC_CYAN, anchor='mm')
    ig.text((128, 168), "WEB · 3D", font=get_font(20, 'bold'), fill=TEXT_WHITE, anchor='mm')
    icon_path = os.path.join(ROOT_DIR, "assets", "agency_web_3d_app_icon.png")
    icon.save(icon_path, "PNG")
    print(f"Generated app icon -> {icon_path}")

if __name__ == '__main__':
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()
    make_slide_05()
    # Preserve unified hub thumbnails built by build_unified_hub_thumbnails.py

    pdf_path = os.path.join(BASE_DIR, "BMSoft_CND_Agency_UXUI_3D_Portfolio.pdf")
    slides = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert('RGB') for i in range(1, TOTAL_SLIDES + 1)]
    slides[0].save(pdf_path, save_all=True, append_images=slides[1:], resolution=100.0)
    print(f"Successfully compiled {len(slides)} slides -> {pdf_path}")
