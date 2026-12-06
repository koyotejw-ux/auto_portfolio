import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT, "soulark_game")
SLICE_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
HUB_ASSETS = os.path.join(ROOT, "assets")
os.makedirs(OUT_DIR, exist_ok=True)

# SOULARK Signature Palette (Glass · Light · Digital)
CYAN = (0, 198, 255)          # #00C6FF
CYAN_DEEP = (2, 132, 199)     # #0284C7
GOLD = (245, 183, 39)         # #F5B727
CRIMSON = (249, 65, 45)       # #F9412D
VIOLET = (139, 61, 255)       # #8B3DFF
SLATE_DARK = (10, 18, 30)     # #0A121E
CARD_DARK = (16, 28, 46)      # #101C2E
BORDER_DARK = (34, 54, 82)
BG_LIGHT = (248, 250, 252)
CARD_LIGHT = (255, 255, 255)
BORDER_LIGHT = (226, 232, 240)
BORDER_MID = (203, 213, 225)
TEXT_MAIN = (15, 23, 42)
TEXT_SUB = (71, 85, 105)
TEXT_LIGHT = (248, 250, 252)
TEXT_MUTED_D = (148, 163, 184)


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


def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, bg=(239, 246, 255), border=(14, 165, 233), text_col=(2, 132, 199), pad_x=12, height=26):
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


def draw_header(draw, pill_text, title_left, title_right, subtitle, dark=False):
    line_col = BORDER_DARK if dark else BORDER_LIGHT
    draw.line([(100, 48), (1820, 48)], fill=line_col, width=1)

    if dark:
        draw_pill(draw, left_x=100, cy=78, text=pill_text, font=get_font(10.5, 'bold'),
                  bg=(12, 42, 68), border=CYAN, text_col=CYAN, pad_x=12, height=26)
        draw.text((1820, 78), "SOULARK GAME UX/UI", font=get_font(10.5, 'medium'), fill=TEXT_MUTED_D, anchor='rm')
    else:
        draw_pill(draw, left_x=100, cy=78, text=pill_text, font=get_font(10.5, 'bold'),
                  bg=(224, 242, 254), border=CYAN_DEEP, text_col=CYAN_DEEP, pad_x=12, height=26)
        draw.text((1820, 78), "SOULARK GAME UX/UI", font=get_font(10.5, 'medium'), fill=(148, 163, 184), anchor='rm')

    f_t = get_font(26, 'bold')
    w_l = draw.textlength(title_left, font=f_t)
    draw.text((100, 118), title_left, font=f_t, fill=TEXT_LIGHT if dark else TEXT_MAIN)
    sep_x = int(round(100 + w_l + 16))
    draw.line([(sep_x, 124), (sep_x, 152)], fill=(51, 65, 85) if dark else BORDER_MID, width=2)
    draw.text((sep_x + 16, 118), title_right, font=f_t, fill=CYAN if dark else CYAN_DEEP)
    draw.text((100, 165), subtitle, font=get_font(11.3, 'regular'), fill=TEXT_MUTED_D if dark else TEXT_SUB)


def draw_footer(draw, page_num, total=8, dark=False):
    line_col = BORDER_DARK if dark else BORDER_LIGHT
    draw.line([(100, 995), (1820, 995)], fill=line_col, width=1)
    draw.text((100, 1018), "SOULARK GAME UX/UI", font=get_font(11.5, 'bold'), fill=CYAN if dark else CYAN_DEEP)
    draw.text((275, 1018), "·   블루스톤소프트 모바일 수집형 RPG · Android / iOS / Unity3D UGUI",
              font=get_font(11, 'medium'), fill=(100, 116, 139) if dark else (148, 163, 184))
    draw.text((1820, 1018), f"PAGE {page_num:02d} / {total:02d}",
              font=get_font(11.5, 'black'), fill=TEXT_MUTED_D if dark else TEXT_SUB, anchor='rt')


def paste_device_screen(base_img, draw, img_name, x, y, w, h, bezel=8, radius=14, dark_frame=True, crop_left=0):
    p = os.path.join(SLICE_DIR, img_name)
    im = Image.open(p).convert("RGB")
    if crop_left > 0:
        im = im.crop((crop_left, 0, im.width, im.height))

    avail_w = w - bezel * 2
    avail_h = h - bezel * 2
    sc = min(avail_w / im.width, avail_h / im.height)
    iw, ih = int(round(im.width * sc)), int(round(im.height * sc))
    fw, fh = iw + bezel * 2, ih + bezel * 2
    fx = x + (w - fw) // 2
    fy = y + (h - fh) // 2

    frame_fill = (8, 13, 23) if dark_frame else (15, 23, 42)
    frame_bd = (56, 82, 115) if dark_frame else (71, 85, 105)
    draw.rounded_rectangle([fx, fy, fx + fw, fy + fh], radius=radius, fill=frame_fill, outline=frame_bd, width=2)

    res = im.resize((iw, ih), Image.Resampling.LANCZOS)
    mask = Image.new('L', (iw, ih), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=max(4, radius - bezel // 2), fill=255)
    base_img.paste(res, (fx + bezel, fy + bezel), mask)
    return fx, fy, fw, fh


# =========================================================
# SLIDE 01: Hero Cover (Obsidian Glass Digital)
# =========================================================
def make_slide_01():
    img = Image.new("RGBA", (W, H), (*SLATE_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([980, -120, 2040, 880], fill=(0, 198, 255, 42))
    gd.ellipse([1280, 460, 2060, 1160], fill=(245, 183, 39, 30))
    gd.ellipse([-160, 560, 560, 1200], fill=(139, 61, 255, 28))
    glow = glow.filter(ImageFilter.GaussianBlur(85))
    img = Image.alpha_composite(img, glow).convert("RGB")
    draw = ImageDraw.Draw(img)

    # Subtle grid pattern
    for gx in range(0, W, 60):
        draw.line([(gx, 0), (gx, H)], fill=(18, 30, 48), width=1)
    for gy in range(0, H, 60):
        draw.line([(0, gy), (W, gy)], fill=(18, 30, 48), width=1)

    # Top bar
    draw_pill(draw, left_x=100, cy=78, text="GAME UX/UI CASE STUDY · UNITY3D UGUI",
              font=get_font(10.5, 'bold'), bg=(12, 42, 68), border=CYAN, text_col=CYAN, pad_x=14, height=28)
    draw.text((1820, 78), "2016.05 – 2017.06  ·  BLUESTONE SOFT", font=get_font(10.5, 'medium'), fill=TEXT_MUTED_D, anchor='rm')

    # Left Hero Typography (x=100..820)
    draw.text((100, 185), "MOBILE COLLECTIBLE RPG", font=get_font(13, 'bold'), fill=GOLD)
    draw.text((100, 224), "SOULARK", font=get_font(56, 'black'), fill=TEXT_LIGHT)
    draw.text((100, 314), "소울아크 게임 UX/UI", font=get_font(30, 'bold'), fill=CYAN)

    sub_lines = [
        "이명진 작가 원작 웹툰 'SOUL ARK' 기반 수집형 모바일 RPG의",
        "Glass · Light · Digital UI 시스템 정의부터 전투·월드·메타 컨텐츠",
        "UX/UI 설계 및 Unity3D UGUI 프리팹 리소스화까지 100% 총괄 구축"
    ]
    sy = 392
    for l in sub_lines:
        draw.text((100, sy), l, font=get_font(13.5, 'regular'), fill=(203, 213, 225))
        sy += 30

    # Metadata 2x2 Grid
    metas = [
        ("ROLE & CONTRIBUTION", "아트실 GUI파트장 (차장) · UX/UI 100%"),
        ("PLATFORM & ENGINE", "Android / iOS · Unity3D (UGUI)"),
        ("PROJECT PERIOD", "2016.05 – 2017.06 (1년 2개월)"),
        ("KEY OUTCOME", "마일스톤 3/4/5단계 100% · 제작 효율 +20%"),
    ]
    mx, my = 100, 540
    mw, mh = 340, 86
    for i, (k, v) in enumerate(metas):
        col, row = i % 2, i // 2
        bx = mx + col * (mw + 18)
        by = my + row * (mh + 16)
        draw.rounded_rectangle([bx, by, bx + mw, by + mh], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.text((bx + 18, by + 18), k, font=get_font(8.8, 'bold'), fill=CYAN)
        draw.text((bx + 18, by + 44), v, font=get_font(11.5, 'bold'), fill=TEXT_LIGHT)

    # Bottom Tag Chips
    tags = ["#수집형RPG", "#Glass·Light·Digital", "#Unity3D_UGUI", "#프리팹모듈화", "#전투·월드·컨텐츠"]
    tx = 100
    for tg in tags:
        bw = draw_pill(draw, left_x=tx, cy=776, text=tg, font=get_font(10, 'semibold'),
                       bg=(16, 32, 54), border=(46, 74, 110), text_col=(186, 230, 253), pad_x=13, height=28)
        tx += bw + 10

    # Right Hero 3-Screen Composition (x=860..1820)
    # Main Large Combat Tablet (top-right)
    paste_device_screen(img, draw, "hero_combat.png", 860, 150, 960, 520, bezel=12, radius=22, dark_frame=True)
    # Overlapping Bottom-Left Title Phone
    paste_device_screen(img, draw, "title_screen.png", 850, 625, 455, 260, bezel=9, radius=18, dark_frame=True, crop_left=12)
    # Overlapping Bottom-Right World Map Tablet
    paste_device_screen(img, draw, "world_03_map.png", 1335, 625, 485, 260, bezel=9, radius=18, dark_frame=True)

    draw_footer(draw, 1, 8, dark=True)
    img.save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")


# =========================================================
# SLIDE 02: Project Overview & UX Strategy (Light Editorial)
# =========================================================
def make_slide_02():
    img = Image.new("RGB", (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(draw, "02  프로젝트 개요 & UX 전략",
                "Project Overview", "방대한 웹툰 세계관을 모바일 최적 UX로 재구성",
                "이명진 작가의 원작 웹툰 'SOUL ARK' 세계관을 모바일 화면 제약 안에서 끊김 없이 즐길 수 있도록 시나리오·화면 분산·인터랙션 전략을 수립했습니다.", dark=False)

    # Top 3 Strategy Pillars
    pillars = [
        ("01  SERVICE OVERVIEW", "인기 웹툰 원작 수집형 RPG",
         "'어쩐지 저녁', '라그나로크'의 이명진 작가 신작 웹툰 'SOUL ARK'를 원작으로 한 모바일 수집형 RPG의 전체 UX/UI 및 GUI 파트를 100% 총괄 설계했습니다.",
         ["원작 웹툰 팬덤과 RPG 유저 모두 흡수", "만화방·스토리 연출 등 IP 연계 UI 구현", "Android / iOS 멀티 해상도 완벽 대응"], CYAN_DEEP),
        ("02  UX CONCEPT", "화면 분산 전개 & 제로 로딩 체감",
         "수집형 RPG 최신 트렌드 UX를 분석해 초보 유저도 직관적으로 적응하는 시나리오를 수립하고, 방대한 세계관을 모바일에 맞게 분산 전개했습니다.",
         ["구간별 로딩 체감 최소화 전환 연출", "전투·월드·컨텐츠 3축 동선 단순화", "한눈에 파악되는 직관적 재화·상태 HUD"], GOLD),
        ("03  DESIGN STRATEGY", "Glass · Light · Digital 인터랙션",
         "투명한 유리(Glass) 질감과 미래적 디지털 빛 요소를 결합해 다이나믹하고 속도감 있는 전투·성장 몰입 경험을 구현했습니다.",
         ["다크 글래스 기반 고대비 가독성 확보", "Unity3D UGUI 인터랙션·애니메이션 직접 구현", "공통 프리팹 모듈화로 개발 협업 효율화"], VIOLET),
    ]
    cw, ch, gap = 556, 390, 26
    for i, (tag, title, desc, bullets, accent) in enumerate(pillars):
        cx = 100 + i * (cw + gap)
        cy = 216
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + 8], radius=4, fill=accent)
        draw.text((cx + 28, cy + 32), tag, font=get_font(10, 'bold'), fill=accent)
        draw.text((cx + 28, cy + 62), title, font=get_font(18, 'bold'), fill=TEXT_MAIN)

        dy = cy + 106
        for l in wrap_text(desc, get_font(11.3, 'regular'), cw - 56, draw):
            draw.text((cx + 28, dy), l, font=get_font(11.3, 'regular'), fill=TEXT_SUB)
            dy += 25

        by1 = cy + 230
        draw.rounded_rectangle([cx + 24, by1, cx + cw - 24, cy + ch - 22], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        py = by1 + 20
        for b in bullets:
            draw.text((cx + 40, py), f"•  {b}", font=get_font(10.8, 'semibold'), fill=(30, 41, 59))
            py += 34

    # Bottom Process Bar (4-Step Game UX/UI Production Pipeline)
    py_box = 636
    draw.rounded_rectangle([100, py_box, 1820, 962], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=128, cy=py_box + 38, text="END-TO-END PRODUCTION WORKFLOW",
              font=get_font(9.8, 'bold'), bg=(224, 242, 254), border=CYAN_DEEP, text_col=CYAN_DEEP, pad_x=12, height=24)
    draw.text((406, py_box + 38), "기획 시나리오 수립부터 Unity3D UGUI 프리팹 양산까지 원스톱 실행",
              font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    steps = [
        ("STEP 01", "트렌드 분석 & UX 시나리오", "수집형 RPG 핵심 루프(전투·수집·성장) 정보 구조 및 화면 분산 동선 설계"),
        ("STEP 02", "디자인 컨셉 & 시스템 정의", "Glass·Light·Digital 비주얼 아이덴티티, 아이콘·컬러·타이포 가이드 정립"),
        ("STEP 03", "Unity3D UGUI & 프리팹화", "공통 UI 프리팹(Prefab) 리소스화, 아틀라스 최적화 및 화면 인터랙션 애니메이션"),
        ("STEP 04", "전투·월드·컨텐츠 양산", "20+ 핵심 화면 실구현, 마일스톤 3/4/5단계 100% 달성 및 제작 효율 +20%"),
    ]
    sw = 394
    sgap = 22
    for i, (sn, st, sd) in enumerate(steps):
        sx = 128 + i * (sw + sgap)
        sy = py_box + 76
        sh = 220
        draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=sx + 18, cy=sy + 32, text=sn, font=get_font(9.5, 'bold'),
                  bg=TEXT_MAIN, border=TEXT_MAIN, text_col=(255, 255, 255), pad_x=10, height=22)
        draw.text((sx + 18, sy + 62), st, font=get_font(13.8, 'bold'), fill=TEXT_MAIN)
        ty = sy + 104
        for l in wrap_text(sd, get_font(10.6, 'regular'), sw - 36, draw):
            draw.text((sx + 18, ty), l, font=get_font(10.6, 'regular'), fill=TEXT_SUB)
            ty += 24
        if i < 3:
            ax = sx + sw + 4
            ay = sy + sh // 2
            draw.polygon([(ax + 14, ay), (ax + 4, ay - 7), (ax + 4, ay + 7)], fill=CYAN_DEEP)

    draw_footer(draw, 2, 8, dark=False)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")


# =========================================================
# SLIDE 03: Design Concept & Visual System (Dark Glass)
# =========================================================
def make_slide_03():
    img = Image.new("RGB", (W, H), SLATE_DARK)
    draw = ImageDraw.Draw(img)
    draw_header(draw, "03  디자인 컨셉 & 비주얼 시스템",
                "Design System", "Glass · Light · Digital 비주얼 아이덴티티 & 전투 HUD",
                "GLASS 재질 안에 디지털 데이터를 빛으로 형상화하여 투영하는 컨셉 아래, 아이콘·시맨틱 컬러·고딕 타이포그래피와 실전 전투 HUD를 일관되게 정립했습니다.", dark=True)

    # Left Column (x=100..780): Concept + Icons + Color + Typography
    lx, lw = 100, 680

    # Card 1: Concept Keywords
    draw.rounded_rectangle([lx, 214, lx + lw, 412], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 24, 232), "01. VISUAL CONCEPT", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 24, 258), "GLASS 재질 안에 디지털 데이터를 빛으로 형상화", font=get_font(13, 'bold'), fill=TEXT_LIGHT)
    circles = [("Glass", "반투명 깊이감", (59, 76, 98)), ("Light", "발광 피드백", (14, 116, 144)), ("Digital", "미래적 HUD", (76, 48, 130))]
    for i, (ck, cs, cf) in enumerate(circles):
        ccx = lx + 120 + i * 220
        ccy = 342
        draw.ellipse([ccx - 46, ccy - 46, ccx + 46, ccy + 46], fill=cf, outline=CYAN, width=2)
        draw.text((ccx, ccy - 7), ck, font=get_font(12, 'bold'), fill=TEXT_LIGHT, anchor='mm')
        draw.text((ccx, ccy + 15), cs, font=get_font(8.8, 'medium'), fill=(203, 213, 225), anchor='mm')

    # Card 2: Icon System (sliced real icon strip!)
    draw.rounded_rectangle([lx, 430, lx + lw, 588], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 24, 448), "02. ICONOGRAPHY", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 24, 474), "시각적 편안함과 즉각적 기능 인지를 위한 직관적 게임 아이콘 체계", font=get_font(11.5, 'medium'), fill=(203, 213, 225))
    icon_im = Image.open(os.path.join(SLICE_DIR, "icon_strip.png")).convert("RGB")
    isc = min(610 / icon_im.width, 66 / icon_im.height)
    iw, ih = int(icon_im.width * isc), int(icon_im.height * isc)
    icon_res = icon_im.resize((iw, ih), Image.Resampling.LANCZOS)
    img.paste(icon_res, (lx + 28, 506))

    # Card 3: Color Palette
    draw.rounded_rectangle([lx, 606, lx + lw, 780], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 24, 624), "03. SEMANTIC COLOR SYSTEM", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 24, 650), "디지털 데이터를 상징하는 고대비 다채로운 시맨틱 컬러 정의", font=get_font(11.5, 'medium'), fill=(203, 213, 225))
    swatches = [
        ("White", "#FFFFFF", (255, 255, 255)),
        ("Glass", "#3B4552", (59, 69, 82)),
        ("Gold", "#F5B727", GOLD),
        ("Cyan", "#00C6FF", CYAN),
        ("Crimson", "#F9412D", CRIMSON),
        ("Violet", "#8B3DFF", VIOLET),
    ]
    for i, (sn, shx, scol) in enumerate(swatches):
        sx = lx + 30 + i * 106
        draw.ellipse([sx, 688, sx + 48, 736], fill=scol, outline=(100, 116, 139), width=1)
        draw.text((sx + 24, 746), sn, font=get_font(9.2, 'bold'), fill=TEXT_LIGHT, anchor='mt')
        draw.text((sx + 24, 762), shx, font=get_font(8.2, 'regular'), fill=TEXT_MUTED_D, anchor='mt')

    # Card 4: Typography
    draw.rounded_rectangle([lx, 798, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 24, 816), "04. TYPOGRAPHY", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 24, 842), "디지털 아이덴티티와 조화되는 고딕 계열 국·영문 폰트 페어링", font=get_font(11.5, 'medium'), fill=(203, 213, 225))
    draw.rounded_rectangle([lx + 24, 876, lx + 332, 946], radius=10, fill=(10, 18, 30), outline=BORDER_DARK, width=1)
    draw.text((lx + 40, 888), "GODO (국문 UI)", font=get_font(10.5, 'bold'), fill=GOLD)
    draw.text((lx + 40, 914), "가나다라마바사 · 전투·스킬·보상", font=get_font(11, 'medium'), fill=TEXT_LIGHT)

    draw.rounded_rectangle([lx + 348, 876, lx + lw - 24, 946], radius=10, fill=(10, 18, 30), outline=BORDER_DARK, width=1)
    draw.text((lx + 364, 888), "RAJDHANI (영문 · 수치)", font=get_font(10.5, 'bold'), fill=CYAN)
    draw.text((lx + 364, 914), "0123456789 · LV.99 · DAMAGE", font=get_font(11, 'bold'), fill=TEXT_LIGHT)

    # Right Column (x=808..1820): Hero Combat HUD + 3 Mini Previews
    rx, rw = 808, 1012
    draw.rounded_rectangle([rx, 214, rx + rw, 718], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=rx + 22, cy=246, text="HERO COMBAT HUD", font=get_font(9.5, 'bold'),
              bg=(12, 42, 68), border=CYAN, text_col=CYAN, pad_x=10, height=22)
    draw.text((rx + 186, 246), "스토리모드 전투 화면 — Glass HUD · 연계스킬 발광 · HP/턴 시인성 검증",
              font=get_font(11.5, 'bold'), fill=TEXT_LIGHT, anchor='lm')
    paste_device_screen(img, draw, "hero_combat.png", rx + 22, 272, rw - 44, 428, bezel=10, radius=16, dark_frame=True)

    # Bottom 3 Mini Previews
    minis = [
        ("combat_01_stage.png", "스토리 모드 · 스테이지 선택"),
        ("world_02_gather.png", "월드 · 수집활동"),
        ("world_03_map.png", "월드 · 월드맵 (WORLD VIEW)"),
    ]
    mw = (rw - 32) // 3
    for i, (fn, cap) in enumerate(minis):
        mx = rx + i * (mw + 16)
        my = 736
        draw.rounded_rectangle([mx, my, mx + mw, 962], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_device_screen(img, draw, fn, mx + 10, my + 10, mw - 20, 178, bezel=6, radius=10, dark_frame=True)
        draw.text((mx + mw // 2, 938), cap, font=get_font(10.5, 'semibold'), fill=(203, 213, 225), anchor='mm')

    draw_footer(draw, 3, 8, dark=True)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")


# =========================================================
# SLIDE 04: Unity3D UGUI & Prefab Pipeline (Light Editorial)
# =========================================================
def make_slide_04():
    img = Image.new("RGB", (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(draw, "04  Unity3D UGUI & 프리팹 파이프라인",
                "Unity3D UGUI Pipeline", "UGUI 리소스 프리팹화 및 화면 인터랙션 애니메이션 직접 구현",
                "단순 시안 전달을 넘어 Unity3D 엔진 내에서 직접 UGUI 씬 구성·RectTransform 앵커 대응·프리팹(Prefab) 리소스화 및 화면 인터랙션 애니메이션을 수행했습니다.", dark=False)

    # Left Large Card: Unity3D UGUI Editor
    lx, ly, lw, lh = 100, 214, 1070, 560
    draw.rounded_rectangle([lx, ly, lx + lw, ly + lh], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=lx + 24, cy=ly + 34, text="UNITY3D UGUI SCENE", font=get_font(9.5, 'bold'),
              bg=CYAN_DEEP, border=CYAN_DEEP, text_col=(255, 255, 255), pad_x=11, height=24)
    draw.text((lx + 206, ly + 34), "UGUI 씬 작업 · RectTransform 해상도 앵커 · 인터랙션 애니메이션",
              font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_device_screen(img, draw, "unity_ugui.png", lx + 20, ly + 62, lw - 40, lh - 82, bezel=8, radius=12, dark_frame=False)

    # Right Card: Prefab Resource Tree
    rx, ry, rw, rh = 1196, 214, 624, 560
    draw.rounded_rectangle([rx, ry, rx + rw, ry + rh], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 24, cy=ry + 34, text="PREFAB ARCHITECTURE", font=get_font(9.5, 'bold'),
              bg=TEXT_MAIN, border=TEXT_MAIN, text_col=(255, 255, 255), pad_x=11, height=24)
    draw.text((rx + 216, ry + 34), "Assets > Resources > UI 프리팹 트리",
              font=get_font(12.2, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_device_screen(img, draw, "unity_prefab.png", rx + 20, ry + 62, rw - 40, 360, bezel=8, radius=12, dark_frame=False)

    # Prefab Naming Note Box
    draw.rounded_rectangle([rx + 20, ry + 438, rx + rw - 20, ry + rh - 20], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((rx + 36, ry + 454), "공통 프리팹 네이밍 & 모듈화 표준", font=get_font(11.2, 'bold'), fill=CYAN_DEEP)
    draw.text((rx + 36, ry + 482), "• UIInfiniteDungeon* · UILobbyShop* · UIInventory 등 기능별 계층 표준화", font=get_font(10.2, 'medium'), fill=TEXT_SUB)
    draw.text((rx + 36, ry + 508), "• 클라이언트 개발팀과 1:1 프리팹 바인딩으로 리소스 수정·배포 리드타임 단축", font=get_font(10.2, 'medium'), fill=TEXT_SUB)

    # Bottom 3 Engineering Synergy Cards
    cards = [
        ("01  MULTI-RESOLUTION", "멀티 해상도 앵커 & 스케일링", "Android/iOS 다양한 종횡비에 대응하는 RectTransform 앵커·Canvas Scaler 표준 세팅"),
        ("02  MOTION & FEEDBACK", "인게임 인터랙션 애니메이션", "가챠·보상·레벨업·팝업 전환 애니메이션을 Unity 타임라인/트윈으로 직접 제작"),
        ("03  EFFICIENCY +20%", "공통 프리팹 기반 제작 효율 향상", "반복 팝업·버튼·재화바를 재사용 프리팹으로 표준화해 파트 전체 제작 효율 20% 개선"),
    ]
    bw = 556
    for i, (k, t, d) in enumerate(cards):
        bx = 100 + i * (bw + 26)
        by = 796
        draw.rounded_rectangle([bx, by, bx + bw, 962], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.text((bx + 24, by + 22), k, font=get_font(9.5, 'bold'), fill=CYAN_DEEP)
        draw.text((bx + 24, by + 48), t, font=get_font(14.5, 'bold'), fill=TEXT_MAIN)
        ty = by + 84
        for l in wrap_text(d, get_font(10.6, 'regular'), bw - 48, draw):
            draw.text((bx + 24, ty), l, font=get_font(10.6, 'regular'), fill=TEXT_SUB)
            ty += 23

    draw_footer(draw, 4, 8, dark=False)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")


# =========================================================
# SHARED 3x2 SHOWCASE BUILDER (Slides 05, 06, 07)
# =========================================================
def make_3x2_showcase(out_name, page_num, pill, t_left, t_right, subtitle, items):
    img = Image.new("RGB", (W, H), SLATE_DARK)
    draw = ImageDraw.Draw(img)
    draw_header(draw, pill, t_left, t_right, subtitle, dark=True)

    # 3 cols x 2 rows grid: x=100..1820 (w=1720), y=214..968 (h=754)
    cw, ch = 558, 366
    gx, gy = 23, 22
    for idx, (num, title, desc, fn) in enumerate(items):
        col, row = idx % 3, idx // 3
        cx = 100 + col * (cw + gx)
        cy = 214 + row * (ch + gy)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)

        # Clean 16:9 game screen
        paste_device_screen(img, draw, fn, cx + 14, cy + 12, cw - 28, 286, bezel=7, radius=12, dark_frame=True)

        # Caption bar below screen
        draw_pill(draw, left_x=cx + 16, cy=cy + 322, text=num, font=get_font(9, 'bold'),
                  bg=(12, 42, 68), border=CYAN, text_col=CYAN, pad_x=8, height=20)
        draw.text((cx + 64, cy + 322), title, font=get_font(12, 'bold'), fill=TEXT_LIGHT, anchor='lm')
        draw.text((cx + 16, cy + 346), desc, font=get_font(9.8, 'regular'), fill=TEXT_MUTED_D, anchor='lm')

    draw_footer(draw, page_num, 8, dark=True)
    img.save(os.path.join(OUT_DIR, out_name), quality=95)
    print(f"Generated {out_name}")


# =========================================================
# SLIDE 08: Outcomes & STAR Retrospective (Light Editorial)
# =========================================================
def make_slide_08():
    img = Image.new("RGB", (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(draw, "08  성과 지표 & 회고",
                "Outcomes & Retrospective", "마일스톤 100% 완수와 UGUI 파이프라인 혁신 회고",
                "블루스톤소프트 아트실 GUI파트장으로서 1년 2개월간 SOULARK 전체 인게임 UX/UI를 총괄하며 달성한 정량 성과와 STAR 기반 실무 회고입니다.", dark=False)

    # Top 4 KPI Cards
    kpis = [
        ("100%", "마일스톤 3·4·5단계 달성", "개발 일정 지연 없이 3개 핵심 마일스톤 목표 100% 완수", CYAN_DEEP),
        ("+20%", "GUI 제작 프로세스 효율", "Unity3D 공통 프리팹·아틀라스 표준화로 반복 제작 공수 절감", GOLD),
        ("100%", "UX/UI 설계 · 파트 리딩", "전투·월드·컨텐츠 20+ 핵심 화면 설계 및 GUI 파트 운영 총괄", VIOLET),
        ("20+", "인게임 핵심 모듈 구현", "스토리·아레나·보스레이드·만화방·보패 등 풀 스코프 양산", (16, 185, 129)),
    ]
    kw, kh, kg = 412, 180, 24
    for i, (val, lbl, sub, col) in enumerate(kpis):
        kx = 100 + i * (kw + kg)
        ky = 216
        draw.rounded_rectangle([kx, ky, kx + kw, ky + kh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.rounded_rectangle([kx, ky, kx + kw, ky + 7], radius=4, fill=col)
        draw.text((kx + 26, ky + 28), val, font=get_font(34, 'black'), fill=col)
        draw.text((kx + 26, ky + 96), lbl, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        ty = ky + 128
        for l in wrap_text(sub, get_font(10.2, 'regular'), kw - 52, draw):
            draw.text((kx + 26, ty), l, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
            ty += 20

    # Bottom 2 STAR Retrospective Cards
    stars = [
        ("STAR RETROSPECTIVE 01", "모바일 화면 제약 속 방대한 RPG 정보 구조 정제",
         [
             ("S · Situation", "원작 웹툰의 방대한 세계관과 수집형 RPG 특유의 다층 컨텐츠(전투·월드·레이드·만화방·보패)를 작은 모바일 화면에 담아야 하는 과제."),
             ("T · Task", "초보 유저도 이탈 없이 적응하는 화면 분산 구조와 구간별 로딩 체감을 줄이는 시각적 연속성 설계."),
             ("A · Action", "Glass·Light·Digital 컨셉을 기반으로 핵심 전투 HUD 정보 위계를 재정립하고, 월드 광장·월드맵·컨텐츠 3축 동선을 직관적으로 통합."),
             ("R · Result", "테스트 단계에서 높은 화면 가독성과 IP 몰입도를 확보하며 마일스톤 3·4·5단계 심사 100% 통과."),
         ]),
        ("STAR RETROSPECTIVE 02", "Unity3D UGUI 프리팹 모듈화로 개발 협업 효율 20% 향상",
         [
             ("S · Situation", "다수의 인게임 팝업·상점·던전 UI가 동시에 제작되면서 디자인 시안과 Unity 엔진 구현 간 수정 라운드가 반복 발생."),
             ("T · Task", "디자이너가 직접 엔진 리소스 구조에 참여해 핸드오프 병목을 제거하고 파트 전체 제작 속도를 끌어올릴 필요."),
             ("A · Action", "GUI파트장으로서 Assets > Resources > UI 프리팹 네이밍 표준을 수립하고, UGUI 씬·RectTransform 앵커·인터랙션 애니메이션을 직접 구현."),
             ("R · Result", "클라이언트 개발팀과의 리소스 수정 왕복을 대폭 줄이며 UI 제작 프로세스 효율 20% 향상 달성."),
         ]),
    ]
    sw, sh = 846, 536
    for i, (tag, title, rows) in enumerate(stars):
        sx = 100 + i * (sw + 28)
        sy = 424
        draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=sx + 26, cy=sy + 36, text=tag, font=get_font(9.5, 'bold'),
                  bg=(224, 242, 254), border=CYAN_DEEP, text_col=CYAN_DEEP, pad_x=11, height=24)
        draw.text((sx + 26, sy + 64), title, font=get_font(16, 'bold'), fill=TEXT_MAIN)
        draw.line([(sx + 26, sy + 104), (sx + sw - 26, sy + 104)], fill=BORDER_LIGHT, width=1)

        ry = sy + 122
        for k, v in rows:
            draw.rounded_rectangle([sx + 24, ry, sx + sw - 24, ry + 90], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
            draw.text((sx + 40, ry + 14), k, font=get_font(10.5, 'bold'), fill=CYAN_DEEP)
            ty = ry + 38
            for l in wrap_text(v, get_font(10.5, 'regular'), sw - 80, draw):
                draw.text((sx + 40, ty), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
                ty += 22
            ry += 100

    draw_footer(draw, 8, 8, dark=False)
    img.save(os.path.join(OUT_DIR, "slide_08.png"), quality=95)
    print("Generated slide_08.png")


# =========================================================
# HUB THUMBNAIL & APP ICON
# =========================================================
def make_hub_assets():
    # 1. Clean Transparent Multi-Device Gaming Thumbnail (1200x760, matching hub card ratio & large volume!)
    tw, th = 1200, 760
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))

    def paste_device_rgba(target, img_name, x, y, w, h, bezel=10, radius=22, crop_left=0):
        im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
        if crop_left > 0:
            im = im.crop((crop_left, 0, im.width, im.height))
        iw, ih = w - bezel * 2, h - bezel * 2
        res = im.resize((iw, ih), Image.Resampling.LANCZOS)

        # Soft drop shadow
        sh = Image.new("RGBA", (w + 48, h + 48), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([24, 24, 24 + w, 24 + h], radius=radius, fill=(10, 18, 30, 125))
        sh = sh.filter(ImageFilter.GaussianBlur(16))
        target.alpha_composite(sh, (x - 24, y - 16))

        # Device body
        dev = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dd = ImageDraw.Draw(dev)
        dd.rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=(11, 17, 30, 255), outline=(56, 82, 115, 255), width=2)
        mask = Image.new("L", (iw, ih), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=max(6, radius - bezel), fill=255)
        dev.paste(res, (bezel, bezel), mask)
        target.alpha_composite(dev, (x, y))

    # Back-right World Map Tablet
    paste_device_rgba(canvas, "world_03_map.png", 560, 48, 590, 345, bezel=10, radius=20)
    # Main Front-Left Combat Tablet (large hero volume)
    paste_device_rgba(canvas, "hero_combat.png", 42, 130, 760, 442, bezel=12, radius=24)
    # Front-Right Overlapping SOUL ARK Title Phone
    paste_device_rgba(canvas, "title_screen.png", 640, 420, 515, 285, bezel=10, radius=22, crop_left=12)

    out_thumb = os.path.join(HUB_ASSETS, "soulark_clean_devices.png")
    canvas.save(out_thumb, "PNG")
    print(f"Generated Hub Thumbnail -> {out_thumb}")

    # 2. Crisp App Icon (256x256 squircle)
    ico = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    idraw = ImageDraw.Draw(ico)
    idraw.rounded_rectangle([8, 8, 248, 248], radius=56, fill=(10, 22, 40, 255), outline=(0, 198, 255, 255), width=6)
    idraw.rounded_rectangle([24, 24, 232, 232], radius=44, fill=(15, 34, 60, 255))
    idraw.text((128, 112), "SA", font=get_font(68, 'black'), fill=CYAN, anchor='mm')
    idraw.text((128, 186), "SOULARK", font=get_font(16, 'bold'), fill=GOLD, anchor='mm')
    out_ico = os.path.join(HUB_ASSETS, "soulark_app_icon.png")
    ico.save(out_ico, "PNG")
    print(f"Generated App Icon -> {out_ico}")


def main():
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()

    make_3x2_showcase(
        "slide_05.png", 5, "05  신규 게임 UX/UI · 전투 화면",
        "Combat UX/UI", "스토리·보스·아레나·보상 6대 핵심 전투 화면",
        "전투 중 즉각적인 스킬 타이밍 판단과 타격감·보상 피드백을 극대화하는 Glass HUD와 시인성 중심의 6대 전투 UX/UI를 구현했습니다.",
        [
            ("01", "스토리 모드 · 스테이지 선택", "챕터 진행도·별점 보상·노멀/하드 난이도 원터치 전환", "combat_01_stage.png"),
            ("02", "스토리 모드 · 일반전투", "연계스킬 발광 HUD·턴 게이지·피격 데미지 실시간 피드백", "combat_02_normal.png"),
            ("03", "전투공통 · 레벨업 연출", "스태미나/스킬 COST 상승 수치를 직관적으로 강조한 성장 피드백", "combat_03_levelup.png"),
            ("04", "스토리 전투 · 보스 출현", "긴급 WARNING 배너와 보스 전용 패턴 경고를 전면에 시각화", "combat_04_boss.png"),
            ("05", "넷스피어 아레나 · 버프 획득전", "진영별 출전 대기 팀 및 거점 점령 버프 현황 한눈에 파악", "combat_05_arena_buff.png"),
            ("06", "일반전투 결과 · 보상", "승리 3성 평가·영웅 경험치·획득 아이템을 한 화면에 압축", "combat_06_reward.png"),
        ]
    )

    make_3x2_showcase(
        "slide_06.png", 6, "06  신규 게임 UX/UI · 월드 화면",
        "World & Raid UX/UI", "광장·수집활동·월드맵·보스 레이드 6대 월드 화면",
        "타운 광장 커뮤니티부터 생활형 수집활동, 전체 월드맵 네비게이션, 실시간 보스 난입·레이드까지 끊김 없는 탐색 UX를 설계했습니다.",
        [
            ("01", "월드 · 타운 광장", "실시간 유저 상호작용·채팅·핵심 퀵메뉴를 시야 방해 없이 배치", "world_01_town.png"),
            ("02", "월드 · 수집활동 (생활 컨텐츠)", "낚시·드릴·채집 등 4대 생활 액션을 직관적 다이아몬드 카드 선택", "world_02_gather.png"),
            ("03", "월드 · 월드맵 (WORLD VIEW)", "홀로그램 디지털 맵 위에 각 지역 컨텐츠 진입점을 한눈에 시각화", "world_03_map.png"),
            ("04", "월드 · 프리미엄 영혼 교환소", "럭키/프리미엄 교환 확률·비용·결과를 대비 컬러로 명쾌하게 구분", "world_04_exchange.png"),
            ("05", "월드 · 보스 난입 연출", "광장 내 긴급 보스 등장 알림과 즉각적 참전 유도 인터랙션", "world_05_boss_intrude.png"),
            ("06", "월드 · 보스 레이드 전투", "실시간 딜량 랭킹 사이드바·보스 HP·TIME OVER 긴장감 연출", "world_06_boss_raid.png"),
        ]
    )

    make_3x2_showcase(
        "slide_07.png", 7, "07  신규 게임 UX/UI · 컨텐츠 화면",
        "Core Contents UX/UI", "포장마차·아레나·영웅도감·만화방·보패 6대 메타 컨텐츠",
        "수집형 RPG의 장기 리텐션을 이끄는 제작·PvP·도감·미니게임·원작 웹툰 뷰어(만화방)·장비 각인(보패) 시스템을 일관된 UX 문법으로 완성했습니다.",
        [
            ("01", "포장마차 (요리 · 제작)", "요리 숙련도·동시 제작 슬롯·즉시완료 액션을 직관적 리스트 구성", "content_01_pocha.png"),
            ("02", "아레나 (PvP 랭킹 · 편성)", "실시간 랭킹·승률·방어/공격 파티 5인 편성을 한 화면에 통합", "content_02_arena.png"),
            ("03", "영웅도감 (수집 · 조합)", "3D 캐릭터 진열장 뷰와 보유/미보유 필터·조합 보상 연계", "content_03_codex.png"),
            ("04", "행운의 룰렛 (보상 미니게임)", "원형 룰렛 연출과 우측 SET 누적 보상 트랙으로 참여 동기 강화", "content_04_roulette.png"),
            ("05", "만화방 (원작 웹툰 · 커뮤니티)", "이명진 작가 원작 웹툰/웹소설 열람 + 자유게시판 인게임 통합", "content_05_comics.png"),
            ("06", "보패 (장비 · 등급 강화)", "디지털 회로형 8조각 보패 슬롯과 등급업/복사 액션을 시각 구조화", "content_06_bopae.png"),
        ]
    )

    make_slide_08()
    make_hub_assets()

    # Compile standalone 8p PDF
    imgs = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert("RGB") for i in range(1, 9)]
    pdf_path = os.path.join(BASE_DIR, "SoulArk_Game_UXUI_Portfolio.pdf")
    imgs[0].save(pdf_path, save_all=True, append_images=imgs[1:], resolution=100.0)
    print(f"Compiled 8p PDF -> {pdf_path}")


if __name__ == "__main__":
    main()
