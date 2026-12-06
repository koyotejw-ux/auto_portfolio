import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT, "soulark_game")
SLICE_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# SOULARK Bespoke Theme Palette — Deep Cosmic Sapphire-Indigo (Sci-Fi Oriental RPG)
BG_DARK = (10, 14, 30)          # #0A0E1E Cosmic Sapphire
CARD_DARK = (17, 24, 48)        # #111830 Deep Indigo Card
SURFACE_DARK = (24, 34, 66)     # #182242 Elevated Surface
BORDER_DARK = (42, 60, 104)     # #2A3C68 Sapphire Border
BORDER_GLOW = (0, 160, 220)
CYAN = (0, 198, 255)            # #00C6FF
GOLD = (245, 183, 39)           # #F5B727
CRIMSON = (249, 65, 45)         # #F9412D
VIOLET = (139, 61, 255)         # #8B3DFF
EMERALD = (16, 185, 129)        # #10B981
TEXT_MAIN = (248, 250, 252)     # #F8FAFC
TEXT_SUB = (180, 195, 216)      # #B4C3D8
TEXT_MUTED = (120, 140, 168)    # #788CA8

TOTAL_SLIDES = 9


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
        gd.ellipse([1080, -180, 2120, 680], fill=(0, 198, 255, 32))
        gd.ellipse([-240, 600, 620, 1280], fill=(139, 61, 255, 24))
        glow = glow.filter(ImageFilter.GaussianBlur(95))
        base = Image.alpha_composite(base, glow)
    img = base.convert("RGB")
    draw = ImageDraw.Draw(img)
    return img, draw


def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=12, height=26):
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


def draw_standard_header(draw, pill_text, title_white, title_accent, subtitle, accent_col=CYAN):
    """Unified AIA / Wallpad standard header adapted for SOULARK Cosmic Sapphire theme."""
    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text=pill_text, font=get_font(10.5, 'bold'),
              bg=(12, 36, 68), border=CYAN, text_col=CYAN, pad_x=12, height=26)
    draw.text((1820, 78), "SOULARK · GAME UX/UI", font=get_font(11, 'bold'), fill=TEXT_MUTED, anchor='rm')

    f_t = get_font(31, 'bold')
    tw_clean = title_white.rstrip()
    if tw_clean.endswith("|") or tw_clean.endswith("·") or tw_clean.endswith(":"):
        left_part = tw_clean[:-1].rstrip()
        w_l = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_MAIN)
        sep_x = int(round(100 + w_l + 16))
        draw.line([(sep_x, 124), (sep_x, 152)], fill=(71, 95, 140), width=2)
        draw.text((sep_x + 16, 118), title_accent.lstrip(), font=f_t, fill=accent_col)
    else:
        w_l = draw.textlength(title_white, font=f_t)
        draw.text((100, 118), title_white, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + w_l, 118), title_accent, font=f_t, fill=accent_col)
    draw.text((100, 168), subtitle, font=get_font(14, 'regular'), fill=TEXT_SUB)


def draw_standard_footer(draw, page_num, total=TOTAL_SLIDES):
    """Unified AIA / Wallpad standard footer."""
    draw.line([(100, 995), (1820, 995)], fill=BORDER_DARK, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "SOULARK · GAME UX/UI"
    draw.text((100, 1018), brand, font=f_b, fill=CYAN)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   이명진 원작 수집형 모바일 RPG 게임 UX/UI · Android / iOS / Unity3D UGUI",
              font=get_font(11, 'medium'), fill=TEXT_MUTED)
    draw.text((1820, 1018), f"PAGE {page_num:02d} / {total:02d}",
              font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')


def paste_clean_screen(base_img, draw, img_name, x, y, w, h, radius=12, border_col=(46, 72, 108), crop_left=0):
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


def draw_arrow(draw, x1, y1, x2, y2, col=CYAN, width=2):
    draw.line([(x1, y1), (x2, y2)], fill=col, width=width)
    if abs(x2 - x1) >= abs(y2 - y1):
        d = 1 if x2 > x1 else -1
        draw.polygon([(x2, y2), (x2 - d * 9, y2 - 5), (x2 - d * 9, y2 + 5)], fill=col)
    else:
        d = 1 if y2 > y1 else -1
        draw.polygon([(x2, y2), (x2 - 5, y2 - d * 9), (x2 + 5, y2 - d * 9)], fill=col)


def make_landscape_phone_mockup(img_name, screen_w, screen_h, angle=0, crop_left=0):
    """Render a realistic landscape gaming smartphone mockup (titanium dark chassis, hardware buttons, speaker/camera, soft shadow)."""
    im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
    if crop_left > 0:
        im = im.crop((crop_left, 0, im.width, im.height))
    screen = im.resize((screen_w, screen_h), Image.Resampling.LANCZOS)

    bezel_x = 26
    bezel_y = 14
    pw = screen_w + bezel_x * 2
    ph = screen_h + bezel_y * 2
    pad = 48  # room for shadow & hardware buttons

    # Build at 2x for ultra-crisp anti-aliased edges
    ss = 2
    cw, ch = (pw + pad * 2) * ss, (ph + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas)

    ox, oy = pad * ss, pad * ss
    bw_s, bh_s = pw * ss, ph * ss
    r_outer = 34 * ss
    r_inner = 20 * ss

    # Soft multi-layer drop shadow
    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.rounded_rectangle([ox + 6 * ss, oy + 18 * ss, ox + bw_s + 6 * ss, oy + bh_s + 18 * ss],
                         radius=r_outer, fill=(0, 0, 0, 155))
    sh = sh.filter(ImageFilter.GaussianBlur(18 * ss))
    canvas = Image.alpha_composite(canvas, sh)
    d = ImageDraw.Draw(canvas)

    # Top hardware buttons (volume & power on landscape top edge)
    d.rounded_rectangle([ox + 110 * ss, oy - 4 * ss, ox + 172 * ss, oy + 4 * ss], radius=3 * ss, fill=(70, 88, 114, 255))
    d.rounded_rectangle([ox + 186 * ss, oy - 4 * ss, ox + 248 * ss, oy + 4 * ss], radius=3 * ss, fill=(70, 88, 114, 255))
    d.rounded_rectangle([ox + bw_s - 180 * ss, oy - 4 * ss, ox + bw_s - 115 * ss, oy + 4 * ss], radius=3 * ss, fill=(70, 88, 114, 255))

    # Outer titanium metallic frame
    d.rounded_rectangle([ox, oy, ox + bw_s, oy + bh_s], radius=r_outer,
                        fill=(22, 30, 44, 255), outline=(92, 116, 150, 255), width=2 * ss)
    # Inner obsidian glass bezel
    d.rounded_rectangle([ox + 4 * ss, oy + 4 * ss, ox + bw_s - 4 * ss, oy + bh_s - 4 * ss], radius=r_outer - 4 * ss,
                        fill=(8, 12, 20, 255), outline=(38, 52, 74, 255), width=1 * ss)

    # Left-side landscape front camera & earpiece pill
    cam_x = ox + 13 * ss
    cam_y = oy + bh_s // 2
    d.rounded_rectangle([cam_x - 3 * ss, cam_y - 24 * ss, cam_x + 3 * ss, cam_y + 10 * ss], radius=3 * ss, fill=(32, 44, 62, 255))
    d.ellipse([cam_x - 5 * ss, cam_y + 18 * ss, cam_x + 5 * ss, cam_y + 28 * ss], fill=(18, 36, 58, 255), outline=(64, 96, 136, 255), width=1 * ss)

    # Right-side subtle home indicator pill
    ind_x = ox + bw_s - 13 * ss
    d.rounded_rectangle([ind_x - 2 * ss, cam_y - 26 * ss, ind_x + 2 * ss, cam_y + 26 * ss], radius=2 * ss, fill=(58, 76, 102, 160))

    # Paste supersampled rounded screen
    sc_2x = screen.resize((screen_w * ss, screen_h * ss), Image.Resampling.LANCZOS)
    mask = Image.new("L", (screen_w * ss, screen_h * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, screen_w * ss - 1, screen_h * ss - 1], radius=r_inner, fill=255)
    canvas.paste(sc_2x, (ox + bezel_x * ss, oy + bezel_y * ss), mask)

    # Downsample to 1x crisp RGBA
    out = canvas.resize((pw + pad * 2, ph + pad * 2), Image.Resampling.LANCZOS)
    if angle != 0:
        out = out.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    return out


# =========================================================
# SLIDE 01: Hero Cover (Exact ftmt Flagship + 2 Mobile Gaming Mockups!)
# =========================================================
def make_slide_01():
    img = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([980, -140, 2060, 860], fill=(0, 198, 255, 36))
    gd.ellipse([1240, 420, 2040, 1140], fill=(245, 183, 39, 26))
    gd.ellipse([-160, 520, 560, 1180], fill=(139, 61, 255, 20))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)

    # Top hairline + pill + right meta (exact ftmt slide_01 spec)
    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text="GAME UX/UI CASE STUDY",
              font=get_font(10.5, 'bold'), bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=14, height=26)
    draw.text((1820, 78), "게임 UX/UI 디자인 · Android / iOS · Unity3D UGUI",
              font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='rm')

    # Eyebrow + Giant Two-Tone Korean Hero Headline
    draw.text((100, 146), "SOULARK · GAME UX/UI", font=get_font(12, 'bold'), fill=GOLD)
    f_hero = get_font(30, 'black')
    h1 = "웹툰을 빛으로 잇다, "
    h2 = "소울아크 게임 UX/UI."
    w_h1 = draw.textlength(h1, font=f_hero)
    draw.text((100, 184), h1, font=f_hero, fill=TEXT_MAIN)
    draw.text((100 + w_h1, 184), h2, font=f_hero, fill=CYAN)

    draw.text((100, 252), "이명진 작가 원작 웹툰 'SOUL ARK' 기반 수집형 모바일 RPG의 인게임 GUI · UX/UI 전담,", font=get_font(12.5, 'regular'), fill=TEXT_SUB)
    draw.text((100, 280), "신규 컨텐츠의 UX/UI 선제 제안부터 Glass·Light·Digital GUI 시스템 및 Unity3D UGUI 프리팹까지 완결", font=get_font(12.5, 'regular'), fill=TEXT_SUB)

    # Left 4 Numbered Key Innovation Rows (exact ftmt slide_01 01..04 structure!)
    features = [
        ("01", "GUI 시스템", "Glass · Light · Digital 비주얼 아이덴티티", "Visual Identity",
         "반투명 유리 질감 위 디지털 빛을 투영하는 고대비 HUD와 6대 시맨틱 컬러·고딕 타이포 GUI 체계를 정립했습니다."),
        ("02", "선제 UX 제안", "신규 화면 구조화 · 3축 화면 분산", "Proactive UX Proposal",
         "신규 컨텐츠 화면을 UX/UI 관점에서 먼저 구조화·제안하며 기획팀과 함께 전투·월드·컨텐츠 3축 동선을 완성했습니다."),
        ("03", "UGUI 구현", "Unity3D UGUI 씬 · 프리팹 리소스화", "UGUI Prefab Pipeline",
         "GUI 시안을 넘어 Unity3D UGUI 씬·RectTransform 앵커·인터랙션 애니메이션과 공통 프리팹을 직접 구축했습니다."),
        ("04", "파트 리딩", "전투 · 월드 · 메타 20+ 인게임 GUI 양산", "Production Outcomes",
         "스토리·보스 레이드·만화방·보패 등 핵심 GUI를 총괄해 마일스톤 3·4·5단계 100% 달성 및 제작 효율 20%를 높였습니다."),
    ]
    fy = 342
    for num, badge, title, eng, desc in features:
        draw.text((100, fy + 10), num, font=get_font(10.5, 'black'), fill=GOLD, anchor='lm')
        bw = draw_pill(draw, left_x=136, cy=fy + 10, text=badge, font=get_font(9.2, 'bold'),
                       bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=10, height=22)
        tx = 136 + bw + 14
        draw.text((tx, fy + 10), title, font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        tw = draw.textlength(title, font=get_font(12.5, 'bold'))
        draw.text((tx + tw + 10, fy + 10), f"· {eng}", font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='lm')
        draw.text((136, fy + 38), desc, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
        draw.line([(100, fy + 76), (860, fy + 76)], fill=(22, 34, 56), width=1)
        fy += 96

    # Right Hero: Compact, Tightly-Paired Aligned Mobile Mockups with Generous 4-Side Breathing Room
    # Back-Top-Right Phone (Title): 560x266 -> phone 612x294 at x=1138..1750, y=192..486 (paste 1090, 144)
    phone_title = make_landscape_phone_mockup("title_screen.png", 560, 266, angle=0, crop_left=12)
    img.alpha_composite(phone_title, (1090, 144))

    # Front-Bottom-Left Phone (In-Game Combat): 580x280 -> phone 632x308 at x=976..1608, y=434..742 (paste 928, 386)
    phone_combat = make_landscape_phone_mockup("hero_combat.png", 580, 280, angle=0)
    img.alpha_composite(phone_combat, (928, 386))

    img = img.convert("RGB")
    draw = ImageDraw.Draw(img)

    # Bottom Full-Width 4-Column Summary Strip (exact ftmt slide_01 bottom bar!)
    by1, by2 = 824, 948
    draw.rounded_rectangle([100, by1, 1820, by2], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    summary_cols = [
        ("담당 역할", "아트실 GUI파트장 (차장) · GUI/UX·UI 100%", "인게임 GUI 전담 · 신규 화면 UX/UI 선제 제안 · UGUI 프리팹"),
        ("진행 기간", "2016.05 – 2017.06 (1년 2개월)", "(주)블루스톤소프트 · 모바일 수집형 RPG 프로젝트"),
        ("디자인 시스템", "Glass · Light · Digital GUI 규격", "6대 시맨틱 컬러 · GODO/RAJDHANI · 7종 아이콘 · HUD 킷"),
        ("출시 및 성과", "마일스톤 3·4·5단계 100% 달성", "공통 프리팹·아틀라스 표준화로 제작 효율 20% 향상"),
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
    print("Generated slide_01.png (Aligned 2-Phone Landscape Gaming Hero)")

    # Also update Hub Thumbnail (assets/soulark_clean_devices.png) cleanly aligned (angle=0)
    hub_canvas = Image.new("RGBA", (1200, 760), (0, 0, 0, 0))
    h_title = make_landscape_phone_mockup("title_screen.png", 680, 316, angle=0, crop_left=12)
    h_combat = make_landscape_phone_mockup("hero_combat.png", 720, 344, angle=0)
    hub_canvas.alpha_composite(h_title, (380, 12))
    hub_canvas.alpha_composite(h_combat, (20, 316))
    hub_out = os.path.join(ROOT, "assets", "soulark_clean_devices.png")
    hub_canvas.save(hub_out, "PNG")
    print(f"Updated Hub Thumbnail -> {hub_out}")


# =========================================================
# SLIDE 02: Project Overview & Problem Definition (matches ftmt slide_02!)
# =========================================================
def make_slide_02():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "02  프로젝트 개요 & GUI 전략",
        "방대한 원작 웹툰 세계관, ", "UX/UI 선제 제안과 고대비 GUI로 완성",
        "인게임 UX/UI·GUI 전담 및 파트장으로서, 신규 컨텐츠의 UX/UI 화면안을 선제 제안·협업하며 모바일 최적 GUI 체계를 구축했습니다."
    )

    # Top 3 Problem / Challenge Cards (matches ftmt slide_02 3-column top structure)
    challenges = [
        ("PROACTIVE UX 01", "신규 컨텐츠의 빠른 시각화 & UX 제안",
         "다수의 신규 컨텐츠가 동시 개발되는 환경에서 초기 단계부터 UX/UI 화면안을 먼저 시각화해 제안함으로써 기획·개발 합의 속도를 높였습니다.",
         "선제 UX 제안", "초기 화면안 제안으로 방향성 조기 확정", CRIMSON),
        ("GUI FRICTION 02", "화려한 3D 전투 위 HUD 시인성 확보",
         "수집형 RPG 특유의 화려한 스킬 이펙트와 다층 정보(전투·월드·레이드·보패)를 작은 모바일 화면에서 직관적으로 구분해야 했습니다.",
         "Glass · Light", "고대비 다크 글래스 GUI 정립", GOLD),
        ("ENGINEERING GAP 03", "GUI 시안 ↔ Unity 엔진 구현 병목",
         "디자인 시안과 Unity3D 클라이언트 구현이 분리될 경우 다수 팝업·상점·던전 UI의 수정 라운드가 누적되어 마일스톤 일정이 지연됩니다.",
         "+20% 효율", "UGUI 프리팹 직접 리소스화", CYAN),
    ]
    cw, ch, gap = 556, 286, 26
    for i, (tag, title, desc, metric, msub, accent) in enumerate(challenges):
        cx = 100 + i * (cw + gap)
        cy = 216
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=cx + 26, cy=cy + 36, text=tag, font=get_font(9.2, 'bold'),
                  bg=SURFACE_DARK, border=accent, text_col=accent, pad_x=10, height=22)
        draw.text((cx + 26, cy + 64), title, font=get_font(15.5, 'bold'), fill=TEXT_MAIN)
        ty = cy + 100
        for l in wrap_text(desc, get_font(10.5, 'regular'), cw - 52, draw):
            draw.text((cx + 26, ty), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ty += 23
        draw.text((cx + 26, cy + 206), metric, font=get_font(26, 'black'), fill=accent)
        draw.text((cx + 26, cy + 250), msub, font=get_font(9.8, 'medium'), fill=TEXT_MUTED)

    # Bottom 2-Column Split (Left: Service Overview & Concept / Right: 3 Strategic Outcomes — matches ftmt slide_02!)
    # Left Card (x=100..940, y=528..962)
    draw.rounded_rectangle([100, 528, 940, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((128, 554), "PROJECT PROFILE & UX DIRECTION", font=get_font(11.5, 'bold'), fill=TEXT_MAIN)

    sub_cards = [
        ("원작 IP 기반 세계관", "이명진 작가('어쩐지 저녁', '라그나로크') 신작 웹툰 'SOUL ARK' 원작", EMERALD),
        ("타깃 플랫폼 & 엔진", "Android · iOS 멀티 해상도 대응 및 Unity3D UGUI 직접 구현", CYAN),
        ("비주얼 컨셉", "Glass(투명 유리) + Light(발광 피드백) + Digital(고대비 HUD)", GOLD),
        ("수행 역할 & 기여도", "아트실 GUI파트장(차장) · GUI/UX·UI 100% 전담 & 신규 화면 UX 선제 제안", VIOLET),
    ]
    sw_c, sh_c = 382, 160
    for idx, (st, sd, sc) in enumerate(sub_cards):
        col, row = idx % 2, idx // 2
        sx = 128 + col * (sw_c + 20)
        sy = 598 + row * (sh_c + 18)
        draw.rounded_rectangle([sx, sy, sx + sw_c, sy + sh_c], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=sx + 18, cy=sy + 30, text=st, font=get_font(9.5, 'bold'),
                  bg=BG_DARK, border=sc, text_col=sc, pad_x=10, height=22)
        ty = sy + 64
        for l in wrap_text(sd, get_font(10.8, 'medium'), sw_c - 36, draw):
            draw.text((sx + 18, ty), l, font=get_font(10.8, 'medium'), fill=TEXT_MAIN)
            ty += 24

    # Right Card (x=966..1820, y=528..962)
    draw.rounded_rectangle([966, 528, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((994, 554), "STRATEGIC OUTCOMES : 도출된 3대 게임 UX/UI 전략", font=get_font(11.5, 'bold'), fill=TEXT_MAIN)

    outcomes = [
        ("01", "모바일 최적 3축 화면 분산 & 원작 IP 연계",
         "AS-IS : 방대한 세계관과 다층 RPG 메뉴를 한 화면에 모아 초기 진입 장벽 발생",
         "TO-BE : 전투·월드·컨텐츠 3축 동선 분리 및 인게임 '만화방' 웹툰 뷰어 통합"),
        ("02", "Glass · Light · Digital 기반 고대비 전투 HUD",
         "AS-IS : 화려한 3D 전투 이펙트 위에서 스킬 쿨타임·HP·보스 경고 시인성 저하",
         "TO-BE : 반투명 다크 글래스 패널 + 발광 연계스킬 링 + 고대비 골드/레드 경고 체계"),
        ("03", "Unity3D UGUI 프리팹 모듈화 파이프라인 구축",
         "AS-IS : 20+ 팝업·상점·던전 UI의 개별 구현으로 수정 라운드 및 공수 증가",
         "TO-BE : Assets > Resources > UI 프리팹 표준화 및 직접 씬 조립으로 효율 20% 향상"),
    ]
    oy = 598
    for num, ot, asis, tobe in outcomes:
        draw.rounded_rectangle([994, oy, 1792, oy + 106], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw_pill(draw, left_x=1012, cy=oy + 24, text=num, font=get_font(9.2, 'black'),
                  bg=GOLD, border=GOLD, text_col=BG_DARK, pad_x=8, height=20)
        draw.text((1056, oy + 24), ot, font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((1012, oy + 52), asis, font=get_font(9.6, 'regular'), fill=(244, 114, 182))
        draw.text((1012, oy + 76), tobe, font=get_font(9.8, 'semibold'), fill=CYAN)
        oy += 118

    draw_standard_footer(draw, 2)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png (Standard Overview)")


# =========================================================
# SLIDE 03: Information Architecture & Core RPG User Flow (NEW — matches ftmt/mes standard!)
# =========================================================
def make_slide_03():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "03  화면 구조(IA) & 핵심 게임 루프",
        "UX/UI 선제 제안과 협업으로 정돈한 ", "3축 화면 구조 & 게임 루프",
        "기획팀의 핵심 시스템을 기반으로, 신규 화면 동선은 UX/UI 관점에서 선제 제안·협업하며 일관된 GUI 화면 구조를 완성했습니다."
    )

    # LEFT CARD: 3-Pillar Game IA Tree (x=100..844, y=214..962)
    lx, ly, lw, lh = 100, 214, 744, 748
    draw.rounded_rectangle([lx, ly, lx + lw, ly + lh], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_ia = draw_pill(draw, left_x=lx + 24, cy=ly + 34, text="INFORMATION ARCHITECTURE", font=get_font(9.5, 'bold'),
                      bg=(10, 36, 62), border=CYAN, text_col=CYAN, pad_x=11, height=22)
    draw.text((lx + 24 + bw_ia + 14, ly + 34), "소울아크 3축 메뉴 계층 구조", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Root Node
    rcx = lx + lw // 2
    draw.rounded_rectangle([rcx - 140, ly + 72, rcx + 140, ly + 124], radius=26, fill=CYAN, outline=CYAN, width=1)
    draw.text((rcx, ly + 98), "SOULARK 월드 광장 (허브)", font=get_font(12, 'black'), fill=BG_DARK, anchor='mm')

    # 3 IA Columns
    col_w = 216
    col_gap = 18
    c_start = lx + (lw - (col_w * 3 + col_gap * 2)) // 2
    col_cxs = [c_start + col_w // 2 + i * (col_w + col_gap) for i in range(3)]
    draw.line([(rcx, ly + 124), (rcx, ly + 158)], fill=(80, 110, 150), width=2)
    draw.line([(col_cxs[0], ly + 158), (col_cxs[2], ly + 158)], fill=(80, 110, 150), width=2)

    ia_cols = [
        ("01  전투 시스템", CYAN, ["스토리 모드 (스테이지)", "일반전투 · 연계스킬", "스토리 보스 출현전", "넷스피어 아레나 버프전", "레벨업 · 전투 결과 보상"]),
        ("02  월드 · 레이드", GOLD, ["타운 광장 · 커뮤니티", "생활 수집활동 (낚시/드릴)", "월드맵 (WORLD VIEW)", "프리미엄 영혼 교환소", "보스 난입 · 보스 레이드"]),
        ("03  메타 · 컨텐츠", VIOLET, ["포장마차 (요리 · 제작)", "아레나 (PvP 랭킹/편성)", "영웅도감 (수집 · 조합)", "행운의 룰렛 (미니게임)", "만화방 (웹툰) · 보패 강화"]),
    ]
    for i, (ct, col, items) in enumerate(ia_cols):
        cx = col_cxs[i]
        draw_arrow(draw, cx, ly + 158, cx, ly + 188, col=col, width=2)
        x1, x2 = cx - col_w // 2, cx + col_w // 2
        draw.rounded_rectangle([x1, ly + 188, x2, ly + 236], radius=12, fill=SURFACE_DARK, outline=col, width=2)
        draw.text((cx, ly + 212), ct, font=get_font(11.5, 'bold'), fill=col, anchor='mm')

        iy = ly + 256
        for it in items:
            draw.rounded_rectangle([x1, iy, x2, iy + 68], radius=10, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
            draw.text((cx, iy + 34), it, font=get_font(10.2, 'semibold'), fill=TEXT_MAIN, anchor='mm')
            iy += 80

    # Bottom IA Note
    draw.rounded_rectangle([lx + 24, ly + lh - 68, lx + lw - 24, ly + lh - 20], radius=10, fill=(10, 36, 62), outline=BORDER_GLOW, width=1)
    draw.text((rcx, ly + lh - 44), "전투·월드·메타 3축 분산 구조로 모든 핵심 컨텐츠에 최대 2-Tap 이내 직관 진입",
              font=get_font(10.2, 'bold'), fill=CYAN, anchor='mm')

    # RIGHT CARD: Core RPG Loop & User Flow (x=870..1820, y=214..962)
    rx, ry, rw, rh = 870, 214, 950, 748
    draw.rounded_rectangle([rx, ry, rx + rw, ry + rh], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_fl = draw_pill(draw, left_x=rx + 24, cy=ry + 34, text="CORE GAME LOOP & FLOW", font=get_font(9.5, 'bold'),
                      bg=(46, 36, 12), border=GOLD, text_col=GOLD, pad_x=11, height=22)
    draw.text((rx + 24 + bw_fl + 14, ry + 34), "진입 → 탐색 분기 → 전투·레이드 → 보상·성장 순환 플로우", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # 4 Vertical Phase Swimlanes inside Right Card (matches ftmt slide_05 4-phase flow!)
    phases = [
        ("PHASE 01", "진입 & 허브", CYAN, [
            ("타이틀 · 로그인", "SOUL ARK 스플래시\n계정 연동 · 캐릭터 찾기", SURFACE_DARK, CYAN),
            ("월드 광장 허브", "실시간 커뮤니티 · 퀵메뉴\n재화 HUD 상단 고정", SURFACE_DARK, BORDER_DARK),
            ("월드맵 (WORLD VIEW)", "홀로그램 디지털 맵\n전체 컨텐츠 원터치 이동", SURFACE_DARK, BORDER_DARK),
        ]),
        ("PHASE 02", "모드 분기", GOLD, [
            ("스토리 스테이지", "노멀/하드 난이도 선택\n챕터 별점 보상 확인", SURFACE_DARK, GOLD),
            ("보스 난입 · 레이드", "광장 긴급 보스 알림\n실시간 딜량 랭킹전", SURFACE_DARK, CRIMSON),
            ("아레나 · 생활 컨텐츠", "5인 파티 PvP 편성\n낚시/드릴/포장마차", SURFACE_DARK, BORDER_DARK),
        ]),
        ("PHASE 03", "전투 & 인터랙션", VIOLET, [
            ("실시간 턴 전투", "Glass HUD · HP/턴바\n데미지 수치 즉각 피드백", SURFACE_DARK, VIOLET),
            ("연계스킬 발광", "조건 달성 시 스킬 링\n원터치 콤보 액션", SURFACE_DARK, CYAN),
            ("보스 WARNING", "위험 패턴 경고 배너\nTIME OVER 긴장 연출", SURFACE_DARK, CRIMSON),
        ]),
        ("PHASE 04", "보상 & 성장 순환", EMERALD, [
            ("승리 3성 & 레벨업", "경험치·스태미나/COST\n즉각 성장 피드백", SURFACE_DARK, EMERALD),
            ("소환 · 영혼 교환소", "캐릭터/장비 1·10회 소환\n프리미엄 영혼 교환", SURFACE_DARK, GOLD),
            ("영웅도감 · 보패 · 만화방", "8조각 보패 등급업\n원작 웹툰 리텐션 루프", SURFACE_DARK, CYAN),
        ]),
    ]
    pw = 212
    pgap = 16
    p_start = rx + 24
    for i, (pn, pt, pcol, nodes) in enumerate(phases):
        px = p_start + i * (pw + pgap)
        py_top = ry + 72
        py_bot = ry + rh - 86
        draw.rounded_rectangle([px, py_top, px + pw, py_bot], radius=14, fill=(10, 17, 30), outline=BORDER_DARK, width=1)
        draw_pill(draw, cx=px + pw // 2, cy=py_top + 26, text=pn, font=get_font(8.8, 'bold'),
                  bg=SURFACE_DARK, border=pcol, text_col=pcol, pad_x=10, height=20)
        draw.text((px + pw // 2, py_top + 54), pt, font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='mm')

        ny = py_top + 86
        for j, (nt, nd, nbg, nbd) in enumerate(nodes):
            draw.rounded_rectangle([px + 14, ny, px + pw - 14, ny + 136], radius=11, fill=nbg, outline=nbd, width=1)
            draw.text((px + pw // 2, ny + 30), nt, font=get_font(10.5, 'bold'), fill=TEXT_MAIN, anchor='mm')
            ty = ny + 62
            for line in nd.split('\n'):
                draw.text((px + pw // 2, ty), line, font=get_font(9.2, 'regular'), fill=TEXT_SUB, anchor='mm')
                ty += 22
            if j < 2:
                draw_arrow(draw, px + pw // 2, ny + 136, px + pw // 2, ny + 162, col=(72, 100, 138), width=2)
            ny += 164

        if i < 3:
            draw_arrow(draw, px + pw, py_top + 290, px + pw + pgap, py_top + 290, col=pcol, width=2)

    draw.rounded_rectangle([rx + 24, ry + rh - 68, rx + rw - 24, ry + rh - 20], radius=10, fill=(24, 38, 28), outline=EMERALD, width=1)
    draw.text((rx + rw // 2, ry + rh - 44), "전투 보상 → 영웅 소환·보패 강화 → 상위 스테이지/레이드 재도전으로 이어지는 완결형 수집 RPG 리텐션 루프",
              font=get_font(10.2, 'bold'), fill=EMERALD, anchor='mm')

    draw_standard_footer(draw, 3)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png (Standard IA & Core Flow)")


# =========================================================
# SLIDE 04: Complete Game UI Design System (Dark Glass)
# =========================================================
def make_slide_04():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "04  게임 디자인 시스템",
        "Glass · Light · Digital 기반 ", "소울아크 통합 게임 디자인 시스템",
        "GLASS 재질 위 디지털 빛을 투영하는 디자인 철학을 시맨틱 컬러·타이포 스케일·개별 게임 아이콘·인게임 UI 컴포넌트 규격으로 완성했습니다."
    )

    lx, lw = 100, 840

    # 01. Color Tokens
    draw.rounded_rectangle([lx, 214, lx + lw, 468], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 234), "01. CONCEPT & SEMANTIC COLOR TOKENS", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 26, 260), "Glass(반투명 깊이) · Light(발광 피드백) · Digital(고대비 HUD) 기반 6대 시맨틱 컬러", font=get_font(11.2, 'medium'), fill=TEXT_SUB)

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

    # 02. Typography Scale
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

    # 03. Individual Sliced Icons
    draw.rounded_rectangle([lx, 736, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 756), "03. SLICED GAME ICONOGRAPHY (7 CORE ICONS)", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((lx + 26, 782), "원본 아이콘 스트립에서 개별 슬라이스해 일관된 터치 영역과 시인성을 검증한 핵심 아이콘 세트", font=get_font(10.8, 'regular'), fill=TEXT_SUB)

    icon_labels = ["턴 게이지", "소셜·채팅", "인벤토리", "강화·업", "월드·속성", "S 등급", "별점 평가"]
    iw_tile = 102
    for i, lbl in enumerate(icon_labels, 1):
        tx = lx + 26 + (i - 1) * (iw_tile + 12)
        ty_box = 816
        draw.rounded_rectangle([tx, ty_box, tx + iw_tile, ty_box + 124], radius=12, fill=(9, 18, 32), outline=BORDER_DARK, width=1)
        ic_im = Image.open(os.path.join(SLICE_DIR, f"icon_{i:02d}.png")).convert("RGB")
        sc = min(64 / ic_im.width, 64 / ic_im.height)
        nw, nh = int(ic_im.width * sc), int(ic_im.height * sc)
        ic_res = ic_im.resize((nw, nh), Image.Resampling.LANCZOS)
        img.paste(ic_res, (tx + (iw_tile - nw) // 2, ty_box + 16 + (64 - nh) // 2))
        draw.text((tx + iw_tile // 2, ty_box + 102), lbl, font=get_font(9.2, 'semibold'), fill=TEXT_SUB, anchor='mm')

    # RIGHT COLUMN: Component Kit + Applied HUD
    rx, rw = 966, 854
    draw.rounded_rectangle([rx, 214, rx + rw, 602], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((rx + 26, 234), "04. PRODUCTION GAME UI COMPONENT KIT", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((rx + 26, 260), "인게임 전투·상점·로비에 공통 적용된 Glass/Gold/Cyan UI 컴포넌트 규격", font=get_font(11.2, 'regular'), fill=TEXT_SUB)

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

    draw.rounded_rectangle([rx + 26, 434, rx + 430, 502], radius=10, fill=(58, 18, 22), outline=CRIMSON, width=2)
    draw.text((rx + 228, 456), "WARNING  ·  보스 출현", font=get_font(12, 'black'), fill=(255, 228, 230), anchor='mm')
    draw.text((rx + 228, 482), "긴급 전투 패턴 경고 배너 (High-Contrast Red Glass)", font=get_font(8.8, 'medium'), fill=(252, 165, 165), anchor='mm')

    draw.rounded_rectangle([rx + 448, 434, rx + rw - 26, 502], radius=10, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
    draw.text((rx + 464, 468), "연계스킬", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')
    for i, (rc, rtxt) in enumerate([(VIOLET, "3"), (VIOLET, "5"), (CYAN, "MAX")]):
        rcx = rx + 580 + i * 78
        draw.ellipse([rcx - 24, 444, rcx + 24, 492], fill=(16, 26, 44), outline=rc, width=3)
        draw.text((rcx, 468), rtxt, font=get_font(9.5, 'black'), fill=TEXT_MAIN, anchor='mm')

    tabs = [("노멀 (Active)", GOLD, (15, 23, 42)), ("하드 (Inactive)", SURFACE_DARK, TEXT_SUB),
            ("S등급 · SSR", VIOLET, TEXT_MAIN), ("★ ★ ★ 클리어", (28, 42, 66), GOLD)]
    tx = rx + 26
    for tt, tbg, tfg in tabs:
        tw_b = 190
        draw.rounded_rectangle([tx, 522, tx + tw_b, 574], radius=10, fill=tbg, outline=BORDER_DARK, width=1)
        draw.text((tx + tw_b // 2, 548), tt, font=get_font(10.2, 'bold'), fill=tfg, anchor='mm')
        tx += tw_b + 14

    draw.rounded_rectangle([rx, 622, rx + rw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((rx + 26, 642), "05. APPLIED IN-GAME COMBAT HUD", font=get_font(10, 'bold'), fill=CYAN)
    draw.text((rx + 278, 642), "실제 스토리모드 전투 화면 적용 결과 (Glass HUD · 연계스킬 발광 · 수치 시인성)", font=get_font(10.2, 'medium'), fill=TEXT_SUB)
    paste_clean_screen(img, draw, "hero_combat.png", rx + 24, 672, rw - 48, 272, radius=12, border_col=BORDER_GLOW)

    draw_standard_footer(draw, 4)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png (Design System)")


# =========================================================
# SLIDE 05: Unity3D UGUI & Prefab Pipeline
# =========================================================
def make_slide_05():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "05  Unity3D UGUI & 프리팹 파이프라인",
        "시안을 넘어 Unity3D 엔진까지, ", "UGUI 씬·프리팹 리소스 파이프라인",
        "Unity3D 엔진 내에서 직접 소환 상점 UGUI 씬 구성, RectTransform 앵커 대응, 프리팹 리소스화 및 화면 인터랙션 애니메이션을 수행했습니다."
    )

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

    c2x, c2w = 848, 376
    draw.rounded_rectangle([c2x, 214, c2x + c2w, 756], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=c2x + 20, cy=248, text="02  RECT TRANSFORM", font=get_font(9.2, 'bold'),
              bg=(36, 26, 68), border=VIOLET, text_col=(196, 181, 253), pad_x=10, height=22)
    paste_clean_screen(img, draw, "ugui_inspector.png", c2x + 20, 278, c2w - 40, 456, radius=12, border_col=(72, 100, 138))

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

    draw_standard_footer(draw, 5)
    img.save(os.path.join(OUT_DIR, "slide_05.png"), quality=95)
    print("Generated slide_05.png (UGUI Pipeline)")


# =========================================================
# SHARED MINIMAL DARK 3x2 SHOWCASE (Slides 06, 07, 08)
# =========================================================
def make_3x2_showcase(out_name, page_num, pill, title_w, title_c, subtitle, items):
    img, draw = new_dark_canvas()
    draw_standard_header(draw, pill, title_w, title_c, subtitle)

    cw, ch = 556, 366
    gx, gy = 26, 22
    for idx, (num, title, desc, fn) in enumerate(items):
        col, row = idx % 3, idx // 3
        cx = 100 + col * (cw + gx)
        cy = 214 + row * (ch + gy)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        paste_clean_screen(img, draw, fn, cx + 14, cy + 14, cw - 28, 290, radius=11, border_col=(42, 66, 98))
        draw.text((cx + 18, cy + 322), num, font=get_font(10.5, 'black'), fill=CYAN, anchor='lm')
        draw.text((cx + 50, cy + 322), title, font=get_font(11.8, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((cx + 18, cy + 346), desc, font=get_font(9.8, 'regular'), fill=TEXT_MUTED, anchor='lm')

    draw_standard_footer(draw, page_num)
    img.save(os.path.join(OUT_DIR, out_name), quality=95)
    print(f"Generated {out_name}")


# =========================================================
# SLIDE 09: Business Impact & STAR Retrospective
# =========================================================
def make_slide_09():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "09  비즈니스 임팩트 & 회고",
        "마일스톤 100% 완수와 제작 효율 20% 향상, ", "실전 게임 UX/UI 성과 & 회고",
        "블루스톤소프트 아트실 GUI파트장으로서 1년 2개월간 SOULARK 전체 인게임 UX/UI를 총괄하며 달성한 정량 성과와 STAR 기반 실무 회고입니다."
    )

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
        ("STAR RETROSPECTIVE 01", "UX/UI 선제 제안을 통한 협업 주도와 RPG GUI 체계 정제",
         [
             ("S · Situation", "신규 수집형 RPG의 20+ 핵심 컨텐츠(전투·월드·레이드·만화방·보패)가 동시 개발되며 빠른 화면 방향성 합의가 필요한 상황."),
             ("T · Task", "기획·개발팀이 즉시 공감하고 의사결정할 수 있는 직관적인 화면 구조와 일관된 비주얼 톤앤매너 정립 필요."),
             ("A · Action", "신규 화면의 UX/UI 구조와 동선을 먼저 시각화해 선제 제안·협업하고, Glass·Light·Digital GUI 규격으로 전 화면을 통일."),
             ("R · Result", "기획·클라이언트 간 커뮤니케이션 속도와 완성도를 동시에 높이며 마일스톤 3·4·5단계 심사 100% 통과."),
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

    draw_standard_footer(draw, 9)
    img.save(os.path.join(OUT_DIR, "slide_09.png"), quality=95)
    print("Generated slide_09.png (Outcomes & STAR)")


def main():
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()
    make_slide_05()

    make_3x2_showcase(
        "slide_06.png", 6, "06  핵심 UI · 전투 화면",
        "즉각적 스킬 판단과 타격감을 극대화한 ", "스토리·보스·아레나 6대 전투 UI",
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
        "slide_07.png", 7, "07  핵심 UI · 월드 & 보스 레이드",
        "광장 커뮤니티부터 실시간 보스 레이드까지, ", "6대 월드 탐색 UX/UI",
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
        "slide_08.png", 8, "08  핵심 UI · 메타 컨텐츠",
        "장기 리텐션과 원작 IP 몰입을 이끄는 ", "포장마차·아레나·만화방·보패 6대 컨텐츠",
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

    make_slide_09()

    imgs = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert("RGB") for i in range(1, TOTAL_SLIDES + 1)]
    pdf_path = os.path.join(BASE_DIR, "SoulArk_Game_UXUI_Portfolio.pdf")
    imgs[0].save(pdf_path, save_all=True, append_images=imgs[1:], resolution=100.0)
    print(f"Compiled {TOTAL_SLIDES}p Standardized Dark PDF -> {pdf_path}")


if __name__ == "__main__":
    main()
