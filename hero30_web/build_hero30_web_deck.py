import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT, "hero30_web")
SLICE_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
HUB_ASSETS = os.path.join(ROOT, "assets")
os.makedirs(OUT_DIR, exist_ok=True)

# Hero30 Bespoke Theme Palette — Oriental Wuxia Ink-Obsidian & Imperial Bronze
BG_DARK = (18, 13, 11)          # #120D0B Wuxia Ink Dark
CARD_DARK = (31, 22, 18)        # #1F1612 Bronze Lacquer Card
SURFACE_DARK = (44, 32, 25)     # #2C2019 Elevated Bronze
BORDER_DARK = (78, 56, 42)      # #4E382A Antique Bronze Border
GOLD = (245, 166, 35)           # #F5A623
CYAN = (0, 210, 255)            # #00D2FF
CRIMSON = (239, 68, 68)
EMERALD = (16, 185, 129)
TEXT_MAIN = (248, 250, 252)
TEXT_SUB = (180, 195, 216)
TEXT_MUTED = (120, 140, 168)

TOTAL_SLIDES = 4


def get_font(size, weight='bold'):
    candidates = {
        'black': ["Pretendard-Black.ttf", "Pretendard-ExtraBold.ttf", "malgunbd.ttf"],
        'bold': ["Pretendard-Bold.ttf", "malgunbd.ttf"],
        'semibold': ["Pretendard-SemiBold.ttf", "Pretendard-Bold.ttf", "malgunbd.ttf"],
        'medium': ["Pretendard-Medium.ttf", "malgun.ttf"],
        'regular': ["Pretendard-Regular.ttf", "malgun.ttf"],
    }
    font_paths = [r"C:\Windows\Fonts", r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts", os.path.join(ROOT, "assets", "fonts")]
    for fn in candidates.get(weight, candidates['regular']):
        for d in font_paths:
            fp = os.path.join(d, fn)
            if os.path.exists(fp):
                try:
                    return ImageFont.truetype(fp, int(round(size * 1.33)))
                except Exception:
                    pass
    return ImageFont.load_default()


def wrap_text(text, font, max_w, draw):
    lines = []
    for para in text.split('\n'):
        words = para.split(' ')
        cur = ""
        for w in words:
            test = f"{cur} {w}".strip()
            if draw.textlength(test, font=font) <= max_w:
                cur = test
            else:
                if cur:
                    lines.append(cur)
                cur = w
        if cur:
            lines.append(cur)
    return lines


def new_dark_canvas():
    base = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([1060, -180, 2120, 680], fill=(245, 166, 35, 36))
    gd.ellipse([-240, 600, 620, 1280], fill=(220, 72, 52, 22))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img = Image.alpha_composite(base, glow).convert("RGB")
    return img, ImageDraw.Draw(img)


def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, bg=(46, 34, 12), border=GOLD, text_col=GOLD, pad_x=12, height=26):
    tw = draw.textlength(text, font=font)
    bw = int(round(tw + pad_x * 2))
    x1, x2 = (left_x, left_x + bw) if left_x is not None else (int(cx - bw // 2), int(cx + bw // 2))
    y1, y2 = int(cy - height // 2), int(cy + height // 2)
    draw.rounded_rectangle([x1, y1, x2, y2], radius=height // 2, fill=bg, outline=border, width=1)
    draw.text(((x1 + x2) // 2, cy), text, font=font, fill=text_col, anchor='mm')
    return bw


def draw_standard_header(draw, pill_text, title_w, title_accent, subtitle):
    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text=pill_text, font=get_font(10.5, 'bold'), pad_x=12, height=26)
    rb_txt = "HERO30 PARALLAX WEB"
    rb_f = get_font(10, 'bold')
    rb_w = int(round(draw.textlength(rb_txt, font=rb_f) + 28))
    draw_pill(draw, left_x=1820 - rb_w, cy=78, text=rb_txt, font=rb_f,
              bg=GOLD, border=GOLD, text_col=(18, 13, 11), pad_x=14, height=26)
    f_t = get_font(31, 'bold')
    tw_clean = title_w.rstrip()
    if tw_clean.endswith("|") or tw_clean.endswith("·") or tw_clean.endswith(":"):
        left_part = tw_clean[:-1].rstrip()
        wl = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_MAIN)
        sep_x = int(round(100 + wl + 16))
        draw.line([(sep_x, 124), (sep_x, 152)], fill=(120, 88, 64), width=2)
        draw.text((sep_x + 16, 118), title_accent.lstrip(), font=f_t, fill=GOLD)
    else:
        wl = draw.textlength(title_w, font=f_t)
        draw.text((100, 118), title_w, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + wl, 118), title_accent, font=f_t, fill=GOLD)
    draw.text((100, 168), subtitle, font=get_font(14, 'regular'), fill=TEXT_SUB)


def draw_standard_footer(draw, page_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_DARK, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "HERO30 · INTERACTIVE WEB"
    draw.text((100, 1018), brand, font=f_b, fill=GOLD)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   넥슨코리아 영웅시대30 공식 포털 UX/UI", font=get_font(10.5, 'medium'), fill=TEXT_MUTED)
    draw.text((1060, 1018), "Data-Driven Flash AS3.0 · 3-Layer Z-Axis Parallax Scroll", font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='mt')
    draw.text((1820, 1018), f"PAGE {page_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')


def paste_clean_screen(base_img, draw, img_name, x, y, w, h, radius=11, border_col=(56, 78, 110)):
    im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
    sc = min(w / im.width, h / im.height)
    iw, ih = int(round(im.width * sc)), int(round(im.height * sc))
    px = x + (w - iw) // 2
    py = y + (h - ih) // 2
    res = im.resize((iw, ih), Image.Resampling.LANCZOS)
    mask = Image.new("L", (iw, ih), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=radius, fill=255)
    base_img.paste(res, (px, py), mask)
    draw.rounded_rectangle([px, py, px + iw - 1, py + ih - 1], radius=radius, outline=border_col, width=1)
    return px, py, iw, ih


def make_browser_mockup(img_name, screen_w, screen_h):
    im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
    screen = im.resize((screen_w, screen_h), Image.Resampling.LANCZOS)
    bezel = 10
    top_bar = 26
    pw, ph = screen_w + bezel * 2, screen_h + bezel * 2 + top_bar
    pad = 40
    ss = 2
    cw, ch = (pw + pad * 2) * ss, (ph + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox, oy, bw_s, bh_s = pad * ss, pad * ss, pw * ss, ph * ss

    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([ox + 6 * ss, oy + 14 * ss, ox + bw_s + 6 * ss, oy + bh_s + 14 * ss],
                                         radius=16 * ss, fill=(0, 0, 0, 150))
    sh = sh.filter(ImageFilter.GaussianBlur(15 * ss))
    canvas = Image.alpha_composite(canvas, sh)
    d = ImageDraw.Draw(canvas)

    d.rounded_rectangle([ox, oy, ox + bw_s, oy + bh_s], radius=16 * ss,
                        fill=(18, 26, 40, 255), outline=(88, 114, 148, 255), width=2 * ss)
    for idx, col in enumerate([(239, 68, 68, 255), (245, 158, 11, 255), (16, 185, 129, 255)]):
        dx = ox + (16 + idx * 14) * ss
        dy = oy + 13 * ss
        d.ellipse([dx, dy, dx + 8 * ss, dy + 8 * ss], fill=col)

    sc_2x = screen.resize((screen_w * ss, screen_h * ss), Image.Resampling.LANCZOS)
    mask = Image.new("L", (screen_w * ss, screen_h * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, screen_w * ss - 1, screen_h * ss - 1], radius=8 * ss, fill=255)
    canvas.paste(sc_2x, (ox + bezel * ss, oy + (bezel + top_bar) * ss), mask)
    return canvas.resize((pw + pad * 2, ph + pad * 2), Image.Resampling.LANCZOS)


# =========================================================
# SLIDE 01: Hero Cover (Standard Flagship + Compact Aligned Browser + Carousel)
# =========================================================
def make_slide_01():
    img = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([960, -140, 2060, 860], fill=(245, 166, 35, 32))
    gd.ellipse([1220, 440, 2040, 1140], fill=(0, 210, 255, 24))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)

    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text="INTERACTIVE WEB · PARALLAX CASE STUDY", font=get_font(10.5, 'bold'), pad_x=14, height=26)
    draw.text((1820, 78), "인터랙티브 웹 UX/UI · Flash AS3.0 Parallax · 넥슨코리아", font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 146), "HERO30 · DATA-DRIVEN PARALLAX WEB", font=get_font(12, 'bold'), fill=CYAN)
    f_hero = get_font(30, 'black')
    h1 = "Z축 깊이로 살아 움직이는 "
    h2 = "영웅시대30 공식 포털."
    w1 = draw.textlength(h1, font=f_hero)
    draw.text((100, 184), h1, font=f_hero, fill=TEXT_MAIN)
    draw.text((100 + w1, 184), h2, font=f_hero, fill=GOLD)

    draw.text((100, 252), "비주얼 임팩트와 프로모션 주목도를 극대화하기 위해 메인 비주얼 영역에", font=get_font(12.5, 'regular'), fill=TEXT_SUB)
    draw.text((100, 280), "DATA 기반 Flash AS3.0 3-Layer Parallax Scroll 애니메이션과 롤링 엔진을 직접 개발 적용", font=get_font(12.5, 'regular'), fill=TEXT_SUB)

    features = [
        ("01", "3-Layer Z축", "배경 · 파티클 · 캐릭터 다층 깊이 분리", "Z-Axis Depth",
         "Z축 가장 먼 배경부터 1Depth 발광 파티클, 2Depth 전경 캐릭터까지 3단 레이어로 분리 설계했습니다."),
        ("02", "속도차 모션", "오른쪽→왼쪽 시차(Parallax) 스크롤 연출", "Parallax Motion",
         "각 레이어의 이동 속도와 시간차를 다르게 제어해 정적인 웹 배너를 살아있는 애니메이션처럼 구현했습니다."),
        ("03", "DATA 롤링", "썸네일 리스트 데이터 연동 순차 롤링", "Data-Driven Engine",
         "하단 프로모션 썸네일 데이터(김설희·빅3이벤트·지옥문)에 따라 비주얼이 자동 전환되는 운영 구조를 구축했습니다."),
        ("04", "전환 최적화", "메인 비주얼과 GAME START CTA 직결", "Conversion UX",
         "화려한 패럴랙스 연출 직하단에 썸네일 전환 탭과 대형 GAME START 버튼을 배치해 실행 전환율을 극대화했습니다."),
    ]
    fy = 342
    for num, badge, title, eng, desc in features:
        draw.text((100, fy + 10), num, font=get_font(10.5, 'black'), fill=GOLD, anchor='lm')
        bw = draw_pill(draw, left_x=136, cy=fy + 10, text=badge, font=get_font(9.2, 'bold'), pad_x=10, height=22)
        tx = 136 + bw + 14
        draw.text((tx, fy + 10), title, font=get_font(12.3, 'bold'), fill=TEXT_MAIN, anchor='lm')
        tw = draw.textlength(title, font=get_font(12.3, 'bold'))
        draw.text((tx + tw + 10, fy + 10), f"· {eng}", font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='lm')
        draw.text((136, fy + 38), desc, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
        draw.line([(100, fy + 76), (860, fy + 76)], fill=(22, 34, 56), width=1)
        fy += 96

    # Right Hero: Sleek Browser Mockup (Main Portal) + Layered Depth Showcase below
    browser = make_browser_mockup("hero30_main_portal.png", 740, 250)  # body 760x296
    img.alpha_composite(browser, (944, 152))

    # Crisp 3-Layer Depth Preview Cards neatly aligned beneath browser (x=984..1744)
    img = img.convert("RGB")
    draw = ImageDraw.Draw(img)
    paste_clean_screen(img, draw, "hero30_thumb_carousel.png", 984, 512, 760, 124, radius=10, border_col=GOLD)
    draw.text((1364, 650), "▲ DATA 연동 프로모션 썸네일 롤링 바 (김설희 · 빅3이벤트 · 지옥문)", font=get_font(9.8, 'semibold'), fill=GOLD, anchor='mt')

    layers = [("Z-01 BG", "layer_01_bg.png"), ("Z-02 1DEPTH", "layer_02_particles.png"), ("Z-03 2DEPTH", "layer_03_character.png")]
    lw_s = 240
    for i, (lt, fn) in enumerate(layers):
        lx = 984 + i * (lw_s + 20)
        draw.rounded_rectangle([lx, 682, lx + lw_s, 796], radius=10, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, lx + 8, 690, lw_s - 16, 76, radius=7, border_col=(46, 72, 108))
        draw.text((lx + lw_s // 2, 780), lt, font=get_font(8.8, 'bold'), fill=CYAN, anchor='mm')

    # Bottom 4-Column Summary Strip
    by1, by2 = 824, 948
    draw.rounded_rectangle([100, by1, 1820, by2], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    summary_cols = [
        ("담당 역할", "UX/UI 디자인 · AS3.0 모션 100%", "포털 레이아웃 · 3-Layer 패럴랙스 설계 및 애니메이션 구현"),
        ("소속 / 플랫폼", "넥슨코리아 · PC 공식 포털", "영웅시대30 공식 웹사이트 메인 비주얼 & 프로모션 허브"),
        ("핵심 기술", "DATA 기반 Flash AS3.0 Parallax", "Z축 3단 시차 스크롤 · 데이터 기반 순차 롤링 아키텍처"),
        ("핵심 성과", "프로모션 주목도 & 운영 효율화", "코드 수정 없이 썸네일 데이터 등록만으로 신규 이벤트 롤링"),
    ]
    col_w = 1720 // 4
    for i, (k, v, s) in enumerate(summary_cols):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, by1 + 22), (cx, by2 - 22)], fill=BORDER_DARK, width=1)
        draw.text((cx + 28, by1 + 22), k, font=get_font(9.5, 'bold'), fill=GOLD)
        draw.text((cx + 28, by1 + 50), v, font=get_font(12.2, 'bold'), fill=TEXT_MAIN)
        draw.text((cx + 28, by1 + 84), s, font=get_font(9.5, 'regular'), fill=TEXT_MUTED)

    draw_standard_footer(draw, 1)
    img.save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated hero30_web slide_01.png")

    # Hub Thumbnail & App Icon
    hub = Image.new("RGBA", (1200, 760), (0, 0, 0, 0))
    hb = make_browser_mockup("hero30_main_portal.png", 980, 332)
    hub.alpha_composite(hb, (70, 88))
    # Floating 2Depth Character card overlapping bottom-right cleanly
    hc = make_browser_mockup("hero30_thumb_carousel.png", 700, 114)
    hub.alpha_composite(hc, (210, 488))
    hub.save(os.path.join(HUB_ASSETS, "hero30_web_clean_devices.png"), "PNG")

    ico = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    idraw = ImageDraw.Draw(ico)
    idraw.rounded_rectangle([8, 8, 248, 248], radius=56, fill=(14, 18, 28, 255), outline=(245, 166, 35, 255), width=6)
    idraw.rounded_rectangle([24, 24, 232, 232], radius=44, fill=(24, 30, 44, 255))
    idraw.text((128, 106), "H30", font=get_font(62, 'black'), fill=GOLD, anchor='mm')
    idraw.text((128, 184), "PARALLAX", font=get_font(14, 'bold'), fill=CYAN, anchor='mm')
    ico.save(os.path.join(HUB_ASSETS, "hero30_web_app_icon.png"), "PNG")
    print("Generated Hero30 Web hub thumbnail & app icon")


# =========================================================
# SLIDE 02: Interactive UX Strategy & Data-Driven Rolling Architecture
# =========================================================
def make_slide_02():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "02  인터랙티브 UX 전략 & 아키텍처",
        "정적인 배너를 살아있는 무대로, ", "DATA 기반 Parallax 롤링 아키텍처",
        "신규 프로모션마다 통이미지를 교체하던 기존 포털의 한계를 극복하고, 3단 깊이 시차 모션과 데이터 기반 롤링 구조를 설계했습니다."
    )

    cards = [
        ("CHALLENGE 01", "정적 프로모션 배너의 낮은 주목도",
         "대형 MMORPG 런칭·CBT 이벤트 시 정적인 통이미지 배너만으로는 무협 세계관의 역동성과 클릭 유도가 부족했습니다.", CRIMSON),
        ("SOLUTION 02", "Z축 3단 시차(Parallax) 모션 도입",
         "Background → 1Depth(빛 파티클) → 2Depth(캐릭터) 3개 레이어에 서로 다른 이동 속도와 시간차를 부여해 입체감을 극대화했습니다.", GOLD),
        ("OPERATION 03", "DATA 기반 자동 롤링 운영 구조",
         "Flash AS3.0 데이터 구조를 설계해 하단 썸네일 리스트에 신규 프로모션을 등록하면 순차 롤링과 패럴랙스가 자동 동작합니다.", CYAN),
    ]
    cw = 556
    for i, (tag, tt, ds, col) in enumerate(cards):
        cx = 100 + i * (cw + 26)
        draw.rounded_rectangle([cx, 216, cx + cw, 456], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([cx, 216, cx + cw, 221], radius=3, fill=col)
        draw.text((cx + 26, 242), tag, font=get_font(9.5, 'bold'), fill=col)
        draw.text((cx + 26, 272), tt, font=get_font(16, 'bold'), fill=TEXT_MAIN)
        ty = 318
        for l in wrap_text(ds, get_font(10.8, 'regular'), cw - 52, draw):
            draw.text((cx + 26, ty), l, font=get_font(10.8, 'regular'), fill=TEXT_SUB)
            ty += 25

    # Bottom Motion Timeline Diagram
    draw.rounded_rectangle([100, 484, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw = draw_pill(draw, left_x=128, cy=522, text="MOTION VELOCITY TIMELINE", font=get_font(9.5, 'bold'), pad_x=12, height=24)
    draw.text((128 + bw + 14, 522), "Z축 깊이별 이동 속도차(Velocity Curve) 및 썸네일 순차 롤링 메커니즘", font=get_font(12.2, 'bold'), fill=TEXT_MAIN, anchor='lm')

    tracks = [
        ("LAYER 01 · BACKGROUND (Z-Far)", "가장 느린 속도 (0.35x) · 원경 숲 배경이 우→좌로 부드럽게 슬라이드", 0.42, (94, 128, 168)),
        ("LAYER 02 · 1DEPTH PARTICLES (Z-Mid)", "중간 속도 (0.68x) · 청록빛 발광 파티클이 부유하며 공간 깊이감 형성", 0.68, CYAN),
        ("LAYER 03 · 2DEPTH CHARACTER (Z-Near)", "가장 빠른 속도 (1.0x) · 메인 캐릭터가 역동적으로 안착하며 시선 집중", 0.94, GOLD),
    ]
    ty = 576
    for lbl, desc, ratio, col in tracks:
        draw.rounded_rectangle([128, ty, 1792, ty + 96], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.text((152, ty + 20), lbl, font=get_font(11, 'bold'), fill=col)
        draw.text((152, ty + 52), desc, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
        # Velocity bar on right
        bx1, bx2 = 1040, 1760
        draw.rounded_rectangle([bx1, ty + 34, bx2, ty + 62], radius=14, fill=BG_DARK, outline=BORDER_DARK, width=1)
        fill_x = int(bx1 + (bx2 - bx1) * ratio)
        draw.rounded_rectangle([bx1, ty + 34, fill_x, ty + 62], radius=14, fill=col)
        draw.text((fill_x - 14, ty + 48), f"{int(ratio*100)}% Speed", font=get_font(9.2, 'black'), fill=BG_DARK, anchor='rm')
        ty += 116

    draw_standard_footer(draw, 2)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated hero30_web slide_02.png")


# =========================================================
# SLIDE 03: 3-Layer Z-Axis Parallax Decomposition & Carousel Sync
# =========================================================
def make_slide_03():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "03  3-Layer Parallax 레이어 분해",
        "Background · 1Depth · 2Depth, ", "Z축 3단 레이어 분해 & 롤링 연동",
        "실제 영웅시대30 공식 포털에 적용된 3개 분리 레이어와 하단 썸네일 캐러셀 연동 구조를 한눈에 확인할 수 있도록 분해했습니다."
    )

    # Left: Assembled Portal + Carousel Sync (x=100..1040)
    draw.rounded_rectangle([100, 214, 1040, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw = draw_pill(draw, left_x=124, cy=248, text="COMPOSITED PORTAL VIEW", font=get_font(9.5, 'bold'), pad_x=12, height=22)
    draw.text((124 + bw + 14, 248), "3개 레이어 합성 결과 + 하단 썸네일 연동", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')

    paste_clean_screen(img, draw, "hero30_main_portal.png", 124, 282, 892, 310, radius=12, border_col=GOLD)
    # Upward link arrows
    draw.polygon([(570, 608), (558, 626), (582, 626)], fill=GOLD)
    draw.polygon([(570, 628), (558, 646), (582, 646)], fill=CYAN)

    paste_clean_screen(img, draw, "hero30_thumb_carousel.png", 160, 658, 820, 146, radius=10, border_col=CYAN)
    draw.rounded_rectangle([124, 828, 1016, 938], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
    draw.text((148, 848), "DATA 연동 썸네일 롤링 인터랙션", font=get_font(11.2, 'bold'), fill=GOLD)
    draw.text((148, 878), "• 썸네일 리스트(김설희 · 빅3이벤트 · 지옥문) 클릭 또는 타이머에 따라 3개 레이어가 순차 시차 이동", font=get_font(10.2, 'regular'), fill=TEXT_SUB)
    draw.text((148, 904), "• 우측 고정 GAME START CTA와 상단 GNB는 유지해 탐색 안정성과 게임 실행 전환율을 확보", font=get_font(10.2, 'regular'), fill=TEXT_SUB)

    # Right: 3 Decomposed Depth Layers (x=1066..1820)
    rx, rw = 1066, 754
    draw.rounded_rectangle([rx, 214, rx + rw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw2 = draw_pill(draw, left_x=rx + 24, cy=248, text="Z-AXIS 3-LAYER DECOMPOSITION", font=get_font(9.5, 'bold'),
                    bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=12, height=22)

    layers = [
        ("LAYER 01 · BACKGROUND IMAGE", "Z축 최원경 무협 숲 배경 · 가장 느린 패럴랙스 스크롤", "layer_01_bg.png", (148, 163, 184)),
        ("LAYER 02 · 1DEPTH PARTICLES", "중간 깊이 발광 파티클 · 몽환적 공간 깊이감 연출", "layer_02_particles.png", CYAN),
        ("LAYER 03 · 2DEPTH CHARACTER", "최전경 핵심 캐릭터 · 가장 빠른 속도로 역동적 안착", "layer_03_character.png", GOLD),
    ]
    ly = 282
    for title, desc, fn, col in layers:
        draw.rounded_rectangle([rx + 24, ly, rx + rw - 24, ly + 206], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.text((rx + 42, ly + 16), title, font=get_font(10.5, 'bold'), fill=col)
        draw.text((rx + 42, ly + 40), desc, font=get_font(9.6, 'regular'), fill=TEXT_SUB)
        paste_clean_screen(img, draw, fn, rx + 42, ly + 66, rw - 84, 126, radius=8, border_col=col)
        ly += 224

    draw_standard_footer(draw, 3)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated hero30_web slide_03.png")


# =========================================================
# SLIDE 04: Outcomes & STAR Retrospective
# =========================================================
def make_slide_04():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "04  OUTCOMES & RETROSPECTIVE",
        "Outcomes & STAR |", "영웅시대30 인터랙티브 웹 성과 및 회고",
        "디자인 감각과 Flash AS3.0 데이터 기반 인터랙션 구현 역량을 결합해 프로모션 포털의 시각적 임팩트와 운영 확장성을 높인 회고입니다."
    )

    kpis = [
        ("OWNERSHIP", GOLD, "100%", "포털 UI부터 AS3.0 모션까지 단독 수행"),
        ("PARALLAX", CYAN, "3-Layer", "배경·파티클·캐릭터 Z축 속도차 분리"),
        ("ARCHITECTURE", EMERALD, "DATA", "썸네일 데이터 등록만으로 즉시 롤링"),
        ("CONVERSION", (139, 61, 255), "1-Click", "메인 비주얼 직하단 GAME START 직결"),
    ]
    kw, kg = 412, 24
    for i, (lbl, col, val, sub) in enumerate(kpis):
        kx = 100 + i * (kw + kg)
        draw.rounded_rectangle([kx, 212, kx + kw, 348], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([kx + 26, 238, kx + 54, 244], radius=3, fill=col)
        draw.text((kx + 64, 241), lbl, font=get_font(10.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((kx + 26, 260), val, font=get_font(30, 'black'), fill=TEXT_MAIN)
        draw.text((kx + 26, 314), sub, font=get_font(10.8, 'medium'), fill=TEXT_SUB)

    # Middle Before -> After Contrast
    draw.rounded_rectangle([100, 372, 932, 628], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · STATIC BANNER", font=get_font(10, 'bold'),
                     bg=SURFACE_DARK, border=BORDER_DARK, text_col=TEXT_SUB, pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "정적 이미지 배너 · 매번 플래시 재수정 공수", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for j, (k, v) in enumerate([
        ("비주얼 몰입", "정적 배너 교체 방식으로는 무협 액션 특유의 입체감 전달 한계"),
        ("운영 공수", "신규 프로모션마다 플래시 원본 전체를 재수정·재배포하는 비효율"),
        ("실행 전환", "프로모션 탐색 영역과 게임 실행(GAME START) 동선 분리"),
    ]):
        ry = 446 + j * 54
        draw.line([(128, ry), (904, ry)], fill=BORDER_DARK, width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((240, ry + 26), v, font=get_font(11.5, 'regular'), fill=TEXT_SUB, anchor='lm')

    draw.ellipse([936, 478, 984, 526], fill=GOLD)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(18, 13, 11), anchor='mm')

    draw.rounded_rectangle([988, 372, 1820, 628], radius=18, fill=(38, 26, 16), outline=GOLD, width=2)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · DATA-DRIVEN PARALLAX", font=get_font(10, 'bold'),
                     bg=GOLD, border=GOLD, text_col=(18, 13, 11), pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "Z축 3단 시차 스크롤 & 데이터 자동 롤링 엔진", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for j, (k, v) in enumerate([
        ("비주얼 몰입", "배경·파티클·캐릭터 3-Layer 속도차 Parallax로 영상급 임팩트 구현"),
        ("운영 공수", "코드 수정 없이 썸네일 리스트 데이터 등록만으로 신규 이벤트 즉시 롤링"),
        ("실행 전환", "비주얼 직하단 썸네일 탭 + 대형 GAME START CTA로 1-Click 직결"),
    ]):
        ry = 446 + j * 54
        draw.line([(1016, ry), (1792, ry)], fill=(78, 54, 32), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=GOLD, anchor='lm')
        draw.text((1128, ry + 26), v, font=get_font(11.5, 'semibold'), fill=TEXT_MAIN, anchor='lm')

    # Bottom 4-Col STAR Retrospective
    draw.rounded_rectangle([100, 652, 1820, 962], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'),
                     bg=GOLD, border=GOLD, text_col=(18, 13, 11), pad_x=12, height=24)
    draw.text((128 + bw_s + 14, 688), "시각적 임팩트와 데이터 기반 운영 효율을 동시에 해결한 핵심 회고", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=BORDER_DARK, width=1)

    stars = [
        ("01 · SITUATION", GOLD, "정적 배너 한계와 반복 수정 공수",
         "CBT·오픈기념 BIG 이벤트가 집중되는 포털에서 정적 배너는 주목도가 낮았고, 이벤트마다 플래시 전체를 재수정·재배포하는 운영 부담이 컸습니다."),
        ("02 · TASK", CYAN, "입체적 모션 + 데이터 자동 교체",
         "무협 세계관의 역동성을 살리는 인터랙티브 비주얼을 구현하면서도, 운영팀이 손쉽게 신규 이벤트를 교체할 수 있는 구조가 필요했습니다."),
        ("03 · ACTION", EMERALD, "3-Layer AS3.0 & DATA 롤링 구축",
         "배경·파티클·캐릭터 3단 레이어 속도차 Parallax Scroll과 하단 썸네일 리스트 데이터에 자동 연동되는 AS3.0 롤링 엔진을 직접 개발했습니다."),
        ("04 · RESULT", (139, 61, 255), "구현을 이해하는 디자이너 토대",
         "포털 몰입도와 운영 효율을 동시에 끌어올렸으며, 이후 반응형 웹·HTML/CSS·AI 코드 기반 프로토타이핑으로 이어지는 핵심 역량의 토대가 되었습니다."),
    ]
    sw = 398
    for idx, (st, col, shead, sdesc) in enumerate(stars):
        sx = 128 + idx * (sw + 24)
        draw.text((sx, 738), st, font=get_font(10.5, 'bold'), fill=col)
        draw.text((sx, 764), shead, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        ty = 798
        for l in wrap_text(sdesc, get_font(10.8, 'regular'), sw - 8, draw)[:5]:
            draw.text((sx, ty), l, font=get_font(10.8, 'regular'), fill=TEXT_SUB)
            ty += 22

    draw_standard_footer(draw, 4)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated hero30_web slide_04.png")


def main():
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()
    imgs = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert("RGB") for i in range(1, TOTAL_SLIDES + 1)]
    pdf_path = os.path.join(BASE_DIR, "Hero30_Interactive_Web_Portfolio.pdf")
    imgs[0].save(pdf_path, save_all=True, append_images=imgs[1:], resolution=100.0)
    print(f"Compiled {TOTAL_SLIDES}p PDF -> {pdf_path}")


if __name__ == "__main__":
    main()
