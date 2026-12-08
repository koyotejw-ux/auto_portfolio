import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT, "nexon_game_uxui")
SLICE_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
HUB_ASSETS = os.path.join(ROOT, "assets")
os.makedirs(OUT_DIR, exist_ok=True)

# NEXON & NDOORS Bespoke Theme Palette — Midnight Cobalt Studio Slate
BG_DARK = (9, 17, 28)           # #09111C Cobalt Midnight
CARD_DARK = (16, 28, 46)        # #101C2E Cobalt Card
SURFACE_DARK = (23, 39, 62)     # #17273E Elevated Cobalt
BORDER_DARK = (40, 64, 96)      # #284060 Cobalt Border
BORDER_GLOW = (0, 168, 255)
BLUE = (0, 168, 255)            # #00A8FF (Nexon Electric Blue)
LIME = (149, 201, 61)           # #95C93D (Nexon Accent Lime)
GOLD = (245, 183, 39)           # #F5B727
CRIMSON = (217, 78, 59)         # #D94E3B
VIOLET = (139, 61, 255)         # #8B3DFF
EMERALD = (16, 185, 129)        # #10B981
TEXT_MAIN = (248, 250, 252)
TEXT_SUB = (180, 195, 216)
TEXT_MUTED = (120, 140, 168)

TOTAL_SLIDES = 10


def get_font(size, weight='bold'):
    candidates = {
        'black': ["Pretendard-Black.ttf", "Pretendard-ExtraBold.ttf", "malgunbd.ttf"],
        'extrabold': ["Pretendard-ExtraBold.ttf", "Pretendard-Bold.ttf", "malgunbd.ttf"],
        'bold': ["Pretendard-Bold.ttf", "malgunbd.ttf"],
        'semibold': ["Pretendard-SemiBold.ttf", "Pretendard-Bold.ttf", "malgunbd.ttf"],
        'medium': ["Pretendard-Medium.ttf", "malgun.ttf"],
        'regular': ["Pretendard-Regular.ttf", "malgun.ttf"],
    }
    font_paths = [
        r"C:\Windows\Fonts",
        r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts",
        os.path.join(ROOT, "assets", "fonts"),
    ]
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


def new_dark_canvas(ambient=True):
    base = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    if ambient:
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse([1080, -180, 2120, 680], fill=(0, 168, 255, 32))
        gd.ellipse([-240, 600, 620, 1280], fill=(149, 201, 61, 20))
        glow = glow.filter(ImageFilter.GaussianBlur(95))
        base = Image.alpha_composite(base, glow)
    img = base.convert("RGB")
    draw = ImageDraw.Draw(img)
    return img, draw


def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=12, height=26):
    tw = draw.textlength(text, font=font)
    bw = int(round(tw + pad_x * 2))
    if left_x is not None:
        x1, x2 = left_x, left_x + bw
    else:
        x1, x2 = int(cx - bw // 2), int(cx + bw // 2)
    y1, y2 = int(cy - height // 2), int(cy + height // 2)
    draw.rounded_rectangle([x1, y1, x2, y2], radius=height // 2, fill=bg, outline=border, width=1)
    draw.text(((x1 + x2) // 2, cy), text, font=font, fill=text_col, anchor='mm')
    return bw


def draw_standard_header(draw, pill_text, title_white, title_accent, subtitle, accent_col=BLUE):
    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text=pill_text, font=get_font(10.5, 'bold'),
              bg=(10, 38, 66), border=BLUE, text_col=BLUE, pad_x=12, height=26)
    rb_txt = "NEXON GAME UX/UI"
    rb_f = get_font(10, 'bold')
    rb_w = int(round(draw.textlength(rb_txt, font=rb_f) + 28))
    draw_pill(draw, left_x=1820 - rb_w, cy=78, text=rb_txt, font=rb_f,
              bg=accent_col, border=accent_col, text_col=(10, 18, 30), pad_x=14, height=26)

    f_t = get_font(31, 'bold')
    tw_clean = title_white.rstrip()
    if tw_clean.endswith("|") or tw_clean.endswith("·") or tw_clean.endswith(":"):
        left_part = tw_clean[:-1].rstrip()
        w_l = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_MAIN)
        sep_x = int(round(100 + w_l + 16))
        draw.line([(sep_x, 124), (sep_x, 152)], fill=(71, 95, 130), width=2)
        draw.text((sep_x + 16, 118), title_accent.lstrip(), font=f_t, fill=accent_col)
    else:
        w_l = draw.textlength(title_white, font=f_t)
        draw.text((100, 118), title_white, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + w_l, 118), title_accent, font=f_t, fill=accent_col)
    draw.text((100, 168), subtitle, font=get_font(14, 'regular'), fill=TEXT_SUB)


def draw_standard_footer(draw, page_num, total=TOTAL_SLIDES):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_DARK, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "NEXON & NDOORS · GAME UX/UI/3D"
    draw.text((100, 1018), brand, font=f_b, fill=BLUE)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   영웅시대30 · OX? OX! · B Project 3D · SRPG",
              font=get_font(10.5, 'medium'), fill=TEXT_MUTED)
    draw.text((1060, 1018), "PC MMORPG 리브랜딩 · Unity3D UGUI · 3D 아트워크  |  2010.10 – 2015.12",
              font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='mt')
    draw.text((1820, 1018), f"PAGE {page_num:02d} / {total:02d}",
              font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')


def paste_clean_screen(base_img, draw, img_name, x, y, w, h, radius=11, border_col=(46, 72, 108)):
    p = os.path.join(SLICE_DIR, img_name)
    im = Image.open(p).convert("RGB")
    sc = min(w / im.width, h / im.height)
    iw, ih = int(round(im.width * sc)), int(round(im.height * sc))
    px = x + (w - iw) // 2
    py = y + (h - ih) // 2

    res = im.resize((iw, ih), Image.Resampling.LANCZOS)
    mask = Image.new('L', (iw, ih), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=radius, fill=255)
    base_img.paste(res, (px, py), mask)
    draw.rounded_rectangle([px, py, px + iw - 1, py + ih - 1], radius=radius, outline=border_col, width=1)
    return px, py, iw, ih


def make_landscape_phone_mockup(img_name, screen_w, screen_h):
    im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
    screen = im.resize((screen_w, screen_h), Image.Resampling.LANCZOS)
    bezel_x, bezel_y = 24, 13
    pw, ph = screen_w + bezel_x * 2, screen_h + bezel_y * 2
    pad = 44
    ss = 2
    cw, ch = (pw + pad * 2) * ss, (ph + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox, oy, bw_s, bh_s = pad * ss, pad * ss, pw * ss, ph * ss
    r_out, r_in = 32 * ss, 18 * ss

    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([ox + 6 * ss, oy + 16 * ss, ox + bw_s + 6 * ss, oy + bh_s + 16 * ss],
                                         radius=r_out, fill=(0, 0, 0, 155))
    sh = sh.filter(ImageFilter.GaussianBlur(16 * ss))
    canvas = Image.alpha_composite(canvas, sh)
    d = ImageDraw.Draw(canvas)

    # Top buttons
    d.rounded_rectangle([ox + 100 * ss, oy - 4 * ss, ox + 158 * ss, oy + 4 * ss], radius=3 * ss, fill=(70, 88, 114, 255))
    d.rounded_rectangle([ox + 170 * ss, oy - 4 * ss, ox + 228 * ss, oy + 4 * ss], radius=3 * ss, fill=(70, 88, 114, 255))
    # Metallic chassis
    d.rounded_rectangle([ox, oy, ox + bw_s, oy + bh_s], radius=r_out,
                        fill=(22, 30, 44, 255), outline=(92, 116, 150, 255), width=2 * ss)
    d.rounded_rectangle([ox + 4 * ss, oy + 4 * ss, ox + bw_s - 4 * ss, oy + bh_s - 4 * ss], radius=r_out - 4 * ss,
                        fill=(8, 12, 20, 255), outline=(38, 52, 74, 255), width=1 * ss)
    # Camera/speaker left
    cam_x, cam_y = ox + 12 * ss, oy + bh_s // 2
    d.rounded_rectangle([cam_x - 3 * ss, cam_y - 22 * ss, cam_x + 3 * ss, cam_y + 10 * ss], radius=3 * ss, fill=(32, 44, 62, 255))
    d.ellipse([cam_x - 5 * ss, cam_y + 16 * ss, cam_x + 5 * ss, cam_y + 26 * ss], fill=(18, 36, 58, 255), outline=(64, 96, 136, 255), width=1 * ss)

    sc_2x = screen.resize((screen_w * ss, screen_h * ss), Image.Resampling.LANCZOS)
    mask = Image.new("L", (screen_w * ss, screen_h * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, screen_w * ss - 1, screen_h * ss - 1], radius=r_in, fill=255)
    canvas.paste(sc_2x, (ox + bezel_x * ss, oy + bezel_y * ss), mask)
    return canvas.resize((pw + pad * 2, ph + pad * 2), Image.Resampling.LANCZOS)


def make_pc_monitor_mockup(img_name, screen_w, screen_h):
    im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
    screen = im.resize((screen_w, screen_h), Image.Resampling.LANCZOS)
    bezel = 12
    top_bar = 22
    pw, ph = screen_w + bezel * 2, screen_h + bezel * 2 + top_bar
    pad = 40
    ss = 2
    cw, ch = (pw + pad * 2) * ss, (ph + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox, oy, bw_s, bh_s = pad * ss, pad * ss, pw * ss, ph * ss

    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([ox + 6 * ss, oy + 14 * ss, ox + bw_s + 6 * ss, oy + bh_s + 14 * ss],
                                         radius=16 * ss, fill=(0, 0, 0, 145))
    sh = sh.filter(ImageFilter.GaussianBlur(15 * ss))
    canvas = Image.alpha_composite(canvas, sh)
    d = ImageDraw.Draw(canvas)

    d.rounded_rectangle([ox, oy, ox + bw_s, oy + bh_s], radius=16 * ss,
                        fill=(18, 26, 40, 255), outline=(86, 112, 148, 255), width=2 * ss)
    # Window dots
    for idx, col in enumerate([(239, 68, 68, 255), (245, 158, 11, 255), (16, 185, 129, 255)]):
        dx = ox + (16 + idx * 14) * ss
        dy = oy + 12 * ss
        d.ellipse([dx, dy, dx + 8 * ss, dy + 8 * ss], fill=col)

    sc_2x = screen.resize((screen_w * ss, screen_h * ss), Image.Resampling.LANCZOS)
    mask = Image.new("L", (screen_w * ss, screen_h * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, screen_w * ss - 1, screen_h * ss - 1], radius=8 * ss, fill=255)
    canvas.paste(sc_2x, (ox + bezel * ss, oy + (bezel + top_bar) * ss), mask)
    return canvas.resize((pw + pad * 2, ph + pad * 2), Image.Resampling.LANCZOS)


# =========================================================
# SLIDE 01: Hero Cover (Standard Flagship + Compact Aligned PC + Mobile Mockups!)
# =========================================================
def make_slide_01():
    img = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([960, -140, 2060, 860], fill=(0, 168, 255, 34))
    gd.ellipse([1220, 440, 2040, 1140], fill=(149, 201, 61, 20))
    gd.ellipse([-160, 520, 560, 1180], fill=(139, 61, 255, 18))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)

    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text="GAME UX/UI · 3D CASE STUDY",
              font=get_font(10.5, 'bold'), bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=14, height=26)
    draw.text((1820, 78), "게임 UX/UI · 3D · BI  ·  PC / Android / iOS / Unity3D",
              font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 146), "NEXON KOREA & NDOORS · GAME UX/UI/3D", font=get_font(12, 'bold'), fill=LIME)
    f_hero = get_font(30, 'black')
    h1 = "장르와 플랫폼을 넘나드는 "
    h2 = "넥슨 게임 UX/UI · 3D."
    w_h1 = draw.textlength(h1, font=f_hero)
    draw.text((100, 184), h1, font=f_hero, fill=TEXT_MAIN)
    draw.text((100 + w_h1, 184), h2, font=f_hero, fill=BLUE)

    draw.text((100, 252), "넥슨코리아 & 엔도어즈에서 수행한 PC MMORPG 전면 리브랜딩부터 모바일 캐주얼 게임,", font=get_font(12.5, 'regular'), fill=TEXT_SUB)
    draw.text((100, 280), "Unity3D UGUI 인터랙션·애니메이션, 3D 캐릭터/배경 및 신규 SRPG·BI까지 풀 스코프 아카이브", font=get_font(12.5, 'regular'), fill=TEXT_SUB)

    features = [
        ("01", "PC MMORPG", "영웅시대30 한국 현지화 전면 리브랜딩", "PC Rebranding",
         "대만 원작 UI를 한국 정서에 맞게 재정의하고 전체 UI 가이드 표준화 및 대만 개발사 협업을 완수했습니다."),
        ("02", "모바일 캐주얼", "OX? OX! UX/UI · 인터랙션 · UGUI 직접 구현", "Mobile Casual",
         "전 연령층 친화 컨셉 정의부터 4단계 모션 애니메이션, Unity3D UGUI 프리팹 리소스화까지 100% 구현했습니다."),
        ("03", "3D 아트워크", "B Project 3D 캐릭터 · 배경 & 고유 애니메이션", "3D Modeling & Anim",
         "곤충 배틀 및 모바일 전략 시뮬레이션 V 게임의 3D 캐릭터·배경 모델링과 고유 애니메이션을 직접 개발했습니다."),
        ("04", "신규 시안·BI", "신규 SRPG 컨셉 UX/UI & 프로야구 2K BI", "Concept & BI",
         "하드코어 SRPG 전투·캐릭터 장비 UI 시안과 넥슨 '프로야구 2K' 브랜드 아이덴티티(BI)를 제작했습니다."),
    ]
    fy = 342
    for num, badge, title, eng, desc in features:
        draw.text((100, fy + 10), num, font=get_font(10.5, 'black'), fill=LIME, anchor='lm')
        bw = draw_pill(draw, left_x=136, cy=fy + 10, text=badge, font=get_font(9.2, 'bold'),
                       bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=10, height=22)
        tx = 136 + bw + 14
        draw.text((tx, fy + 10), title, font=get_font(12.3, 'bold'), fill=TEXT_MAIN, anchor='lm')
        tw = draw.textlength(title, font=get_font(12.3, 'bold'))
        draw.text((tx + tw + 10, fy + 10), f"· {eng}", font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='lm')
        draw.text((136, fy + 38), desc, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
        draw.line([(100, fy + 76), (860, fy + 76)], fill=(22, 34, 56), width=1)
        fy += 96

    # Right Hero: Compact Aligned PC Window (영웅시대30) + Landscape Mobile Phone (OX? OX!) with generous 4-side margins
    pc_mock = make_pc_monitor_mockup("hero30_world_lg.png", 510, 340)  # body 534x386
    img.alpha_composite(pc_mock, (1176, 128))  # phone x=1216..1750, y=168..554

    ox_mock = make_landscape_phone_mockup("ox_hero_combat.png", 560, 290)  # body 608x316
    img.alpha_composite(ox_mock, (932, 386))  # phone x=976..1584, y=430..746

    img = img.convert("RGB")
    draw = ImageDraw.Draw(img)

    # Bottom 4-Column Summary Strip
    by1, by2 = 824, 948
    draw.rounded_rectangle([100, by1, 1820, by2], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    summary_cols = [
        ("담당 역할", "PITBULL팀 과장 · GUI/UX·UI 100%", "PC·모바일 게임 UX/UI · UGUI 애니메이션 · 3D · BI"),
        ("진행 기간", "2010.10 – 2015.12 (5년 3개월)", "(주)넥슨코리아 & 엔도어즈 · 다수 신규 게임 프로젝트"),
        ("플랫폼 & 엔진", "PC · Android · iOS · Unity3D", "PC MMORPG · 모바일 캐주얼 · SRPG · 3D 모델링"),
        ("핵심 성과", "다장르 4대 프로젝트 100% 완수", "대만 현지화 리브랜딩 · UGUI 모션 · 3D 프로토타입"),
    ]
    col_w = 1720 // 4
    for i, (k, v, s) in enumerate(summary_cols):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, by1 + 22), (cx, by2 - 22)], fill=BORDER_DARK, width=1)
        draw.text((cx + 28, by1 + 22), k, font=get_font(9.5, 'bold'), fill=LIME)
        draw.text((cx + 28, by1 + 50), v, font=get_font(12.2, 'bold'), fill=TEXT_MAIN)
        draw.text((cx + 28, by1 + 84), s, font=get_font(9.5, 'regular'), fill=TEXT_MUTED)

    draw_standard_footer(draw, 1)
    img.save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")

    # Also build Hub Thumbnail & App Icon
    hub_canvas = Image.new("RGBA", (1200, 760), (0, 0, 0, 0))
    h_pc = make_pc_monitor_mockup("hero30_world_lg.png", 600, 396)
    h_ox = make_landscape_phone_mockup("ox_hero_combat.png", 640, 336)
    hub_canvas.alpha_composite(h_pc, (490, 12))
    hub_canvas.alpha_composite(h_ox, (18, 326))
    hub_out = os.path.join(HUB_ASSETS, "nexon_game_uxui_clean_devices.png")
    hub_canvas.save(hub_out, "PNG")
    print(f"Generated Hub Thumbnail -> {hub_out}")

    ico = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    idraw = ImageDraw.Draw(ico)
    idraw.rounded_rectangle([8, 8, 248, 248], radius=56, fill=(10, 22, 40, 255), outline=(0, 168, 255, 255), width=6)
    idraw.rounded_rectangle([24, 24, 232, 232], radius=44, fill=(15, 34, 60, 255))
    idraw.text((128, 108), "NX", font=get_font(66, 'black'), fill=BLUE, anchor='mm')
    idraw.text((128, 184), "GAME UX/UI", font=get_font(14, 'bold'), fill=LIME, anchor='mm')
    ico.save(os.path.join(HUB_ASSETS, "nexon_game_uxui_app_icon.png"), "PNG")
    print("Generated App Icon -> nexon_game_uxui_app_icon.png")


# =========================================================
# SLIDE 02: Multi-Genre Overview & Strategy
# =========================================================
def make_slide_02():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "02  프로젝트 개요 & 멀티 장르 전략",
        "PC MMORPG부터 모바일·3D·BI까지, ", "프로젝트 맞춤형 게임 UX/UI 전략",
        "넥슨코리아와 엔도어즈에서 개발된 다양한 장르의 신규 게임 특성과 타깃 유저층을 분석해, 각 프로젝트에 최적화된 시각 경험과 GUI 구조를 설계했습니다."
    )

    tracks = [
        ("TRACK 01 · PC MMORPG", "영웅시대30 전체 리브랜딩",
         "대만 원작 게임의 과도한 장식을 걷어내고 한국 유저 정서에 맞는 심플·볼륨·클린 GUI로 전면 개편 및 대만 개발사 협업.",
         ["Simple · Volume · Clean 컨셉", "UI 디자인 가이드 전 항목 문서화", "서버·캐릭터·월드 6대 핵심 화면"], BLUE),
        ("TRACK 02 · MOBILE CASUAL", "OX? OX! 캐주얼 퀴즈 게임",
         "전 연령층이 쉽게 친근해질 수 있는 아기자기한 GUI와 4단계 인터랙션 애니메이션, Unity3D UGUI 프리팹까지 100% 직접 구현.",
         ["Friendly · Pretty · Interesting", "4단계 빛·Glow·스케일 모션 직접 제작", "로그인·미니게임·순위·보상 6대 화면"], LIME),
        ("TRACK 03 · 3D & CONCEPT", "B Project 3D · SRPG · BI",
         "2D GUI를 넘어 3D 캐릭터·배경 모델링 및 고유 애니메이션 개발(B Project), 신규 SRPG 컨셉 UI 시안, 프로야구 2K BI 제작까지 확장.",
         ["곤충 배틀 & 전략 시뮬 V 3D 개발", "신규 SRPG 전투·캐릭터 상태 UI 시안", "프로야구 2K 공식 BI 아트워크"], GOLD),
    ]
    cw, ch, gap = 556, 396, 26
    for i, (tag, title, desc, bullets, accent) in enumerate(tracks):
        cx = 100 + i * (cw + gap)
        cy = 216
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + 5], radius=3, fill=accent)
        draw.text((cx + 28, cy + 30), tag, font=get_font(9.8, 'bold'), fill=accent)
        draw.text((cx + 28, cy + 60), title, font=get_font(17.5, 'bold'), fill=TEXT_MAIN)
        ty = cy + 104
        for l in wrap_text(desc, get_font(10.8, 'regular'), cw - 56, draw):
            draw.text((cx + 28, ty), l, font=get_font(10.8, 'regular'), fill=TEXT_SUB)
            ty += 24
        draw.rounded_rectangle([cx + 24, cy + 234, cx + cw - 24, cy + ch - 22], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        py = cy + 254
        for b in bullets:
            draw.text((cx + 40, py), f"•  {b}", font=get_font(10.5, 'medium'), fill=TEXT_MAIN)
            py += 34

    # Bottom Index Strip (4-Project Architecture Map)
    by = 640
    draw.rounded_rectangle([100, by, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=128, cy=by + 38, text="PORTFOLIO ARCHITECTURE", font=get_font(9.5, 'bold'),
              bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=12, height=24)
    draw.text((342, by + 38), "넥슨 & 엔도어즈 5년 3개월 멀티 장르 실무 아카이브 구성", font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    idx_cards = [
        ("CHAPTER 01 (p.03–05)", "영웅시대30 · PC MMORPG", "디자인 시스템(Simple·Volume·Clean), 대만→한국 리브랜딩 Before/After 및 6대 개발 화면", BLUE),
        ("CHAPTER 02 (p.06–08)", "OX? OX! · Mobile Casual", "전 연령 디자인 시스템, 4단계 인터랙션 애니메이션·UGUI 프리팹 및 6대 개발 화면", LIME),
        ("CHAPTER 03 (p.09)", "B Project 3D · SRPG · BI", "곤충 배틀·전략 시뮬 V 3D 캐릭터/배경, 신규 SRPG 컨셉 시안 및 프로야구 2K BI", GOLD),
        ("CHAPTER 04 (p.10)", "성과 지표 & STAR 회고", "해외 개발사 협업 리브랜딩 표준화 및 Unity3D 모션·3D 멀티 역량 회고", VIOLET),
    ]
    iw, ig = 394, 22
    for i, (ch_t, title, desc, col) in enumerate(idx_cards):
        ix = 128 + i * (iw + ig)
        iy = by + 76
        draw.rounded_rectangle([ix, iy, ix + iw, iy + 220], radius=14, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=ix + 18, cy=iy + 32, text=ch_t, font=get_font(8.8, 'bold'),
                  bg=BG_DARK, border=col, text_col=col, pad_x=9, height=22)
        draw.text((ix + 18, iy + 62), title, font=get_font(13.2, 'bold'), fill=TEXT_MAIN)
        ty = iy + 102
        for l in wrap_text(desc, get_font(10.2, 'regular'), iw - 36, draw):
            draw.text((ix + 18, ty), l, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
            ty += 23

    draw_standard_footer(draw, 2)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")


# =========================================================
# SLIDE 03: 영웅시대30 Design System (Simple · Volume · Clean)
# =========================================================
def make_slide_03():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "03  영웅시대30 디자인 시스템",
        "장식을 걷어낸 무협 MMORPG, ", "Simple · Volume · Clean 디자인 시스템",
        "게임 UI에 쉽게 몰입할 수 있도록 과도한 장식을 걷어내고 정돈된 심플함과 입체적 볼륨감을 구현한 영웅시대30 전용 GUI 시스템입니다."
    )

    lx, lw = 100, 840
    # 01. Colors
    draw.rounded_rectangle([lx, 214, lx + lw, 468], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 234), "01. CONCEPT & SEMANTIC COLOR SYSTEM", font=get_font(10, 'bold'), fill=BLUE)
    draw.text((lx + 26, 260), "Simple(정돈된 구조) · Volume(입체감) · Clean(높은 가독성) 기반 5대 기능별 포인트 컬러", font=get_font(11, 'medium'), fill=TEXT_SUB)

    swatches = [
        ("White", "기본 텍스트", "#FFFFFF", (255, 255, 255)),
        ("Crimson", "HP · 경고", "#D94E3B", CRIMSON),
        ("Lime", "스태미나 · 버프", "#95C93D", LIME),
        ("Blue", "MP · 스킬", "#3B82F6", (59, 130, 246)),
        ("Obsidian", "HUD 서피스", "#2E3A46", (46, 58, 70)),
    ]
    sw_w = 148
    for i, (sn, srole, shx, scol) in enumerate(swatches):
        sx = lx + 26 + i * (sw_w + 12)
        sy = 298
        draw.rounded_rectangle([sx, sy, sx + sw_w, sy + 148], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([sx + 10, sy + 10, sx + sw_w - 10, sy + 72], radius=8, fill=scol)
        draw.text((sx + 12, sy + 82), sn, font=get_font(10.5, 'bold'), fill=TEXT_MAIN)
        draw.text((sx + 12, sy + 104), srole, font=get_font(8.8, 'medium'), fill=TEXT_SUB)
        draw.text((sx + 12, sy + 124), shx, font=get_font(8.4, 'regular'), fill=TEXT_MUTED)

    # 02. Typography & System Spec
    draw.rounded_rectangle([lx, 488, lx + lw, 716], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 508), "02. TYPOGRAPHY & MMORPG HUD GUIDELINES", font=get_font(10, 'bold'), fill=BLUE)
    rows = [
        ("전용 자체 폰트", "영웅시대30 전용체", "서버선택 · 캐릭터 생성 · 문파 타이틀", GOLD),
        ("상태바 · 수치", "고대비 수치 표기", "HP 1222/1222  ·  MP 2444/2444  ·  LV.60", CRIMSON),
        ("채팅 · 퀘스트", "가독성 최적화 본문", "문파 알림 · 파티 대화 · 실시간 전투 로그", TEXT_MAIN),
        ("리브랜딩 원칙", "한국형 간결 프레임", "대만 원작의 복잡한 문양 제거 → 슬림 메탈 프레임", LIME),
    ]
    ty = 542
    for lbl, spec, sample, col in rows:
        draw.rounded_rectangle([lx + 24, ty, lx + lw - 24, ty + 36], radius=8, fill=SURFACE_DARK)
        draw.text((lx + 38, ty + 18), lbl, font=get_font(9.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((lx + 185, ty + 18), spec, font=get_font(9.2, 'medium'), fill=BLUE, anchor='lm')
        draw.text((lx + 355, ty + 18), sample, font=get_font(10.5, 'bold'), fill=col, anchor='lm')
        ty += 41

    # 03. 7 Individual Sliced Icons
    draw.rounded_rectangle([lx, 736, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 756), "03. SLICED MUHYEOP ICONOGRAPHY (7 CORE ICONS)", font=get_font(10, 'bold'), fill=BLUE)
    draw.text((lx + 26, 782), "무협 게임 분위기와 심플 UI 컨셉에 맞춰 개별 슬라이스·제작한 7대 핵심 시스템 아이콘", font=get_font(10.6, 'regular'), fill=TEXT_SUB)
    labels = ["시스템", "전투·무공", "장비·강화", "업적·별", "월드맵", "상태·버프", "가방·메뉴"]
    iw_t = 102
    for i, lbl in enumerate(labels, 1):
        tx = lx + 26 + (i - 1) * (iw_t + 12)
        draw.rounded_rectangle([tx, 816, tx + iw_t, 940], radius=12, fill=(9, 18, 32), outline=BORDER_DARK, width=1)
        ic_im = Image.open(os.path.join(SLICE_DIR, f"icon_hero_{i:02d}.png")).convert("RGB")
        sc = min(58 / ic_im.width, 58 / ic_im.height)
        nw, nh = int(ic_im.width * sc), int(ic_im.height * sc)
        img.paste(ic_im.resize((nw, nh), Image.Resampling.LANCZOS), (tx + (iw_t - nw) // 2, 832 + (58 - nh) // 2))
        draw.text((tx + iw_t // 2, 918), lbl, font=get_font(9.2, 'semibold'), fill=TEXT_SUB, anchor='mm')

    # Right Column: Applied Large World HUD + 3 Mini Screens
    rx, rw = 966, 854
    draw.rounded_rectangle([rx, 214, rx + rw, 718], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=rx + 24, cy=246, text="APPLIED WORLD HUD", font=get_font(9.2, 'bold'),
              bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=10, height=22)
    draw.text((rx + 206, 246), "영웅시대30 월드 메인 화면 — 슬림 프레임 · 고대비 HP/MP 바 적용", font=get_font(11.2, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_clean_screen(img, draw, "hero30_world_lg.png", rx + 24, 274, rw - 48, 426, radius=12, border_col=BORDER_GLOW)

    minis = [("hero30_01_server.png", "서버선택"), ("hero30_04_vault.png", "내 캐릭터 창고"), ("hero30_03_newchar.png", "신규 캐릭터 선택")]
    mw = (rw - 32) // 3
    for i, (fn, cap) in enumerate(minis):
        mx = rx + i * (mw + 16)
        draw.rounded_rectangle([mx, 736, mx + mw, 962], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, mx + 12, 748, mw - 24, 174, radius=9, border_col=(46, 72, 108))
        draw.text((mx + mw // 2, 940), cap, font=get_font(10.5, 'semibold'), fill=TEXT_SUB, anchor='mm')

    draw_standard_footer(draw, 3)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")


# =========================================================
# SLIDE 04: 영웅시대30 대만→한국 전면 리브랜딩 (Before → After)
# =========================================================
def make_slide_04():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "04  영웅시대30 전면 리브랜딩",
        "대만 원작 UI의 한국 정서 현지화, ", "Before → After 전면 리브랜딩 & 가이드",
        "대만에 최적화된 복잡한 원작 그래픽을 한국 유저 정서에 맞게 전면 재정의하고, 대만 개발사와 협업할 수 있도록 정밀 UI 디자인 가이드를 구축했습니다."
    )

    # Left Card: BEFORE (Taiwan Original UI — 3 Sliced Screens)
    lx, lw = 100, 770
    draw.rounded_rectangle([lx, 214, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_b = draw_pill(draw, left_x=lx + 24, cy=248, text="BEFORE · 대만 원작 UI", font=get_font(9.5, 'bold'),
                     bg=(56, 20, 24), border=CRIMSON, text_col=(252, 165, 165), pad_x=12, height=24)
    draw.text((lx + 24 + bw_b + 14, 248), "과도한 장식 프레임 · 시인성 분산 · 저대비 구조", font=get_font(11.2, 'semibold'), fill=TEXT_SUB, anchor='lm')

    paste_clean_screen(img, draw, "hero30_before_1.png", lx + 24, 282, lw - 48, 306, radius=11, border_col=(72, 52, 60))
    paste_clean_screen(img, draw, "hero30_before_2.png", lx + 24, 606, (lw - 64) // 2, 248, radius=11, border_col=(72, 52, 60))
    paste_clean_screen(img, draw, "hero30_before_3.png", lx + 40 + (lw - 64) // 2, 606, (lw - 64) // 2, 248, radius=11, border_col=(72, 52, 60))

    draw.rounded_rectangle([lx + 24, 874, lx + lw - 24, 940], radius=10, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + lw // 2, 907), "원작 이슈 : 장식 요소가 화면을 과도하게 점유하고 한국 유저가 선호하는 직관적 위계 부족",
              font=get_font(10, 'medium'), fill=(252, 165, 165), anchor='mm')

    # Center Arrow
    ax, ay = 915, 588
    for dx in (-18, 0, 18):
        draw.polygon([(ax + dx + 14, ay), (ax + dx - 4, ay - 16), (ax + dx - 4, ay + 16)], fill=BLUE)

    # Right Card: AFTER (Korean Rebranding & Dev Guide — 3 Sliced Screens)
    rx, rw = 960, 860
    draw.rounded_rectangle([rx, 214, rx + rw, 962], radius=16, fill=CARD_DARK, outline=BORDER_GLOW, width=1)
    bw_a = draw_pill(draw, left_x=rx + 24, cy=248, text="AFTER · 한국 리브랜딩 & 개발 가이드", font=get_font(9.5, 'bold'),
                     bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=12, height=24)
    draw.text((rx + 24 + bw_a + 14, 248), "슬림 메탈 HUD · 픽셀 단위 스펙 가이드", font=get_font(11.2, 'semibold'), fill=TEXT_MAIN, anchor='lm')

    paste_clean_screen(img, draw, "hero30_after_1.png", rx + 24, 282, rw - 48, 306, radius=11, border_col=BORDER_GLOW)
    paste_clean_screen(img, draw, "hero30_after_2.png", rx + 24, 606, (rw - 64) // 2, 248, radius=11, border_col=(46, 72, 108))
    paste_clean_screen(img, draw, "hero30_after_3.png", rx + 40 + (rw - 64) // 2, 606, (rw - 64) // 2, 248, radius=11, border_col=(46, 72, 108))

    draw.rounded_rectangle([rx + 24, 874, rx + rw - 24, 940], radius=10, fill=(10, 36, 62), outline=BORDER_GLOW, width=1)
    draw.text((rx + rw // 2, 907), "개선 결과 : 한국형 슬림 HUD 재설계 + 좌표·컬러·버튼 상태 가이드화로 대만 개발사 원활 협업",
              font=get_font(10, 'bold'), fill=BLUE, anchor='mm')

    draw_standard_footer(draw, 4)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")


# =========================================================
# SHARED 3x2 SHOWCASE BUILDER (Slides 05, 08)
# =========================================================
def make_3x2_showcase(out_name, page_num, pill, title_w, title_c, subtitle, items, accent=BLUE):
    img, draw = new_dark_canvas()
    draw_standard_header(draw, pill, title_w, title_c, subtitle, accent_col=accent)

    cw, ch = 556, 366
    gx, gy = 26, 22
    for idx, (num, title, desc, fn) in enumerate(items):
        col, row = idx % 3, idx // 3
        cx = 100 + col * (cw + gx)
        cy = 214 + row * (ch + gy)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, cx + 14, cy + 14, cw - 28, 290, radius=11, border_col=(42, 66, 98))
        draw.text((cx + 18, cy + 322), num, font=get_font(10.5, 'black'), fill=accent, anchor='lm')
        draw.text((cx + 50, cy + 322), title, font=get_font(11.8, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((cx + 18, cy + 346), desc, font=get_font(9.8, 'regular'), fill=TEXT_MUTED, anchor='lm')

    draw_standard_footer(draw, page_num)
    img.save(os.path.join(OUT_DIR, out_name), quality=95)
    print(f"Generated {out_name}")


# =========================================================
# SLIDE 06: OX? OX! Design System (Friendly · Pretty · Interesting)
# =========================================================
def make_slide_06():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "06  OX? OX! 디자인 시스템",
        "전 연령층이 즐기는 캐주얼 퀴즈, ", "Friendly · Pretty · Interesting 시스템",
        "모든 연령층이 쉽게 친근해질 수 있도록 귀엽고 다채로운 RGB 컬러 배합, 둥근 고딕 폰트, 직관적 OX 심볼 아이콘 체계를 수립했습니다.",
        accent_col=LIME
    )

    lx, lw = 100, 840
    # 01. Colors
    draw.rounded_rectangle([lx, 214, lx + lw, 468], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 234), "01. CONCEPT & VIBRANT RGB COLOR PALETTE", font=get_font(10, 'bold'), fill=LIME)
    draw.text((lx + 26, 260), "Friendly · Pretty · Interesting 컨셉을 살리는 밝고 명확한 O/X 대비 컬러 배합", font=get_font(11, 'medium'), fill=TEXT_SUB)

    swatches = [
        ("White", "문제 텍스트", "#FFFFFF", (255, 255, 255)),
        ("Red X", "오답 · X 버튼", "#D94E3B", CRIMSON),
        ("Lime", "정답 · 활력", "#95C93D", LIME),
        ("Blue O", "O 버튼 · 선택", "#3B82F6", (59, 130, 246)),
        ("Slate", "퀴즈 패널", "#2E3A46", (46, 58, 70)),
    ]
    sw_w = 148
    for i, (sn, srole, shx, scol) in enumerate(swatches):
        sx = lx + 26 + i * (sw_w + 12)
        sy = 298
        draw.rounded_rectangle([sx, sy, sx + sw_w, sy + 148], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([sx + 10, sy + 10, sx + sw_w - 10, sy + 72], radius=8, fill=scol)
        draw.text((sx + 12, sy + 82), sn, font=get_font(10.5, 'bold'), fill=TEXT_MAIN)
        draw.text((sx + 12, sy + 104), srole, font=get_font(8.8, 'medium'), fill=TEXT_SUB)
        draw.text((sx + 12, sy + 124), shx, font=get_font(8.4, 'regular'), fill=TEXT_MUTED)

    # 02. Typography
    draw.rounded_rectangle([lx, 488, lx + lw, 716], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 508), "02. CASUAL ROUNDED TYPOGRAPHY (BMJUA · HELVETICA ROUND)", font=get_font(10, 'bold'), fill=LIME)
    rows = [
        ("BMJUA (국문 타이틀)", "둥근 배민주아체", "안녕하세요, OX 퀴즈를 시작합니다! · 게임결과", GOLD),
        ("KOREANPQMN", "캐주얼 수치·등급", "Q.3  ·  60,250 EXP  ·  15 x 10 = 150", LIME),
        ("HELVETICA ROUND", "영문 · 타이머", "14 SEC  ·  100%  ·  OX? OX!", BLUE),
        ("가독성 원칙", "고대비 외곽선 처리", "밝은 맵 위에서도 즉각 읽히는 다크 보더 텍스트", TEXT_MAIN),
    ]
    ty = 542
    for lbl, spec, sample, col in rows:
        draw.rounded_rectangle([lx + 24, ty, lx + lw - 24, ty + 36], radius=8, fill=SURFACE_DARK)
        draw.text((lx + 38, ty + 18), lbl, font=get_font(9.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((lx + 195, ty + 18), spec, font=get_font(9.2, 'medium'), fill=LIME, anchor='lm')
        draw.text((lx + 365, ty + 18), sample, font=get_font(10.5, 'bold'), fill=col, anchor='lm')
        ty += 41

    # 03. 5 Individual Sliced OX Icons
    draw.rounded_rectangle([lx, 736, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 756), "03. SLICED OX CASUAL ICONOGRAPHY (5 CORE ICONS)", font=get_font(10, 'bold'), fill=LIME)
    draw.text((lx + 26, 782), "컨셉에 부합하는 깔끔하고 직관적인 OX 퀴즈 전용 심볼 아이콘 5종 개별 슬라이스", font=get_font(10.6, 'regular'), fill=TEXT_SUB)
    ox_labels = ["체크포인트 깃발", "O 선택 버튼", "X 선택 버튼", "우승 왕관", "OX 모드 심볼"]
    iw_t = 148
    for i, lbl in enumerate(ox_labels, 1):
        tx = lx + 26 + (i - 1) * (iw_t + 12)
        draw.rounded_rectangle([tx, 816, tx + iw_t, 940], radius=12, fill=(9, 18, 32), outline=BORDER_DARK, width=1)
        ic_im = Image.open(os.path.join(SLICE_DIR, f"icon_ox_{i:02d}.png")).convert("RGB")
        sc = min(64 / ic_im.width, 64 / ic_im.height)
        nw, nh = int(ic_im.width * sc), int(ic_im.height * sc)
        img.paste(ic_im.resize((nw, nh), Image.Resampling.LANCZOS), (tx + (iw_t - nw) // 2, 830 + (64 - nh) // 2))
        draw.text((tx + iw_t // 2, 918), lbl, font=get_font(9.2, 'semibold'), fill=TEXT_SUB, anchor='mm')

    # Right Column: Applied Large OX Combat HUD + Component Strip
    rx, rw = 966, 854
    draw.rounded_rectangle([rx, 214, rx + rw, 718], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=rx + 24, cy=246, text="APPLIED OX QUIZ HUD", font=get_font(9.2, 'bold'),
              bg=(24, 42, 22), border=LIME, text_col=LIME, pad_x=10, height=22)
    draw.text((rx + 216, 246), "OX? OX! 실시간 퀴즈 전투 — 상단 문제 배너 · 좌우 O/X 대형 터치", font=get_font(11.2, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_clean_screen(img, draw, "ox_hero_combat.png", rx + 24, 274, rw - 48, 426, radius=12, border_col=LIME)

    # Bottom 2 Mini Previews
    minis = [("ox_01_login.png", "타이틀 · 로그인 화면"), ("ox_06_result.png", "게임 결과 · 보상 팝업")]
    mw = (rw - 20) // 2
    for i, (fn, cap) in enumerate(minis):
        mx = rx + i * (mw + 20)
        draw.rounded_rectangle([mx, 736, mx + mw, 962], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, mx + 12, 748, mw - 24, 174, radius=9, border_col=(46, 72, 108))
        draw.text((mx + mw // 2, 940), cap, font=get_font(10.5, 'semibold'), fill=TEXT_SUB, anchor='mm')

    draw_standard_footer(draw, 6)
    img.save(os.path.join(OUT_DIR, "slide_06.png"), quality=95)
    print("Generated slide_06.png")


# =========================================================
# SLIDE 07: OX? OX! 4-Step Interaction Animation & UGUI Prefab
# =========================================================
def make_slide_07():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "07  OX? OX! 인터랙션 애니메이션 & UGUI",
        "퀴즈 몰입감을 극대화하는 ", "4단계 인터랙션 모션 & UGUI 프리팹",
        "화면에 필요한 폰트·빛 교차·루프 Glow·정답 스케일 애니메이션을 Unity3D 엔진에서 직접 제작하고 프리팹 리소스화했습니다.",
        accent_col=LIME
    )

    # Top Row: 4 Sequential Sliced Animation Frames (y=214..592)
    frames = [
        ("STEP 01", "UI 배치 & 게임 시작", "진행자 멘트 출력 시 경쾌한 폰트 타이핑·등장 애니메이션", "ox_anim_01.png", BLUE),
        ("STEP 02", "문제 타이틀 교차 연출", "빛이 좌우로 교차하며 몇 번째 문제인지 강렬하게 표시", "ox_anim_02.png", GOLD),
        ("STEP 03", "OX 버튼 루프 Glow", "제한시간 중 잔잔한 빛 Glow 루프 애니메이션으로 선택 유도", "ox_anim_03.png", LIME),
        ("STEP 04", "정답 표시 스케일·Glow", "정답 적중 시 쾌감을 극대화하는 스케일업 & 빛 Glow 효과", "ox_anim_04.png", VIOLET),
    ]
    fw, fh, fgap = 412, 372, 24
    for i, (st, tt, ds, fn, col) in enumerate(frames):
        fx = 100 + i * (fw + fgap)
        fy = 214
        draw.rounded_rectangle([fx, fy, fx + fw, fy + fh], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, fx + 14, fy + 14, fw - 28, 224, radius=10, border_col=col)
        draw_pill(draw, left_x=fx + 16, cy=fy + 260, text=st, font=get_font(8.8, 'bold'),
                  bg=SURFACE_DARK, border=col, text_col=col, pad_x=9, height=20)
        draw.text((fx + 96, fy + 260), tt, font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        ty = fy + 288
        for l in wrap_text(ds, get_font(9.8, 'regular'), fw - 32, draw):
            draw.text((fx + 16, ty), l, font=get_font(9.8, 'regular'), fill=TEXT_SUB)
            ty += 21
        if i < 3:
            ax, ay = fx + fw + 6, fy + 126
            draw.polygon([(ax + 12, ay), (ax, ay - 8), (ax, ay + 8)], fill=LIME)

    # Bottom Section: Unity3D Prefab Tree + 3 Engineering Highlights (y=612..962)
    draw.rounded_rectangle([100, 612, 920, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=124, cy=646, text="UNITY3D UGUI PREFAB", font=get_font(9.2, 'bold'),
              bg=(10, 36, 62), border=BLUE, text_col=BLUE, pad_x=11, height=22)
    draw.text((314, 646), "각 UI 프리팹화 및 인터랙션·애니메이션 저장", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_clean_screen(img, draw, "ox_unity_prefab.png", 124, 676, 772, 266, radius=11, border_col=(66, 94, 130))

    # Right Engineering Notes
    draw.rounded_rectangle([946, 612, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((974, 638), "UGUI DIRECT ANIMATION & RESOURCE PIPELINE", font=get_font(11, 'bold'), fill=LIME)
    notes = [
        ("01  모션 직접 구현", "기획 의도와 타격감을 살리는 4단계 퀴즈 연출을 Unity 애니메이션 클립으로 직접 제작"),
        ("02  프리팹 모듈화", "반복 노출되는 OX 버튼·타이머·결과 팝업을 프리팹으로 저장해 개발팀 즉시 호출 구조화"),
        ("03  전 연령 피드백", "빛 Glow와 명확한 O/X 컬러 대비로 어린 유저부터 성인까지 직관적 조작 피드백 제공"),
    ]
    ny = 680
    for nt, nd in notes:
        draw.rounded_rectangle([974, ny, 1792, ny + 80], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.text((994, ny + 18), nt, font=get_font(11, 'bold'), fill=BLUE)
        draw.text((994, ny + 46), nd, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
        ny += 92

    draw_standard_footer(draw, 7)
    img.save(os.path.join(OUT_DIR, "slide_07.png"), quality=95)
    print("Generated slide_07.png")


# =========================================================
# SLIDE 09: 3D B Project + SRPG Concept UI + Pro Baseball 2K BI
# =========================================================
def make_slide_09():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "09  3D 캐릭터·배경 & 신규 SRPG · BI",
        "2D GUI를 넘어 3D 모델링·애니메이션까지, ", "B Project 3D · 신규 SRPG · 프로야구 2K BI",
        "캐릭터·배경 3D 모델링 및 고유 애니메이션 개발(B Project)부터 신규 SRPG 컨셉 UX/UI 시안, 프로야구 2K BI까지 확장된 멀티 역량입니다.",
        accent_col=GOLD
    )

    # Top Row: 3D B Project (2 Large Clean Cards, y=214..584)
    d3_items = [
        ("3D PROJECT 01", "곤충 배틀 모바일 게임 · 3D 캐릭터 & 배경",
         "사실적 곤충 3D 모델링·텍스처링·자연 환경 배경 구축 및 전투 고유 애니메이션 개발", "bproj_3d_insect.png"),
        ("3D PROJECT 02", "모바일 전략 시뮬레이션 V · 3D 캐릭터 & 배경",
         "타일 기반 전략 전장 배경 및 SD 캐릭터 3D 모델링·고유 스킬 애니메이션 개발", "bproj_3d_strategy.png"),
    ]
    dw = 846
    for i, (tag, tt, ds, fn) in enumerate(d3_items):
        dx = 100 + i * (dw + 28)
        draw.rounded_rectangle([dx, 214, dx + dw, 586], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, dx + 16, 230, 520, 294, radius=11, border_col=GOLD)
        # Right text panel inside card
        tx = dx + 556
        draw_pill(draw, left_x=tx, cy=254, text=tag, font=get_font(9, 'bold'),
                  bg=(46, 36, 12), border=GOLD, text_col=GOLD, pad_x=10, height=22)
        ty = 284
        for l in wrap_text(tt, get_font(13.5, 'bold'), 268, draw):
            draw.text((tx, ty), l, font=get_font(13.5, 'bold'), fill=TEXT_MAIN)
            ty += 28
        ty += 10
        for l in wrap_text(ds, get_font(10.2, 'regular'), 268, draw):
            draw.text((tx, ty), l, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
            ty += 22
        draw.text((dx + 20, 550), "3D 프로토타입 영상 : youtube.com/watch?v=b6N4Y48Or3s", font=get_font(9.5, 'semibold'), fill=BLUE)

    # Bottom Row: SRPG 2 Screens + Pro Baseball 2K BI (y=606..962)
    # SRPG Card 1 (x=100..656)
    draw.rounded_rectangle([100, 606, 656, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    paste_clean_screen(img, draw, "srpg_combat.png", 116, 622, 524, 276, radius=11, border_col=(46, 72, 108))
    draw.text((120, 916), "01", font=get_font(10.5, 'black'), fill=GOLD, anchor='lm')
    draw.text((152, 916), "신규 SRPG 컨셉 · 월드 전투 화면", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.text((120, 940), "가상 패드·자동전투·보스 HP·크리티컬 타격 HUD 시안", font=get_font(9.5, 'regular'), fill=TEXT_MUTED, anchor='lm')

    # SRPG Card 2 (x=682..1238)
    draw.rounded_rectangle([682, 606, 1238, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    paste_clean_screen(img, draw, "srpg_status.png", 698, 622, 524, 276, radius=11, border_col=(46, 72, 108))
    draw.text((702, 916), "02", font=get_font(10.5, 'black'), fill=GOLD, anchor='lm')
    draw.text((734, 916), "신규 SRPG 컨셉 · 캐릭터 상태 & 장비", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.text((702, 940), "3D 캐릭터 뷰·장비 슬롯·인벤토리·자동장착 UI 시안", font=get_font(9.5, 'regular'), fill=TEXT_MUTED, anchor='lm')

    # Pro Baseball 2K BI Card (x=1264..1820)
    draw.rounded_rectangle([1264, 606, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=1288, cy=638, text="BRAND IDENTITY", font=get_font(9, 'bold'),
              bg=(56, 20, 24), border=CRIMSON, text_col=(252, 165, 165), pad_x=10, height=22)
    # Clean crisp white showcase card for the dark/red BI logo
    draw.rounded_rectangle([1288, 666, 1796, 890], radius=12, fill=(255, 255, 255), outline=BORDER_DARK, width=1)
    bi_im = Image.open(os.path.join(SLICE_DIR, "bi_probaseball2k.png")).convert("RGB")
    sc = min(440 / bi_im.width, 188 / bi_im.height)
    bw_i, bh_i = int(bi_im.width * sc), int(bi_im.height * sc)
    img.paste(bi_im.resize((bw_i, bh_i), Image.Resampling.LANCZOS), (1288 + (508 - bw_i) // 2, 666 + (224 - bh_i) // 2))
    draw.text((1288, 916), "03", font=get_font(10.5, 'black'), fill=CRIMSON, anchor='lm')
    draw.text((1320, 916), "프로야구 2K · 공식 BI 작업물", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.text((1288, 940), "역동적 타자 실루엣과 강렬한 레드 2K 타이포 심볼 디자인", font=get_font(9.5, 'regular'), fill=TEXT_MUTED, anchor='lm')

    draw_standard_footer(draw, 9)
    img.save(os.path.join(OUT_DIR, "slide_09.png"), quality=95)
    print("Generated slide_09.png")


# =========================================================
# SLIDE 10: Outcomes & STAR Retrospective
# =========================================================
def make_slide_10():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "10  OUTCOMES & RETROSPECTIVE",
        "Outcomes & STAR |", "넥슨 & 엔도어즈 게임 UX/UI · 3D 성과 및 회고",
        "5년 3개월간 PC MMORPG 현지화 리브랜딩부터 모바일 캐주얼 UGUI 모션, 3D 모델링·애니메이션까지 직접 완결한 핵심 성과입니다."
    )

    kpis = [
        ("TENURE & SCOPE", BLUE, "5년 3개월", "PC·모바일·웹·3D 멀티 장르 실무 총괄"),
        ("OWNERSHIP", LIME, "100%", "영웅시대30 · OX? OX! · SRPG · 프로야구2K BI"),
        ("UGUI MOTION", GOLD, "4단계", "Unity3D 퀴즈 모션·Glow 프리팹 직접 제작"),
        ("CROSS-DOMAIN", VIOLET, "2D + 3D", "GUI 가이드 + 3D 캐릭터·배경·애니메이션"),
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
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · LEGACY & STATIC UI", font=get_font(10, 'bold'),
                     bg=SURFACE_DARK, border=BORDER_DARK, text_col=TEXT_SUB, pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "원작 과잉 장식 · 정적 시안 · 개발 협업 괴리", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for j, (k, v) in enumerate([
        ("현지화 UI", "대만 원작 MMORPG의 과도한 장식과 복잡한 HUD로 가독성 저하"),
        ("모션 전달", "정적 시안만으로는 모바일 퀴즈 게임의 리듬감·정답 쾌감 전달 한계"),
        ("리소스 협업", "디자이너-클라이언트 개발자 간 픽셀·프리팹 스펙 커뮤니케이션 오차"),
    ]):
        ry = 446 + j * 54
        draw.line([(128, ry), (904, ry)], fill=BORDER_DARK, width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((240, ry + 26), v, font=get_font(11.5, 'regular'), fill=TEXT_SUB, anchor='lm')

    draw.ellipse([936, 478, 984, 526], fill=BLUE)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(10, 18, 30), anchor='mm')

    draw.rounded_rectangle([988, 372, 1820, 628], radius=18, fill=(10, 28, 52), outline=BLUE, width=2)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · PIXEL GUIDE & UGUI", font=get_font(10, 'bold'),
                     bg=BLUE, border=BLUE, text_col=(10, 18, 30), pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "한국형 슬림 메탈 HUD · Unity3D UGUI 직접 구현", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for j, (k, v) in enumerate([
        ("현지화 UI", "Simple·Volume·Clean 체계로 영웅시대30 6대 핵심 화면 전면 리브랜딩"),
        ("모션 전달", "OX? OX! 4단계 퀴즈 모션·Glow를 Unity3D UGUI 프리팹으로 직접 제작"),
        ("리소스 협업", "픽셀 스펙 가이드 문서화 & 3D 캐릭터·배경 모델링까지 멀티롤 완수"),
    ]):
        ry = 446 + j * 54
        draw.line([(1016, ry), (1792, ry)], fill=(24, 56, 94), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=BLUE, anchor='lm')
        draw.text((1128, ry + 26), v, font=get_font(11.5, 'semibold'), fill=TEXT_MAIN, anchor='lm')

    # Bottom 4-Col STAR Retrospective
    draw.rounded_rectangle([100, 652, 1820, 962], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'),
                     bg=BLUE, border=BLUE, text_col=(10, 18, 30), pad_x=12, height=24)
    draw.text((128 + bw_s + 14, 688), "해외 원작 리브랜딩부터 Unity3D UGUI·3D 아트워크까지 직접 완결한 핵심 회고", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=BORDER_DARK, width=1)

    stars = [
        ("01 · SITUATION", BLUE, "원작 리브랜딩 & 캐주얼 모션 과제",
         "대만 원작 MMORPG '영웅시대30'의 복잡한 HUD를 한국 유저 눈높이로 개편하고, 모바일 퀴즈 'OX? OX!'의 생동감 있는 인터랙션 구현이 필요했습니다."),
        ("02 · TASK", LIME, "원격 협업 가이드 & 엔진 직구현",
         "해외 개발사가 오차 없이 구현할 수 있는 정밀 픽셀 가이드 수립과, 개발팀이 즉시 적용 가능한 Unity3D UGUI 프리팹 리소스화가 핵심 과제였습니다."),
        ("03 · ACTION", GOLD, "GUI 시스템 · UGUI · 3D 멀티롤",
         "영웅시대30 6대 화면 스펙 가이드를 문서화하고, OX? OX! 4단계 모션 프리팹·B Project 3D 모델링·신규 SRPG·프로야구 2K BI까지 직접 제작했습니다."),
        ("04 · RESULT", VIOLET, "다장르 4대 프로젝트 100% 완수",
         "해외 개발사 커뮤니케이션 오차를 최소화하며 성공적으로 런칭했고, 기획·GUI·엔진·3D를 모두 이해하는 크로스 도메인 역량의 토대를 다졌습니다."),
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

    draw_standard_footer(draw, 10)
    img.save(os.path.join(OUT_DIR, "slide_10.png"), quality=95)
    print("Generated slide_10.png")


def main():
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()

    make_3x2_showcase(
        "slide_05.png", 5, "05  영웅시대30 리브랜딩 6대 화면",
        "한국 정서에 맞게 재정의한 ", "영웅시대30 6대 핵심 개발 화면",
        "서버 선택부터 월드 진입 로딩, 캐릭터 생성·커스터마이징, 창고 및 월드 전투까지 일관된 한국형 슬림 메탈 GUI로 통일했습니다.",
        [
            ("01", "서버선택", "웅장한 무협 배경 위 간결한 다크 글래스 서버 리스트 배치", "hero30_01_server.png"),
            ("02", "월드 진입 로딩", "원작 일러스트와 스토리 텍스트·팁을 균형 있게 배치한 로딩 뷰", "hero30_02_loading.png"),
            ("03", "신규 캐릭터 선택", "좌측 직업 리스트·우측 문파/능력치 레이더로 한눈에 비교", "hero30_03_newchar.png"),
            ("04", "내 캐릭터 창고", "문파 서예 타이틀과 보유 캐릭터 슬롯·입장 액션 깔끔 정돈", "hero30_04_vault.png"),
            ("05", "신규 캐릭터 커스텀", "외형·헤어·의상 옵션을 직관적 슬라이더/컬러칩으로 구성", "hero30_05_custom.png"),
            ("06", "월드 전투 HUD", "시야를 가리지 않는 슬림 상단 상태바·하단 스킬 퀵슬롯 완성", "hero30_06_combat.png"),
        ], accent=BLUE
    )

    make_slide_06()
    make_slide_07()

    make_3x2_showcase(
        "slide_08.png", 8, "08  OX? OX! 6대 핵심 개발 화면",
        "전 연령층이 즐기는 캐주얼 퀴즈, ", "OX? OX! 6대 핵심 개발 화면",
        "로그인부터 미니게임, 정답 연출, 아이템 사용, 실시간 순위, 게임 결과 및 보상까지 모든 화면 디자인과 인터랙션을 직접 개발했습니다.",
        [
            ("01", "로그인 화면", "경쾌한 OX? OX! 로고와 군더더기 없는 1-Step 진입 UI", "ox_01_login.png"),
            ("02", "미니게임 · 둥글게 둥글게", "실시간 인원 매칭 숫자와 이모티콘 소통 바를 직관 배치", "ox_02_minigame.png"),
            ("03", "OX게임 · 정답 연출", "정답 적중 시 중앙 대형 O Glow 스케일업으로 즉각 쾌감 제공", "ox_03_correct.png"),
            ("04", "OX게임 · 아이템 사용", "좌우 O/X 대형 터치 버튼과 우측 스킬/방해 아이템 퀵슬롯", "ox_04_item.png"),
            ("05", "OX게임 · 실시간 순위", "라운드별 누적 점수와 내 순위 하이라이트 실시간 리더보드", "ox_05_ranking.png"),
            ("06", "게임 결과 및 보상", "생존·오답·우승 보상과 최종 EXP 합계를 한눈에 정리한 결과창", "ox_06_result.png"),
        ], accent=LIME
    )

    make_slide_09()
    make_slide_10()

    imgs = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert("RGB") for i in range(1, TOTAL_SLIDES + 1)]
    pdf_path = os.path.join(BASE_DIR, "Nexon_Game_UXUI_3D_Portfolio.pdf")
    imgs[0].save(pdf_path, save_all=True, append_images=imgs[1:], resolution=100.0)
    print(f"Compiled {TOTAL_SLIDES}p Dark PDF -> {pdf_path}")


if __name__ == "__main__":
    main()
