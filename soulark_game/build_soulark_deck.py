import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT, "soulark_game")
SLICE_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
HUB_ASSETS = os.path.join(ROOT, "assets")
os.makedirs(OUT_DIR, exist_ok=True)

# Unified SOULARK Obsidian Glass Dark Palette
BG_DARK = (7, 13, 24)           # #070D18
CARD_DARK = (14, 24, 40)        # #0E1828
SURFACE_DARK = (19, 32, 54)     # #132036
BORDER_DARK = (30, 50, 80)      # #1E3250
BORDER_GLOW = (0, 150, 210)
CYAN = (0, 198, 255)            # #00C6FF
GOLD = (245, 183, 39)           # #F5B727
CRIMSON = (249, 65, 45)         # #F9412D
VIOLET = (139, 61, 255)         # #8B3DFF
EMERALD = (16, 185, 129)        # #10B981
TEXT_MAIN = (248, 250, 252)     # #F8FAFC
TEXT_SUB = (180, 195, 216)      # #B4C3D8
TEXT_MUTED = (120, 140, 168)    # #788CA8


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
        gd.ellipse([1120, -180, 2100, 620], fill=(0, 198, 255, 22))
        gd.ellipse([-220, 620, 560, 1280], fill=(139, 61, 255, 18))
        glow = glow.filter(ImageFilter.GaussianBlur(95))
        base = Image.alpha_composite(base, glow)
    img = base.convert("RGB")
    draw = ImageDraw.Draw(img)
    return img, draw


def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, bg=(12, 38, 64), border=CYAN, text_col=CYAN, pad_x=12, height=26):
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


def draw_header(draw, pill_text, title_left, title_right, subtitle):
    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text=pill_text, font=get_font(10.5, 'bold'),
              bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=12, height=26)
    draw.text((1820, 78), "SOULARK GAME UX/UI", font=get_font(10.5, 'medium'), fill=TEXT_MUTED, anchor='rm')

    f_t = get_font(26, 'bold')
    w_l = draw.textlength(title_left, font=f_t)
    draw.text((100, 118), title_left, font=f_t, fill=TEXT_MAIN)
    sep_x = int(round(100 + w_l + 16))
    draw.line([(sep_x, 124), (sep_x, 152)], fill=(48, 70, 102), width=2)
    draw.text((sep_x + 16, 118), title_right, font=f_t, fill=CYAN)
    draw.text((100, 165), subtitle, font=get_font(11.3, 'regular'), fill=TEXT_SUB)


def draw_footer(draw, page_num, total=8):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_DARK, width=1)
    draw.text((100, 1018), "SOULARK GAME UX/UI", font=get_font(11.5, 'bold'), fill=CYAN)
    draw.text((275, 1018), "·   블루스톤소프트 모바일 수집형 RPG · Android / iOS / Unity3D UGUI",
              font=get_font(11, 'medium'), fill=TEXT_MUTED)
    draw.text((1820, 1018), f"PAGE {page_num:02d} / {total:02d}",
              font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')


def paste_clean_screen(base_img, draw, img_name, x, y, w, h, radius=12, border_col=(48, 74, 110), crop_left=0):
    """Minimalist frameless/1px-hairline dark showcase crop — keeps game art crisp & spacious."""
    p = os.path.join(SLICE_DIR, img_name)
    im = Image.open(p).convert("RGB")
    if crop_left > 0:
        im = im.crop((crop_left, 0, im.width, im.height))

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


# =========================================================
# SLIDE 01: Hero Cover (Dark Glass Minimal)
# =========================================================
def make_slide_01():
    img = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([960, -140, 2060, 860], fill=(0, 198, 255, 38))
    gd.ellipse([1260, 480, 2060, 1180], fill=(245, 183, 39, 26))
    gd.ellipse([-180, 560, 540, 1220], fill=(139, 61, 255, 26))
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    img = Image.alpha_composite(img, glow).convert("RGB")
    draw = ImageDraw.Draw(img)

    # Subtle dark architectural grid
    for gx in range(0, W, 64):
        draw.line([(gx, 0), (gx, H)], fill=(13, 22, 38), width=1)
    for gy in range(0, H, 64):
        draw.line([(0, gy), (W, gy)], fill=(13, 22, 38), width=1)

    draw_pill(draw, left_x=100, cy=78, text="GAME UX/UI CASE STUDY · UNITY3D UGUI",
              font=get_font(10.5, 'bold'), bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=14, height=28)
    draw.text((1820, 78), "2016.05 – 2017.06  ·  BLUESTONE SOFT", font=get_font(10.5, 'medium'), fill=TEXT_MUTED, anchor='rm')

    # Left Hero Typography
    draw.text((100, 196), "MOBILE COLLECTIBLE RPG", font=get_font(13, 'bold'), fill=GOLD)
    draw.text((100, 234), "SOULARK", font=get_font(58, 'black'), fill=TEXT_MAIN)
    draw.text((100, 326), "소울아크 게임 UX/UI", font=get_font(30, 'bold'), fill=CYAN)

    sub_lines = [
        "이명진 작가 원작 웹툰 'SOUL ARK' 기반 수집형 모바일 RPG의",
        "Glass · Light · Digital 디자인 시스템 구축부터 전투·월드·컨텐츠",
        "UX/UI 설계 및 Unity3D UGUI 프리팹 리소스화까지 100% 총괄"
    ]
    sy = 404
    for l in sub_lines:
        draw.text((100, sy), l, font=get_font(13.2, 'regular'), fill=TEXT_SUB)
        sy += 30

    # Clean 2x2 Minimal Metadata Cards
    metas = [
        ("ROLE & CONTRIBUTION", "아트실 GUI파트장 (차장) · UX/UI 100%"),
        ("PLATFORM & ENGINE", "Android / iOS · Unity3D (UGUI)"),
        ("PROJECT PERIOD", "2016.05 – 2017.06 (1년 2개월)"),
        ("KEY OUTCOME", "마일스톤 3·4·5단계 100% · 제작 효율 +20%"),
    ]
    mx, my, mw, mh = 100, 548, 342, 84
    for i, (k, v) in enumerate(metas):
        col, row = i % 2, i // 2
        bx = mx + col * (mw + 16)
        by = my + row * (mh + 14)
        draw.rounded_rectangle([bx, by, bx + mw, by + mh], radius=14, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.text((bx + 18, by + 18), k, font=get_font(8.6, 'bold'), fill=CYAN)
        draw.text((bx + 18, by + 44), v, font=get_font(11.3, 'bold'), fill=TEXT_MAIN)

    tags = ["#수집형RPG", "#Glass·Light·Digital", "#디자인시스템", "#Unity3D_UGUI", "#프리팹모듈화"]
    tx = 100
    for tg in tags:
        bw = draw_pill(draw, left_x=tx, cy=782, text=tg, font=get_font(10, 'semibold'),
                       bg=SURFACE_DARK, border=BORDER_DARK, text_col=(186, 230, 253), pad_x=13, height=28)
        tx += bw + 10

    # Right Clean 3-Screen Composition (sleek dark frames, generous spacing)
    paste_clean_screen(img, draw, "hero_combat.png", 865, 162, 955, 490, radius=18, border_col=(0, 150, 210))
    paste_clean_screen(img, draw, "title_screen.png", 865, 676, 466, 236, radius=14, border_col=(72, 100, 138), crop_left=12)
    paste_clean_screen(img, draw, "world_03_map.png", 1354, 676, 466, 236, radius=14, border_col=(72, 100, 138))

    draw_footer(draw, 1, 8)
    img.save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png (Dark)")


# =========================================================
# SLIDE 02: Project Overview & UX Strategy (Dark Minimal)
# =========================================================
def make_slide_02():
    img, draw = new_dark_canvas()
    draw_header(draw, "02  프로젝트 개요 & UX 전략",
                "Project Overview", "방대한 웹툰 세계관을 모바일 최적 UX로 재구성",
                "이명진 작가 원작 웹툰 'SOUL ARK' 세계관을 모바일 화면 제약 안에서 끊김 없이 즐길 수 있도록 시나리오·화면 분산·인터랙션 전략을 수립했습니다.")

    # Top 3 Clean Strategy Cards
    pillars = [
        ("01  SERVICE OVERVIEW", "인기 웹툰 원작 수집형 RPG",
         "'어쩐지 저녁', '라그나로크' 이명진 작가의 신작 웹툰 'SOUL ARK' 원작 모바일 수집형 RPG의 전체 UX/UI 및 GUI 파트를 100% 총괄 설계했습니다.",
         ["원작 웹툰 팬덤 + RPG 유저 동시 흡수", "만화방·스토리 연출 등 IP 연계 UI 구현", "Android / iOS 멀티 해상도 완벽 대응"], CYAN),
        ("02  UX CONCEPT", "화면 분산 전개 & 제로 로딩 체감",
         "수집형 RPG 최신 트렌드 UX를 분석해 초보 유저도 직관적으로 적응하는 시나리오를 수립하고, 방대한 세계관을 모바일에 맞게 분산 전개했습니다.",
         ["구간별 로딩 체감 최소화 전환 연출", "전투·월드·컨텐츠 3축 동선 단순화", "즉각 파악되는 직관적 재화·상태 HUD"], GOLD),
        ("03  DESIGN STRATEGY", "Glass · Light · Digital 인터랙션",
         "투명한 유리(Glass) 질감과 미래적 디지털 빛 요소를 결합해 다이나믹하고 속도감 있는 전투·성장 몰입 경험을 구현했습니다.",
         ["다크 글래스 기반 고대비 가독성 확보", "Unity3D UGUI 인터랙션·애니메이션 직접 구현", "공통 프리팹 모듈화로 개발 협업 효율화"], VIOLET),
    ]
    cw, ch, gap = 556, 386, 26
    for i, (tag, title, desc, bullets, accent) in enumerate(pillars):
        cx = 100 + i * (cw + gap)
        cy = 216
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + 5], radius=3, fill=accent)
        draw.text((cx + 28, cy + 30), tag, font=get_font(9.8, 'bold'), fill=accent)
        draw.text((cx + 28, cy + 58), title, font=get_font(17.5, 'bold'), fill=TEXT_MAIN)

        dy = cy + 102
        for l in wrap_text(desc, get_font(11, 'regular'), cw - 56, draw):
            draw.text((cx + 28, dy), l, font=get_font(11, 'regular'), fill=TEXT_SUB)
            dy += 24

        by1 = cy + 224
        draw.rounded_rectangle([cx + 24, by1, cx + cw - 24, cy + ch - 22], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        py = by1 + 20
        for b in bullets:
            draw.text((cx + 40, py), f"•  {b}", font=get_font(10.6, 'medium'), fill=TEXT_MAIN)
            py += 34

    # Bottom 4-Step End-to-End Production Workflow
    py_box = 632
    draw.rounded_rectangle([100, py_box, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=128, cy=py_box + 38, text="END-TO-END WORKFLOW",
              font=get_font(9.5, 'bold'), bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=12, height=24)
    draw.text((336, py_box + 38), "기획 시나리오 수립부터 디자인 시스템 · Unity3D UGUI 프리팹 양산까지 원스톱 실행",
              font=get_font(12.8, 'bold'), fill=TEXT_MAIN, anchor='lm')

    steps = [
        ("STEP 01", "트렌드 분석 & UX 시나리오", "수집형 RPG 핵심 루프(전투·수집·성장) 정보 구조 및 화면 분산 동선 설계"),
        ("STEP 02", "디자인 시스템 정의", "Glass·Light·Digital 비주얼 가이드, 아이콘·컬러·타이포·컴포넌트 규격 정립"),
        ("STEP 03", "Unity3D UGUI & 프리팹화", "공통 UI 프리팹(Prefab) 리소스화, 앵커 세팅 및 화면 인터랙션 애니메이션"),
        ("STEP 04", "전투·월드·컨텐츠 양산", "20+ 핵심 화면 실구현, 마일스톤 3·4·5단계 100% 달성 및 제작 효율 +20%"),
    ]
    sw, sgap = 394, 22
    for i, (sn, st, sd) in enumerate(steps):
        sx = 128 + i * (sw + sgap)
        sy = py_box + 76
        sh = 224
        draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=14, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=sx + 18, cy=sy + 32, text=sn, font=get_font(9.2, 'bold'),
                  bg=CYAN, border=CYAN, text_col=BG_DARK, pad_x=10, height=22)
        draw.text((sx + 18, sy + 62), st, font=get_font(13.5, 'bold'), fill=TEXT_MAIN)
        ty = sy + 102
        for l in wrap_text(sd, get_font(10.5, 'regular'), sw - 36, draw):
            draw.text((sx + 18, ty), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ty += 24
        if i < 3:
            ax, ay = sx + sw + 4, sy + sh // 2
            draw.polygon([(ax + 14, ay), (ax + 4, ay - 7), (ax + 4, ay + 7)], fill=CYAN)

    draw_footer(draw, 2, 8)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png (Dark)")


# =========================================================
# SLIDE 03: Complete Game UI Design System (Dark Glass)
# =========================================================
def make_slide_03():
    img, draw = new_dark_canvas()
    draw_header(draw, "03  게임 디자인 시스템",
                "Game Design System", "Glass · Light · Digital 토큰, 개별 아이콘 & 인게임 컴포넌트 킷",
                "GLASS 재질 위 디지털 빛을 투영하는 디자인 철학을 시맨틱 컬러·타이포 스케일·개별 게임 아이콘·인게임 UI 컴포넌트 규격으로 완성했습니다.")

    # LEFT COLUMN (x=100..940, w=840): Foundations (Concept + Colors + Typography + 7 Individual Icons)
    lx, lw = 100, 840

    # 1. Concept + Color Tokens (y=214..470)
    draw.rounded_rectangle([lx, 214, lx + lw, 468], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 234), "01. CONCEPT & SEMANTIC COLOR TOKENS", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 26, 260), "Glass(반투명 깊이) · Light(발광 피드백) · Digital(고대비 HUD) 기반 6대 시맨틱 컬러", font=get_font(11.5, 'medium'), fill=TEXT_SUB)

    swatches = [
        ("White", "기본 텍스트", "#FFFFFF", (255, 255, 255)),
        ("Glass", "HUD 패널", "#3B4552", (59, 69, 82)),
        ("Gold", "보상 · CTA", "#F5B727", GOLD),
        ("Cyan", "핵심 액센트", "#00C6FF", CYAN),
        ("Crimson", "보스 · 경고", "#F9412D", CRIMSON),
        ("Violet", "연계 스킬", "#8B3DFF", VIOLET),
    ]
    sw_w = 122
    for i, (sn, srole, shx, scol) in enumerate(swatches):
        sx = lx + 26 + i * (sw_w + 11)
        sy = 298
        draw.rounded_rectangle([sx, sy, sx + sw_w, sy + 148], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([sx + 10, sy + 10, sx + sw_w - 10, sy + 72], radius=8, fill=scol)
        draw.text((sx + 12, sy + 82), sn, font=get_font(10.5, 'bold'), fill=TEXT_MAIN)
        draw.text((sx + 12, sy + 104), srole, font=get_font(8.8, 'medium'), fill=TEXT_SUB)
        draw.text((sx + 12, sy + 124), shx, font=get_font(8.4, 'regular'), fill=TEXT_MUTED)

    # 2. Typography Scale (y=488..716)
    draw.rounded_rectangle([lx, 488, lx + lw, 716], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 508), "02. TYPOGRAPHY HIERARCHY (GODO · RAJDHANI)", font=get_font(10, 'bold'), fill=CYAN)

    typo_rows = [
        ("Display / Stage", "GODO Bold · 32px", "달기의 비밀 · 챕터 5 일촉즉발의 비원", 15, GOLD),
        ("HUD Numeric", "RAJDHANI Bold · 24px", "241,750 DMG  ·  LV.35  ·  99,999", 14, CYAN),
        ("UI Title / Tab", "GODO Medium · 16px", "스토리모드 · 포장마차 · 프리미엄 영혼 교환소", 12, TEXT_MAIN),
        ("Caption / Cost", "GODO Regular · 12px", "10회 시도시 캐릭터 조각 지급 · 스태미나 42/85", 10.5, TEXT_SUB),
    ]
    ty = 542
    for lbl, spec, sample, fsz, col in typo_rows:
        draw.rounded_rectangle([lx + 24, ty, lx + lw - 24, ty + 36], radius=8, fill=SURFACE_DARK)
        draw.text((lx + 38, ty + 18), lbl, font=get_font(9.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((lx + 190, ty + 18), spec, font=get_font(9.2, 'medium'), fill=CYAN, anchor='lm')
        draw.text((lx + 360, ty + 18), sample, font=get_font(fsz * 0.85, 'bold'), fill=col, anchor='lm')
        ty += 41

    # 3. Individual Sliced Game Icons (y=736..962)
    draw.rounded_rectangle([lx, 736, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 756), "03. SLICED GAME ICONOGRAPHY (7 CORE ICONS)", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 26, 782), "원본 아이콘 스트립에서 개별 슬라이스해 일관된 터치 영역과 시인성을 검증한 핵심 아이콘 세트", font=get_font(10.8, 'regular'), fill=TEXT_SUB)

    icon_labels = ["턴 게이지", "소셜·채팅", "인벤토리", "강화·업", "월드·속성", "S 등급", "별점 평가"]
    iw_tile = 102
    for i, lbl in enumerate(icon_labels, 1):
        tx = lx + 26 + (i - 1) * (iw_tile + 12)
        ty_box = 816
        draw.rounded_rectangle([tx, ty_box, tx + iw_tile, ty_box + 124], radius=12, fill=(9, 20, 34), outline=BORDER_DARK, width=1)
        ic_im = Image.open(os.path.join(SLICE_DIR, f"icon_{i:02d}.png")).convert("RGB")
        sc = min(64 / ic_im.width, 64 / ic_im.height)
        nw, nh = int(ic_im.width * sc), int(ic_im.height * sc)
        ic_res = ic_im.resize((nw, nh), Image.Resampling.LANCZOS)
        # Paste centered in upper tile
        img.paste(ic_res, (tx + (iw_tile - nw) // 2, ty_box + 16 + (64 - nh) // 2))
        draw.text((tx + iw_tile // 2, ty_box + 102), lbl, font=get_font(9.2, 'semibold'), fill=TEXT_SUB, anchor='mm')

    # RIGHT COLUMN (x=966..1820, w=854): Live Game UI Component Kit + Applied HUD
    rx, rw = 966, 854

    # 4. Production Game UI Component Kit (Vector-Drawn Live Components, y=214..602)
    draw.rounded_rectangle([rx, 214, rx + rw, 602], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((rx + 26, 234), "04. PRODUCTION GAME UI COMPONENT KIT", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((rx + 26, 260), "인게임 전투·상점·로비에 공통 적용된 Glass/Gold/Cyan UI 컴포넌트 규격", font=get_font(11.2, 'regular'), fill=TEXT_SUB)

    # Row A: Top Currency HUD Bar
    draw.rounded_rectangle([rx + 26, 296, rx + rw - 26, 348], radius=10, fill=(9, 17, 30), outline=BORDER_DARK, width=1)
    draw.text((rx + 42, 322), "CURRENCY HUD", font=get_font(8.8, 'bold'), fill=TEXT_MUTED, anchor='lm')
    currencies = [("다이아", "9,555,300", CYAN), ("골드", "9,555,300", GOLD), ("스태미나", "42 / 85", EMERALD)]
    cx_cur = rx + 186
    for cl, cv, ccol in currencies:
        draw.rounded_rectangle([cx_cur, 306, cx_cur + 190, 338], radius=8, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.ellipse([cx_cur + 10, 314, cx_cur + 26, 330], fill=ccol)
        draw.text((cx_cur + 36, 322), cl, font=get_font(8.6, 'semibold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((cx_cur + 176, 322), cv, font=get_font(10, 'bold'), fill=TEXT_MAIN, anchor='rm')
        cx_cur += 204

    # Row B: Buttons (Gold Primary, Cyan Secondary, Crimson Danger, Glass Outline)
    btns = [
        ("전투 시작 (Primary)", GOLD, (15, 23, 42), GOLD),
        ("10회 소환 (Action)", (0, 120, 168), TEXT_MAIN, CYAN),
        ("즉시 완료 (Glass)", SURFACE_DARK, CYAN, CYAN),
        ("취소 / 닫기", (24, 34, 52), TEXT_SUB, BORDER_DARK),
    ]
    bx = rx + 26
    for bt, bbg, bfg, bbd in btns:
        bw_btn = 190
        draw.rounded_rectangle([bx, 366, bx + bw_btn, 414], radius=10, fill=bbg, outline=bbd, width=2)
        draw.text((bx + bw_btn // 2, 390), bt, font=get_font(10.5, 'bold'), fill=bfg, anchor='mm')
        bx += bw_btn + 14

    # Row C: Boss Warning Banner + Skill Glow Ring + Grade Badges
    # Left half: Boss Warning Glass Banner
    draw.rounded_rectangle([rx + 26, 434, rx + 430, 502], radius=10, fill=(58, 18, 22), outline=CRIMSON, width=2)
    draw.text((rx + 228, 456), "WARNING  ·  보스 출현", font=get_font(12, 'black'), fill=(255, 228, 230), anchor='mm')
    draw.text((rx + 228, 482), "긴급 전투 패턴 경고 배너 (High-Contrast Red Glass)", font=get_font(8.8, 'medium'), fill=(252, 165, 165), anchor='mm')

    # Right half: Skill Glow Rings (Link Skill)
    draw.rounded_rectangle([rx + 448, 434, rx + rw - 26, 502], radius=10, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
    draw.text((rx + 464, 468), "연계스킬", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')
    rings = [(VIOLET, "3"), (VIOLET, "5"), (CYAN, "MAX")]
    for i, (rc, rtxt) in enumerate(rings):
        rcx = rx + 580 + i * 78
        draw.ellipse([rcx - 24, 444, rcx + 24, 492], fill=(16, 26, 44), outline=rc, width=3)
        draw.text((rcx, 468), rtxt, font=get_font(9.5, 'black'), fill=TEXT_MAIN, anchor='mm')

    # Row D: Tabs & Status Badges
    tabs = [("노멀 (Active)", GOLD, (15, 23, 42)), ("하드 (Inactive)", SURFACE_DARK, TEXT_SUB),
            ("S등급 · SSR", VIOLET, TEXT_MAIN), ("★ ★ ★ 클리어", (28, 42, 66), GOLD)]
    tx = rx + 26
    for tt, tbg, tfg in tabs:
        tw_b = 190
        draw.rounded_rectangle([tx, 522, tx + tw_b, 574], radius=10, fill=tbg, outline=BORDER_DARK, width=1)
        draw.text((tx + tw_b // 2, 548), tt, font=get_font(10.2, 'bold'), fill=tfg, anchor='mm')
        tx += tw_b + 14

    # 5. Applied In-Game HUD Preview (y=622..962)
    draw.rounded_rectangle([rx, 622, rx + rw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((rx + 26, 642), "05. APPLIED IN-GAME COMBAT HUD", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((rx + 278, 642), "실제 스토리모드 전투 화면 적용 결과 (Glass HUD · 연계스킬 발광 · 수치 시인성)", font=get_font(10.2, 'medium'), fill=TEXT_SUB)
    paste_clean_screen(img, draw, "hero_combat.png", rx + 24, 672, rw - 48, 272, radius=12, border_col=BORDER_GLOW)

    draw_footer(draw, 3, 8)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png (Dark Full Design System)")


# =========================================================
# SLIDE 04: Unity3D UGUI & Prefab Pipeline (Dark Sliced Sub-Panels!)
# =========================================================
def make_slide_04():
    img, draw = new_dark_canvas()
    draw_header(draw, "04  Unity3D UGUI & 프리팹 파이프라인",
                "Unity3D UGUI Pipeline", "개별 UGUI 씬 · RectTransform · 프리팹 트리 직접 구현",
                "시안 전달에 그치지 않고 Unity3D 엔진 내에서 직접 소환 UGUI 씬 구성, RectTransform 앵커 대응, 프리팹 리소스화 및 인터랙션 애니메이션을 수행했습니다.")

    # Clean 3-Column Sliced Panel Showcase (y=214..756, h=542)
    # Col 1 (x=100..826, w=726): Clean Sliced Gacha UGUI Canvas
    c1x, c1w = 100, 726
    draw.rounded_rectangle([c1x, 214, c1x + c1w, 756], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=c1x + 22, cy=248, text="01  UGUI CANVAS SCENE", font=get_font(9.2, 'bold'),
              bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=10, height=22)
    draw.text((c1x + 206, 248), "소환 상점 3단 카드 UGUI 씬 직접 구성", font=get_font(11.8, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_clean_screen(img, draw, "ugui_canvas_gacha.png", c1x + 22, 282, c1w - 44, 340, radius=12, border_col=BORDER_GLOW)
    draw.rounded_rectangle([c1x + 22, 638, c1x + c1w - 22, 734], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
    draw.text((c1x + 38, 654), "캐릭터 일반 · 프리미엄 · 장비 3종 소환 카드 UGUI 바인딩", font=get_font(10.8, 'bold'), fill=GOLD)
    draw.text((c1x + 38, 682), "• 무료 타이머·재화 버튼(1회/10회)·보상 알림 레이어를 Unity Canvas 위에서 직접 조립", font=get_font(9.8, 'regular'), fill=TEXT_SUB)
    draw.text((c1x + 38, 704), "• 버튼 클릭 피드백 및 소환 전환 인터랙션 애니메이션 직접 제작", font=get_font(9.8, 'regular'), fill=TEXT_SUB)

    # Col 2 (x=848..1224, w=376): Clean Sliced Inspector Panel
    c2x, c2w = 848, 376
    draw.rounded_rectangle([c2x, 214, c2x + c2w, 756], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=c2x + 20, cy=248, text="02  RECT TRANSFORM", font=get_font(9.2, 'bold'),
              bg=(36, 26, 68), border=VIOLET, text_col=(196, 181, 253), pad_x=10, height=22)
    paste_clean_screen(img, draw, "ugui_inspector.png", c2x + 20, 278, c2w - 40, 456, radius=12, border_col=(72, 100, 138))

    # Col 3 (x=1246..1820, w=574): Clean Sliced Prefab Tree
    c3x, c3w = 1246, 574
    draw.rounded_rectangle([c3x, 214, c3x + c3w, 756], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=c3x + 22, cy=248, text="03  PREFAB ARCHITECTURE", font=get_font(9.2, 'bold'),
              bg=(46, 36, 12), border=GOLD, text_col=GOLD, pad_x=10, height=22)
    draw.text((c3x + 226, 248), "Assets > Resources > UI 트리", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_clean_screen(img, draw, "unity_prefab.png", c3x + 22, 282, c3w - 44, 340, radius=12, border_col=(72, 100, 138))
    draw.rounded_rectangle([c3x + 22, 638, c3x + c3w - 22, 734], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
    draw.text((c3x + 38, 654), "기능별 프리팹 네이밍 & 모듈화 표준", font=get_font(10.8, 'bold'), fill=CYAN)
    draw.text((c3x + 38, 682), "• UIInfiniteDungeon* · UILobbyShop* · UIInventory 표준화", font=get_font(9.8, 'regular'), fill=TEXT_SUB)
    draw.text((c3x + 38, 704), "• 개발팀과 1:1 프리팹 연동으로 리소스 수정 라운드 최소화", font=get_font(9.8, 'regular'), fill=TEXT_SUB)

    # Bottom 3 Compact Dark Synergy Cards (y=778..962)
    cards = [
        ("01  MULTI-RESOLUTION", "멀티 해상도 앵커 & 스케일링", "Android/iOS 다양한 종횡비에 대응하는 RectTransform 앵커·Canvas Scaler 표준 세팅", CYAN),
        ("02  MOTION & FEEDBACK", "인게임 인터랙션 애니메이션", "가챠·보상·레벨업·팝업 전환 애니메이션을 Unity 엔진에서 직접 제작 및 검수", GOLD),
        ("03  EFFICIENCY +20%", "공통 프리팹 기반 제작 효율 향상", "반복 팝업·버튼·재화바를 재사용 프리팹으로 모듈화해 파트 전체 제작 효율 20% 개선", EMERALD),
    ]
    bw = 556
    for i, (k, t, d, col) in enumerate(cards):
        bx = 100 + i * (bw + 26)
        by = 778
        draw.rounded_rectangle([bx, by, bx + bw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([bx, by, bx + bw, by + 4], radius=2, fill=col)
        draw.text((bx + 24, by + 24), k, font=get_font(9.5, 'bold'), fill=col)
        draw.text((bx + 24, by + 52), t, font=get_font(14.2, 'bold'), fill=TEXT_MAIN)
        ty = by + 88
        for l in wrap_text(d, get_font(10.5, 'regular'), bw - 48, draw):
            draw.text((bx + 24, ty), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ty += 23

    draw_footer(draw, 4, 8)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png (Dark Sliced UGUI)")


# =========================================================
# SHARED MINIMAL DARK 3x2 SHOWCASE BUILDER (Slides 05, 06, 07)
# =========================================================
def make_3x2_showcase(out_name, page_num, pill, t_left, t_right, subtitle, items):
    img, draw = new_dark_canvas()
    draw_header(draw, pill, t_left, t_right, subtitle)

    # Ultra-clean, simple 3x2 grid with frameless 1px screens & minimal captions
    cw, ch = 556, 366
    gx, gy = 26, 22
    for idx, (num, title, desc, fn) in enumerate(items):
        col, row = idx % 3, idx // 3
        cx = 100 + col * (cw + gx)
        cy = 214 + row * (ch + gy)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)

        # Edge-to-edge clean sliced 16:9 game screen
        paste_clean_screen(img, draw, fn, cx + 14, cy + 14, cw - 28, 290, radius=11, border_col=(42, 66, 98))

        # Minimalist 2-line caption
        draw.text((cx + 18, cy + 322), num, font=get_font(10.5, 'black'), fill=CYAN, anchor='lm')
        draw.text((cx + 50, cy + 322), title, font=get_font(11.8, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((cx + 18, cy + 346), desc, font=get_font(9.8, 'regular'), fill=TEXT_MUTED, anchor='lm')

    draw_footer(draw, page_num, 8)
    img.save(os.path.join(OUT_DIR, out_name), quality=95)
    print(f"Generated {out_name} (Dark Minimal)")


# =========================================================
# SLIDE 08: Outcomes & STAR Retrospective (Dark Minimal)
# =========================================================
def make_slide_08():
    img, draw = new_dark_canvas()
    draw_header(draw, "08  성과 지표 & 회고",
                "Outcomes & Retrospective", "마일스톤 100% 완수와 UGUI 파이프라인 혁신 회고",
                "블루스톤소프트 아트실 GUI파트장으로서 1년 2개월간 SOULARK 전체 인게임 UX/UI를 총괄하며 달성한 정량 성과와 STAR 기반 실무 회고입니다.")

    kpis = [
        ("100%", "마일스톤 3·4·5단계 달성", "개발 일정 지연 없이 3개 핵심 마일스톤 목표 100% 완수", CYAN),
        ("+20%", "GUI 제작 프로세스 효율", "Unity3D 공통 프리팹·아틀라스 표준화로 반복 제작 공수 절감", GOLD),
        ("100%", "UX/UI 설계 · 파트 리딩", "전투·월드·컨텐츠 20+ 핵심 화면 설계 및 GUI 파트 운영 총괄", VIOLET),
        ("20+", "인게임 핵심 모듈 구현", "스토리·아레나·보스레이드·만화방·보패 등 풀 스코프 양산", EMERALD),
    ]
    kw, kh, kg = 412, 180, 24
    for i, (val, lbl, sub, col) in enumerate(kpis):
        kx = 100 + i * (kw + kg)
        ky = 216
        draw.rounded_rectangle([kx, ky, kx + kw, ky + kh], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([kx, ky, kx + kw, ky + 5], radius=3, fill=col)
        draw.text((kx + 26, ky + 28), val, font=get_font(34, 'black'), fill=col)
        draw.text((kx + 26, ky + 96), lbl, font=get_font(12.8, 'bold'), fill=TEXT_MAIN)
        ty = ky + 128
        for l in wrap_text(sub, get_font(10.2, 'regular'), kw - 52, draw):
            draw.text((kx + 26, ty), l, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
            ty += 20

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
    sw, sh = 846, 538
    for i, (tag, title, rows) in enumerate(stars):
        sx = 100 + i * (sw + 28)
        sy = 422
        draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=sx + 26, cy=sy + 36, text=tag, font=get_font(9.5, 'bold'),
                  bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=11, height=24)
        draw.text((sx + 26, sy + 64), title, font=get_font(15.5, 'bold'), fill=TEXT_MAIN)
        draw.line([(sx + 26, sy + 102), (sx + sw - 26, sy + 102)], fill=BORDER_DARK, width=1)

        ry = sy + 120
        for k, v in rows:
            draw.rounded_rectangle([sx + 24, ry, sx + sw - 24, ry + 92], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
            draw.text((sx + 40, ry + 14), k, font=get_font(10.5, 'bold'), fill=CYAN)
            ty = ry + 38
            for l in wrap_text(v, get_font(10.4, 'regular'), sw - 80, draw):
                draw.text((sx + 40, ty), l, font=get_font(10.4, 'regular'), fill=TEXT_SUB)
                ty += 22
            ry += 102

    draw_footer(draw, 8, 8)
    img.save(os.path.join(OUT_DIR, "slide_08.png"), quality=95)
    print("Generated slide_08.png (Dark)")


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

    imgs = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert("RGB") for i in range(1, 9)]
    pdf_path = os.path.join(BASE_DIR, "SoulArk_Game_UXUI_Portfolio.pdf")
    imgs[0].save(pdf_path, save_all=True, append_images=imgs[1:], resolution=100.0)
    print(f"Compiled 8p Dark Mode PDF -> {pdf_path}")


if __name__ == "__main__":
    main()
