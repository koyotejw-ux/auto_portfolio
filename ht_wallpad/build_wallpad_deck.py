import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\ht_wallpad"
ASSETS_DIR = os.path.join(BASE_DIR, "assets")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# HT Brand Identity Palette (Signature Crimson + Smart Home Slate)
HT_RED = (244, 0, 68)          # #F40044 HT Signature Magenta-Red
HT_DARK = (190, 18, 60)        # #BE123C Deep Crimson
HT_BLUE = (37, 99, 235)        # #2563EB Smart Control Blue
HT_TEAL = (13, 148, 136)       # #0D9488 IoT Info Teal
BG_LIGHT = (248, 250, 252)     # #F8FAFC AIA-grade soft slate canvas
BG_HERO = (250, 252, 255)
CARD_LIGHT = (255, 255, 255)
BORDER_LIGHT = (226, 232, 240)
TEXT_MAIN = (15, 23, 42)
TEXT_SUB = (71, 85, 105)

TOTAL_SLIDES = 15

def get_font(size, weight='bold'):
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
    for fn in candidates.get(weight, candidates['regular']):
        for d in font_paths:
            fp = os.path.join(d, fn)
            if os.path.exists(fp):
                try:
                    return ImageFont.truetype(fp, int(round(size * 1.33)))
                except Exception:
                    pass
    return ImageFont.load_default()

def get_exact_font(px_size, weight='bold'):
    """Exact pixel-sized Pretendard font matching AIA+ Gold Standard header typography."""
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

def draw_pill(draw, cx=None, cy=0, text="", font=None, theme='red', pad_x=12, height=24, left_x=None, solid=False):
    themes = {
        'red': {
            'bg': HT_RED if solid else (255, 241, 244),
            'border': HT_RED,
            'text': (255, 255, 255) if solid else HT_RED
        },
        'blue': {
            'bg': HT_BLUE if solid else (239, 246, 255),
            'border': HT_BLUE,
            'text': (255, 255, 255) if solid else HT_BLUE
        },
        'teal': {
            'bg': HT_TEAL if solid else (240, 253, 250),
            'border': HT_TEAL,
            'text': (255, 255, 255) if solid else HT_TEAL
        },
        'dark': {
            'bg': TEXT_MAIN if solid else (241, 245, 249),
            'border': TEXT_MAIN if solid else (203, 213, 225),
            'text': (255, 255, 255) if solid else TEXT_MAIN
        },
        'gray': {
            'bg': (241, 245, 249),
            'border': (203, 213, 225),
            'text': (100, 116, 139)
        }
    }
    th = themes.get(theme, themes['red'])
    tw = draw.textlength(text, font=font)
    bw = tw + pad_x * 2
    if left_x is not None:
        x1, x2 = left_x, left_x + bw
    else:
        x1, x2 = cx - bw // 2, cx + bw // 2
    y1, y2 = cy - height // 2, cy + height // 2
    draw.rounded_rectangle([x1, y1, x2, y2], radius=height // 2, fill=th['bg'], outline=th['border'], width=1)
    draw.text(((x1 + x2) // 2, cy), text, font=font, fill=th['text'], anchor='mm')
    return bw

def draw_header(draw, slide_num, cat, title_dark, title_accent, subtitle, right_badge=None):
    draw.line([(100, 48), (1820, 48)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=78, text=f"{slide_num:02d} {cat}", font=get_exact_font(14, 'bold'), theme='red', pad_x=12, height=26)
    if right_badge:
        txt, th = right_badge
        bw = draw.textlength(txt, font=get_exact_font(13, 'bold')) + 28
        draw_pill(draw, left_x=1820 - bw, cy=78, text=txt, font=get_exact_font(13, 'bold'), theme=th, solid=True, pad_x=14, height=28)

    # Exact AIA+ Gold Standard Title & Thin Hairline Divider Spec
    f_t = get_exact_font(33, 'bold')
    if "|" in title_dark:
        left_part = title_dark.split("|")[0].rstrip()
        w_left = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_MAIN)
        sep_x = int(round(100 + w_left + 16))
        draw.line([(sep_x, 124), (sep_x, 150)], fill=(203, 213, 225), width=2)
        draw.text((sep_x + 16, 118), title_accent.lstrip(), font=f_t, fill=HT_RED)
    else:
        w_d = draw.textlength(title_dark, font=f_t)
        draw.text((100, 118), title_dark, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + w_d, 118), title_accent, font=f_t, fill=HT_RED)

    draw.text((100, 164), subtitle, font=get_exact_font(15, 'regular'), fill=TEXT_SUB)

def draw_footer(draw, slide_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_LIGHT, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "HT · ANDROID CUSTOM WALLPAD"
    draw.text((100, 1018), brand, font=f_b, fill=HT_RED)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   현대HT 차세대 스마트홈 Android Custom OS UX/UI", font=get_font(11, 'medium'), fill=(148, 163, 184))
    draw.text((1060, 1018), "현대건설 · 현대엔지니어링 · 대우건설 1군 건설사 적용 플래그십 라인업", font=get_font(10.5, 'medium'), fill=(148, 163, 184), anchor='mt')
    draw.text((1820, 1018), f"PAGE {slide_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')

# -------------------------------------------------------------
# SLIDE 01: HERO COVER (Clean Editorial + Real Wallpad Device)
# -------------------------------------------------------------
def make_slide_01():
    base = Image.new('RGBA', (W, H), (*BG_HERO, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([860, 80, 1880, 820], fill=(244, 0, 68, 22))
    gd.ellipse([1040, 200, 1780, 760], fill=(37, 99, 235, 16))
    glow = glow.filter(ImageFilter.GaussianBlur(130))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    draw.line([(100, 52), (1820, 52)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=76, text="FLAGSHIP SMART HOME OS CASE STUDY", font=get_font(11, 'bold'), theme='red', pad_x=12, height=28)
    meta = "Android Custom OS  ·  2018.05 - 2024.02  ·  참여율 100% (Main/Sub)  ·  PL · UX · UI · GUI"
    draw.text((1820, 76), meta, font=get_font(12.5, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 132), "HYUNDAI HT · ANDROID CUSTOM WALLPAD", font=get_font(12.5, 'bold'), fill=HT_RED)
    draw.text((100, 162), "온 가족의 일상을 잇다,", font=get_font(30, 'bold'), fill=TEXT_MAIN)
    draw.text((100, 214), "HT Android Custom WALLPAD", font=get_font(38, 'black'), fill=HT_RED)

    sub1 = "기존 리눅스 월패드를 Android Custom OS로 전면 전환하고,"
    sub2 = "부팅·런처·앱 서랍·모바일 앱 연동까지 전 세대 스마트홈 UX 표준을 완성했습니다."
    draw.text((100, 294), sub1, font=get_font(13, 'regular'), fill=(71, 85, 105))
    draw.text((100, 320), sub2, font=get_font(13, 'semibold'), fill=(30, 41, 59))

    strengths = [
        ("01", "OS 전면 전환", "Linux → Android Custom OS 아키텍처", "Boot to Launcher",
         "부팅·초기동기화·홈 런처·공통 시스템바까지 커스텀 OS 전 단계를 일관 설계"),
        ("02", "경쟁 우위 UX", "업계 최초 앱 서랍 & 통합 알림 센터", "App Drawer & Alert",
         "경쟁 4사에 없던 3대 카테고리 앱 서랍·공통 네비게이션바·실시간 알림 도입"),
        ("03", "유니버설 디자인", "전 세대 가족 공용 고대비 UX", "Barrier-Free UI",
         "원거리 고대비 타이포·대형 터치 타깃으로 온 가족 오작동 제로 제어 환경 구현"),
        ("04", "멀티 디바이스", "월패드 · imazu 2.0 · IoT 앱 실시간 연동", "Cross-Device Sync",
         "도어폰·로비폰·월패드·모바일 앱(imazu 2.0/IoT) UI 및 양방향 연동 전담 설계")
    ]
    max_bw = max(draw.textlength(t, font=get_font(10, 'bold')) + 16 for _, t, _, _, _ in strengths)
    title_x = int(round(144 + max_bw + 18))

    ky = 392
    for idx, (num, tag, tko, ten, desc) in enumerate(strengths):
        rcy = ky + 14
        draw.rounded_rectangle([100, ky + 1, 134, ky + 27], radius=6, fill=(241, 245, 249), outline=(203, 213, 225), width=1)
        draw.text((117, rcy), num, font=get_font(11, 'bold'), fill=HT_RED, anchor='mm')
        draw_pill(draw, left_x=144, cy=rcy, text=tag, font=get_font(10, 'bold'), theme='red', pad_x=8, height=24)
        f_tk = get_font(14, 'bold')
        draw.text((title_x, rcy), tko, font=f_tk, fill=TEXT_MAIN, anchor='lm')
        wtk = draw.textlength(tko, font=f_tk)
        draw.text((title_x + wtk + 10, rcy), f"·  {ten}", font=get_font(11, 'medium'), fill=TEXT_SUB, anchor='lm')
        lines = wrap_text(desc, get_font(11.5, 'regular'), 736, draw)
        dy = ky + 40
        for l in lines[:2]:
            draw.text((144, dy), l, font=get_font(11.5, 'regular'), fill=(71, 85, 105))
            dy += 19
        if idx < 3:
            draw.line([(100, ky + 78), (880, ky + 78)], fill=BORDER_LIGHT, width=1)
        ky += 96

    # Right Side: Dual-Theme Flagship HT Wallpad Hero Mockup (Dark Wave Back + Vivid Aurora Front)
    vivid_path = os.path.join(ASSETS_DIR, "wallpad_hero_vivid.png")
    dark_path = os.path.join(ASSETS_DIR, "wallpad_hero_dark.png")
    if os.path.exists(vivid_path):
        # Subtle ambient studio glow behind dual hardware showcase
        glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        gdraw = ImageDraw.Draw(glow)
        gdraw.ellipse([1040, 140, 1810, 740], fill=(105, 119, 250, 26))
        gdraw.ellipse([930, 280, 1580, 790], fill=(244, 0, 68, 22))
        glow = glow.filter(ImageFilter.GaussianBlur(72))
        base = Image.alpha_composite(base, glow)

        # 1) Back Layer: Dark Wave Edition reconstructed to EXACT 16:10 Wallpad ratio (1253x781 -> 720x449)
        if os.path.exists(dark_path):
            dark_raw = Image.open(dark_path).convert('RGBA')
            full_w = int(round(dark_raw.height * (1024 / 638)))  # 1253px (exact 16:10 ratio)
            pad_l = full_w - dark_raw.width  # 229px missing on left
            dark_im = Image.new('RGBA', (full_w, dark_raw.height), (0, 0, 0, 0))
            dark_im.paste(dark_raw, (pad_l, 0))

            # Extend top/bottom horizontal bezel & dark navy screen background across x=58..pad_l
            top_strip = dark_raw.crop((100, 0, 100 + (pad_l - 58), 56))
            bot_strip = dark_raw.crop((100, 668, 100 + (pad_l - 58), dark_raw.height))
            dark_im.paste(top_strip, (58, 0))
            dark_im.paste(bot_strip, (58, 668))
            d_dk = ImageDraw.Draw(dark_im)
            d_dk.rectangle([58, 56, pad_l, 668], fill=(19, 22, 30, 255))
            # Complete the left edge of the Weather card seamlessly (matches card fill 32,31,33)
            d_dk.rounded_rectangle([166, 139, pad_l + 150, 624], radius=24, fill=(32, 31, 33, 255))
            d_dk.text((196, 159), "날씨 날짜 정보", font=get_font(20, 'medium'), fill=(228, 228, 231, 255))
            # Mirror exact 58px right silver+dark metallic bezel onto left edge (x=0..58)
            left_bz = dark_raw.crop((966, 0, 1024, dark_raw.height)).transpose(Image.FLIP_LEFT_RIGHT)
            dark_im.paste(left_bz, (0, 0))

            dw = 720
            dh = int(round(dw * (638 / 1024)))  # 449px (exact 16:10 Wallpad ratio)
            dark_res = dark_im.resize((dw, dh), Image.Resampling.LANCZOS)
            dx, dy = 1820 - dw, 152

            # Soft recessed shadow for back wallpad
            sh_b = Image.new('RGBA', (dw + 80, dh + 80), (0, 0, 0, 0))
            ImageDraw.Draw(sh_b).rounded_rectangle([36, 42, dw + 40, dh + 42], radius=24, fill=(15, 23, 42, 62))
            sh_b = sh_b.filter(ImageFilter.GaussianBlur(24))
            base.paste(sh_b, (dx - 36, dy - 32), sh_b)
            base.paste(dark_res, (dx, dy), dark_res)

            # Floating top-right theme badge aligned cleanly above back wallpad
            draw = ImageDraw.Draw(base)
            draw_pill(draw, left_x=1662, cy=128, text="DARK WAVE EDITION", font=get_font(9.5, 'bold'), theme='dark', solid=True, pad_x=12, height=24)

        # 2) Front Layer: Vivid Aurora Flagship Wallpad (focal hero hardware, same 16:10 ratio)
        vivid_im = Image.open(vivid_path).convert('RGBA')
        tw = 740
        th = int(round(tw * (vivid_im.height / vivid_im.width)))  # 461px
        vivid_res = vivid_im.resize((tw, th), Image.Resampling.LANCZOS)
        px, py = 932, 278

        # Multi-layer studio elevation shadow (ambient + contact shadow for crisp separation from back device)
        sh_amb = Image.new('RGBA', (tw + 120, th + 120), (0, 0, 0, 0))
        ImageDraw.Draw(sh_amb).rounded_rectangle([54, 68, tw + 66, th + 68], radius=28, fill=(15, 23, 42, 85))
        sh_amb = sh_amb.filter(ImageFilter.GaussianBlur(34))
        base.paste(sh_amb, (px - 56, py - 46), sh_amb)

        sh_ct = Image.new('RGBA', (tw + 40, th + 40), (0, 0, 0, 0))
        ImageDraw.Draw(sh_ct).rounded_rectangle([18, 24, tw + 22, th + 24], radius=24, fill=(15, 23, 42, 55))
        sh_ct = sh_ct.filter(ImageFilter.GaussianBlur(10))
        base.paste(sh_ct, (px - 20, py - 16), sh_ct)

        base.paste(vivid_res, (px, py), vivid_res)

    draw = ImageDraw.Draw(base)
    bar_y, bar_h = 840, 116
    draw.rounded_rectangle([100, bar_y, 1820, bar_y + bar_h], radius=16, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
    col_w = 1720 // 4
    specs = [
        ("담당 역할", "팀장(PL) · 초기 단독 구축 & 팀 빌딩", "월패드·HT HOME·imazu 2.0 초기 단독 기획/디자인 후 UX개발팀 신설·디렉팅"),
        ("진행 기간", "2018.05 - 2024.02 (6년 장기)", "리눅스 → Android Custom OS 전면 전환 및 1군 건설사 라인업 확장"),
        ("디자인 시스템", "W3C · Figma 시맨틱 토큰 체계", "비비드·다크 멀티 테마 · 7~24인치 멀티 폼팩터 · 공통 시스템바"),
        ("출시 및 성과", "1군 건설사 양산 & 모바일 앱·로비폰 확장", "현대·포스코·금호·한양·대우건설 적용 · imazu 2.0 / 안면인식 로비폰")
    ]
    for i, (cat, vb, vd) in enumerate(specs):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, bar_y + 20), (cx, bar_y + bar_h - 20)], fill=BORDER_LIGHT, width=1)
        draw.text((cx + 28, bar_y + 20), cat, font=get_font(10.5, 'bold'), fill=HT_RED)
        draw.text((cx + 28, bar_y + 45), vb, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        draw.text((cx + 28, bar_y + 76), vd, font=get_font(10.5, 'regular'), fill=TEXT_SUB)

    draw_footer(draw, 1)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")

# -------------------------------------------------------------
# SLIDE 03: COMPETITOR ANALYSIS
# -------------------------------------------------------------
def make_slide_03():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 2, "COMPETITOR ANALYSIS",
        "Competitor Analysis | ", "주요 경쟁 4사(K·C·S·L사) 기능 비교 및 HT 차별화 전략",
        "안드로이드 OS를 도입한 경쟁 월패드 4사의 UX 공백을 진단하고, HT만의 3대 핵심 OS 차별화 기능을 정의했습니다.",
        right_badge=("BENCHMARK MATRIX", "red")
    )

    # Top Matrix Card (y=215..670)
    my, mh = 215, 455
    draw.rounded_rectangle([100, my, 1820, my + mh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_m = draw_pill(draw, left_x=130, cy=my + 36, text="4-COMPANY BENCHMARK MATRIX", font=get_font(10, 'bold'), theme='dark', pad_x=10, height=24)
    draw.text((130 + bw_m + 14, my + 36), "경쟁사(K·C·S·L사) 대비 HT Android Custom OS 핵심 기능 비교", font=get_font(13.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    cols = ["Company / Function", "K사", "C사", "S사", "L사", "HT Android Custom (Ours)"]
    col_ws = [340, 210, 210, 210, 210, 420]
    gap = 12
    gx = 130
    gy = my + 72

    cur_x = gx
    for idx, (cname, cw) in enumerate(zip(cols, col_ws)):
        is_ht = (idx == 5)
        bg = HT_RED if is_ht else ((30, 41, 59) if idx == 0 else (241, 245, 249))
        tc = (255, 255, 255) if (is_ht or idx == 0) else TEXT_MAIN
        draw.rounded_rectangle([cur_x, gy, cur_x + cw, gy + 54], radius=10, fill=bg)
        draw.text((cur_x + cw // 2, gy + 27), cname, font=get_font(13.5, 'bold'), fill=tc, anchor='mm')
        cur_x += cw + gap

    rows = [
        ("Apply Android OS", "O", "O", "O", "O", "O  ·  Full Custom OS (부팅~런처)"),
        ("APP Drawer (앱 서랍)", "X", "X", "X", "X", "O  ·  3대 카테고리 앱 서랍 최초 도입"),
        ("Common Navigation Bar", "X", "△", "X", "X", "O  ·  전 화면 일관 하단 시스템바"),
        ("Notification System", "△", "△", "△", "△", "O  ·  택배·방문 실시간 통합 알림")
    ]
    ry = gy + 66
    rh = 68
    for r_label, k_v, c_v, s_v, l_v, ht_v in rows:
        vals = [r_label, k_v, c_v, s_v, l_v, ht_v]
        cur_x = gx
        for idx, (val, cw) in enumerate(zip(vals, col_ws)):
            is_ht = (idx == 5)
            if idx == 0:
                bg, bd, tc, fw = (248, 250, 252), BORDER_LIGHT, TEXT_MAIN, 'bold'
            elif is_ht:
                bg, bd, tc, fw = (255, 241, 244), HT_RED, HT_DARK, 'bold'
            else:
                bg = (248, 250, 252)
                bd = BORDER_LIGHT
                tc = (225, 29, 72) if val == "X" else ((217, 119, 6) if val == "△" else (16, 185, 129))
                fw = 'black'
            draw.rounded_rectangle([cur_x, ry, cur_x + cw, ry + rh], radius=10, fill=bg, outline=bd, width=2 if is_ht else 1)
            f_sz = 13 if idx in [0, 5] else 18
            draw.text((cur_x + cw // 2, ry + rh // 2), val, font=get_font(f_sz, fw), fill=tc, anchor='mm')
            cur_x += cw + gap
        ry += rh + 12

    # Bottom 3 Strategic Differentiation Cards (y=695..955)
    sy, sh = 695, 260
    sw = (1720 - 48) // 3
    diffs = [
        ("DIFFERENTIATION 01", "직관적 앱 서랍(App Drawer) 최초 도입",
         "복잡한 뎁스에 흩어진 전체 기능을 '소통·제어·정보' 3대 카테고리 앱 서랍으로 집약해 1초 탐색 실현", "red"),
        ("DIFFERENTIATION 02", "전 화면 공통 네비게이션바 표준화",
         "화면마다 제각각이던 조작 방식을 안드로이드 표준 공통 시스템바로 통일해 학습 비용 제로화", "blue"),
        ("DIFFERENTIATION 03", "실시간 통합 알림 센터(Notification)",
         "택배·방문자·에너지 이상 이벤트를 배지(N)와 알림 드로어로 누락 없이 즉각 피드백", "teal")
    ]
    for idx, (bg_t, title, desc, th) in enumerate(diffs):
        sx = 100 + idx * (sw + 24)
        draw.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=sx + 26, cy=sy + 34, text=bg_t, font=get_font(10, 'bold'), theme=th, pad_x=10, height=22)
        draw.text((sx + 26, sy + 68), title, font=get_font(16, 'bold'), fill=TEXT_MAIN)
        draw.line([(sx + 26, sy + 102), (sx + sw - 26, sy + 102)], fill=BORDER_LIGHT, width=1)
        lines = wrap_text(desc, get_font(12, 'regular'), sw - 52, draw)
        dy = sy + 122
        for l in lines:
            draw.text((sx + 26, dy), l, font=get_font(12, 'regular'), fill=TEXT_SUB)
            dy += 22

    draw_footer(draw, 2)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")

# -------------------------------------------------------------
# SLIDE 03: USER RESEARCH (3-GEN PERSONAS + 5-STEP JOURNEY MAP)
# -------------------------------------------------------------
def make_slide_03_research():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 3, "USER RESEARCH · PERSONAS & JOURNEY",
        "User Research | ", "주요 페르소나 & 방문자 응대 5단계 여정 분석",
        "건설사 담당자·아파트 거주 직장인·내부 이해관계자 의견을 종합해 핵심 페르소나와 5단계 여정 병목을 정리했습니다.",
        right_badge=("PERSONAS + JOURNEY", "red")
    )

    # TOP SECTION (y=212..390, h=178): 3 Clean, Simple Persona Cards
    personas = [
        ("건설사 직원", "박준호 · 41세 · 건설사 담당자", '"단지별 커스텀과 CS 최소화가 핵심"', "persona_b2b_01.png", "blue",
         "기존 리눅스 월패드의 커스텀 한계 · 입주 후 메뉴/알림 CS 빈발",
         "Android 커스텀 OS 전환 · 3대 앱 서랍 & 실시간 통합 알림"),
        ("회사원", "이서연 · 38세 · 아파트 거주", '"퇴근 후 빠르게 제어하고 싶어요"', "persona_b2b_02.png", "red",
         "복잡한 메뉴 뎁스 · 택배/방문자 알림 및 외부 원격 제어 불편",
         "홈 위젯 대시보드 · 공통 시스템바 · imazu 2.0 앱 연동"),
        ("경영진", "최성훈 · 54세 · 사내 임원", '"누구나 한눈에 쓰는 플래그십 UI"', "persona_b2b_03.png", "teal",
         "구형 UI와 낮은 시인성으로 신축 프리미엄 단지 경쟁력 저하",
         "비비드·다크 2종 시그니처 런처 · 고대비 직관 UI · 48px 디자인 시스템")
    ]
    cw, ch_p = 556, 178
    py_top = 212
    for idx, (badge, name_job, quote, av_fn, th, pain, sol) in enumerate(personas):
        cx = 100 + idx * (cw + 26)
        draw.rounded_rectangle([cx, py_top, cx + cw, py_top + ch_p], radius=14, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)

        # Clean circular portrait avatar (62x62)
        av_p = os.path.join(ASSETS_DIR, av_fn)
        if os.path.exists(av_p):
            av = Image.open(av_p).convert('RGBA').resize((62, 62), Image.Resampling.LANCZOS)
            mask = Image.new('L', (62, 62), 0)
            ImageDraw.Draw(mask).ellipse([0, 0, 62, 62], fill=255)
            img.paste(av, (cx + 20, py_top + 18), mask)
            draw.ellipse([cx + 20, py_top + 18, cx + 82, py_top + 80], outline=BORDER_LIGHT, width=2)

        bw_p = draw_pill(draw, left_x=cx + 98, cy=py_top + 32, text=badge, font=get_font(9.5, 'bold'), theme=th, pad_x=9, height=22)
        accent_c = HT_RED if th == 'red' else (HT_BLUE if th == 'blue' else HT_TEAL)
        draw.text((cx + 98 + bw_p + 10, py_top + 32), quote, font=get_font(11, 'bold'), fill=accent_c, anchor='lm')
        draw.text((cx + 98, py_top + 54), name_job, font=get_font(13, 'bold'), fill=TEXT_MAIN)

        draw.line([(cx + 20, py_top + 92), (cx + cw - 20, py_top + 92)], fill=BORDER_LIGHT, width=1)

        # Pain & Solution compact 2-row summary
        draw.rounded_rectangle([cx + 20, py_top + 102, cx + 82, py_top + 124], radius=6, fill=(255, 241, 244))
        draw.text((cx + 51, py_top + 113), "PAIN", font=get_font(9, 'bold'), fill=HT_RED, anchor='mm')
        draw.text((cx + 92, py_top + 113), pain, font=get_font(10.8, 'medium'), fill=(71, 85, 105), anchor='lm')

        draw.rounded_rectangle([cx + 20, py_top + 134, cx + 82, py_top + 156], radius=6, fill=(240, 253, 244))
        draw.text((cx + 51, py_top + 145), "SOLVE", font=get_font(9, 'bold'), fill=(4, 120, 87), anchor='mm')
        draw.text((cx + 92, py_top + 145), sol, font=get_font(10.8, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # BOTTOM SECTION (y=406..960, h=554): 5-Step Visitor Call-to-Entry Journey Map
    ly, lh = 406, 554
    draw.rounded_rectangle([100, ly, 1820, ly + lh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)

    col_ws = [166, 290, 290, 290, 290, 290]
    gap = 10
    gx = 128
    gy = ly + 22

    steps = ["5-Step Journey", "01. 방문자 호출", "02. 세대주 호출 인지", "03. 세대주 방문자 확인", "04. 세대주 기능 실행", "05. 방문자 세대 방문"]
    cur_x = gx
    for idx, (st, cw_j) in enumerate(zip(steps, col_ws)):
        bg = HT_RED if idx > 0 else (30, 41, 59)
        draw.rounded_rectangle([cur_x, gy, cur_x + cw_j, gy + 42], radius=10, fill=bg)
        draw.text((cur_x + cw_j // 2, gy + 21), st, font=get_font(12.5, 'bold'), fill=(255, 255, 255), anchor='mm')
        cur_x += cw_j + gap

    rows = [
        ("Actions\n(사용자 행동)", (255, 255, 255), TEXT_MAIN, [
            "방문자가 공동현관에 도착하여 세대 동·호를 호출",
            "세대 월패드에서 초인종이 울려 확인을 위해 이동",
            "화면 식별이 어려워 통화 연결 후 우체국 직원임을 인지",
            "월패드에서 문열기 기능을 실행해 공동현관 개방",
            "공동현관 개방 후 방문자가 세대 현관에 도착"
        ]),
        ("Emotion\n(감정 곡선)", (248, 250, 252), TEXT_MAIN, [
            ("보통 · 기대", "teal"),
            ("불편 · 당황", "blue"),
            ("답답 · 혼란", "red"),
            ("불만 · 스트레스", "red"),
            ("안도 · 완료", "teal")
        ]),
        ("Pain Point\n(핵심 병목)", (255, 241, 244), HT_DARK, [
            "동·호 오입력 시 전체 취소 후 다시 입력해야 하는 번거로움",
            "화면이 작아 월패드 가까이 다가가야 방문자 식별 가능",
            "스피커·마이크 볼륨 조절이 어려워 통화 음질 저하",
            "문열기 버튼이 작고 눈에 띄지 않아 터치 실행에 애로",
            "방문자가 세대현관에 오는 과정을 실시간 확인 불가"
        ]),
        ("Opportunity\n(UX 전환 기회)", (240, 253, 244), (4, 120, 87), [
            "백스페이스 개별 수정 키패드 및 오입력 방지 피드백",
            "현관보기 대화면(Full-Screen) 자동 확대 모드 제공",
            "스피커·마이크 분리형 직관 볼륨 슬라이더 컨트롤 제공",
            "대형 터치 영역 확장 및 고대비 문열기 CTA 컬러 적용",
            "세대 현관 실시간 CCTV 모니터링 위젯 및 자동 연동"
        ])
    ]

    row_hs = [104, 58, 134, 134]
    ry = gy + 52
    for r_idx, ((rlbl, rbg, rcol, rvals), rh) in enumerate(zip(rows, row_hs)):
        draw.rounded_rectangle([gx, ry, gx + col_ws[0], ry + rh], radius=10, fill=(241, 245, 249), outline=BORDER_LIGHT, width=1)
        l_parts = rlbl.split('\n')
        draw.text((gx + col_ws[0] // 2, ry + rh // 2 - 10), l_parts[0], font=get_font(12, 'bold'), fill=rcol, anchor='mm')
        draw.text((gx + col_ws[0] // 2, ry + rh // 2 + 12), l_parts[1], font=get_font(10, 'medium'), fill=TEXT_SUB, anchor='mm')

        cur_x = gx + col_ws[0] + gap
        for v_idx, val in enumerate(rvals):
            cw_j = col_ws[v_idx + 1]
            draw.rounded_rectangle([cur_x, ry, cur_x + cw_j, ry + rh], radius=10, fill=rbg, outline=BORDER_LIGHT, width=1)
            if r_idx == 1:
                em_txt, em_th = val
                draw_pill(draw, cx=cur_x + cw_j // 2, cy=ry + rh // 2, text=em_txt, font=get_font(11, 'bold'), theme=em_th, solid=(em_th == 'red'), pad_x=14, height=28)
            else:
                lines = wrap_text(val, get_font(11.5, 'medium' if r_idx == 3 else 'regular'), cw_j - 28, draw)
                vy = ry + (rh - len(lines) * 20) // 2 + 10
                for l in lines:
                    draw.text((cur_x + cw_j // 2, vy), l, font=get_font(11.5, 'medium' if r_idx == 3 else 'regular'), fill=TEXT_MAIN, anchor='mm')
                    vy += 20
            cur_x += cw_j + gap
        ry += rh + 10

    draw_footer(draw, 3)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")

# -------------------------------------------------------------
# SLIDE 06: MULTI-DEVICE USE CASE MATRIX
# -------------------------------------------------------------
def make_slide_06():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 4, "MULTI-DEVICE USE CASE",
        "System Use Case | ", "도어폰 · 로비폰 · 이마주 2.0 앱 · 월패드 4대 기기 연동 시나리오",
        "사용자 행위에 맞춰 스마트홈 생태계 내 4대 디바이스가 실시간으로 상호작용하는 시스템 역할 매트릭스를 정립했습니다.",
        right_badge=("CROSS-DEVICE SYNC", "red")
    )

    my, mh = 215, 745
    draw.rounded_rectangle([100, my, 1820, my + mh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_u = draw_pill(draw, left_x=130, cy=my + 34, text="END-TO-END SYSTEM INTERACTION MATRIX", font=get_font(10, 'bold'), theme='red', pad_x=10, height=24)
    draw.text((130 + bw_u + 14, my + 34), "OS 부팅(Booting)부터 공동현관 호출·방문자 확인·문열기까지 4대 시스템 역할 정의", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    cols = ["No.", "구분 / 항목", "사용자", "핵심 시나리오", "도어폰 · 로비폰", "모바일 앱 (이마주 2.0)", "HT Android 월패드 (Core)"]
    col_ws = [56, 174, 86, 320, 260, 340, 380]
    gap = 8
    gx = 130
    gy = my + 66

    cur_x = gx
    for idx, (cname, cw) in enumerate(zip(cols, col_ws)):
        bg = HT_RED if idx == 6 else (30, 41, 59)
        draw.rounded_rectangle([cur_x, gy, cur_x + cw, gy + 44], radius=8, fill=bg)
        draw.text((cur_x + cw // 2, gy + 22), cname, font=get_font(12, 'bold'), fill=(255, 255, 255), anchor='mm')
        cur_x += cw + gap

    use_cases = [
        ("01", "월패드 시작\nBooting", "입주민",
         "전원 인가 시 HT 브랜드 로고 부팅 애니메이션 출력",
         "대기 (연동 없음)", "대기 (연동 없음)",
         "Android Custom OS 커널 및 시스템 서비스 부팅"),
        ("02", "월패드 시작\nInitialData", "입주민",
         "로딩 인디케이터 출력 및 초기 환경 데이터 수신",
         "대기 (연동 없음)", "대기 (연동 없음)",
         "런처 위젯(날씨·EMS) 및 초기 서버 데이터 동기화"),
        ("03", "월패드 시작\nHome Launcher", "입주민",
         "홈 런처 진입 후 원하는 스마트홈 기능 즉시 실행",
         "네트워크 연동 대기", "세대 기기 상태 동기화",
         "전체 위젯·제어 모듈 로드 완료 및 홈 대시보드 활성"),
        ("04", "세대 방문\n공동현관 호출", "방문자",
         "공동현관 로비폰에서 세대 동·호 입력 후 호출",
         "로비폰: 해당 세대로 실시간 화상 호출 발신",
         "푸시 알림 및 모바일 화상 호출 수신 대기",
         "초인종 사운드 출력 및 공동현관 호출 팝업 자동 전환"),
        ("05", "세대 방문\n방문자 확인", "입주민",
         "월패드 또는 imazu 2.0 앱에서 방문자 확인 및 문열기",
         "로비폰: 통화 수락 시 양방향 음성 및 문열림",
         "로비폰 영상 수신 · 통화 수락 · 원격 문열기 실행",
         "고화질 영상 수신 · 대형 문열기 CTA · 홈 자동 복귀")
    ]

    ry = gy + 54
    rh = 108
    for row in use_cases:
        cur_x = gx
        for idx, (val, cw) in enumerate(zip(row, col_ws)):
            is_wp = (idx == 6)
            bg = (255, 241, 244) if is_wp else ((248, 250, 252) if idx in [0, 1, 2] else (255, 255, 255))
            bd = HT_RED if is_wp else BORDER_LIGHT
            draw.rounded_rectangle([cur_x, ry, cur_x + cw, ry + rh], radius=8, fill=bg, outline=bd, width=2 if is_wp else 1)
            if idx == 0:
                draw.text((cur_x + cw // 2, ry + rh // 2), val, font=get_font(13, 'black'), fill=HT_RED, anchor='mm')
            elif idx == 1:
                pts = val.split('\n')
                draw.text((cur_x + cw // 2, ry + rh // 2 - 11), pts[0], font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='mm')
                draw.text((cur_x + cw // 2, ry + rh // 2 + 11), pts[1], font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='mm')
            elif idx == 2:
                draw_pill(draw, cx=cur_x + cw // 2, cy=ry + rh // 2, text=val, font=get_font(10, 'bold'), theme='blue' if val == '방문자' else 'dark', pad_x=8, height=22)
            else:
                lines = wrap_text(val, get_font(11, 'bold' if is_wp else 'regular'), cw - 24, draw)
                vy = ry + (rh - len(lines) * 18) // 2 + 9
                for l in lines[:4]:
                    draw.text((cur_x + 12, vy), l, font=get_font(11, 'bold' if is_wp else 'regular'), fill=HT_DARK if is_wp else TEXT_MAIN, anchor='lm')
                    vy += 18
            cur_x += cw + gap
        ry += rh + 10

    draw_footer(draw, 4)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")

# -------------------------------------------------------------
# SLIDE 07: INFORMATION ARCHITECTURE & USER FLOW
# -------------------------------------------------------------
def make_slide_07():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 5, "IA & USER FLOW",
        "Information Architecture & User Flow | ", "3대 생활 도메인 15개 모듈 IA 및 방문자 응대 플로우",
        "최소한의 인지 부하로 원하는 기능에 접근하는 '홈(런처)-앱스(서랍)' 계층 구조와 공동현관~세대현관 엔드투엔드 플로우",
        right_badge=("ARCHITECTURE & FLOW", "red")
    )

    cy, ch = 215, 745
    # LEFT: IA TREE (x=100, w=880) — Generous symmetric margins & domain lane cards
    lx, lw = 100, 880
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_ia = draw_pill(draw, left_x=lx + 28, cy=cy + 36, text="INFORMATION ARCHITECTURE", font=get_font(10, 'bold'), theme='red', pad_x=10, height=24)
    draw.text((lx + 28 + bw_ia + 12, cy + 36), "홈(런처) ↔ 앱스(서랍) 기반 3대 도메인 15개 핵심 기능", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Subtle inner workspace canvas for balanced breathing room
    draw.rounded_rectangle([lx + 28, cy + 68, lx + lw - 28, cy + ch - 88], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)

    dom_ys = [cy + 168, cy + 356, cy + 544]  # Even 188px vertical rhythm

    # Root Nodes on left (aligned cleanly with top & middle domain lanes)
    rx0 = lx + 48
    root_w = 114
    # Apps Drawer (aligned with Row 1 center)
    draw.rounded_rectangle([rx0, dom_ys[0] - 26, rx0 + root_w, dom_ys[0] + 26], radius=10, fill=(255, 255, 255), outline=TEXT_MAIN, width=2)
    draw.text((rx0 + root_w // 2, dom_ys[0]), "앱스 (서랍)", font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='mm')

    # Home Launcher (aligned dead-center with Row 2 center)
    draw.rounded_rectangle([rx0, dom_ys[1] - 28, rx0 + root_w, dom_ys[1] + 28], radius=28, fill=TEXT_MAIN)
    draw.text((rx0 + root_w // 2, dom_ys[1]), "홈 (런처)", font=get_font(13, 'bold'), fill=(255, 255, 255), anchor='mm')

    # Clean orthogonal connectors to vertical spine
    draw.line([(rx0 + root_w // 2, dom_ys[0] + 26), (rx0 + root_w // 2, dom_ys[1] - 28)], fill=(148, 163, 184), width=2)
    spine_x = rx0 + root_w + 30  # 292
    draw.line([(rx0 + root_w, dom_ys[0]), (spine_x, dom_ys[0])], fill=(148, 163, 184), width=2)
    draw.line([(rx0 + root_w, dom_ys[1]), (spine_x, dom_ys[1])], fill=(148, 163, 184), width=2)
    draw.line([(spine_x, dom_ys[0]), (spine_x, dom_ys[2])], fill=(148, 163, 184), width=2)

    domains = [
        ("소통", (238, 242, 255), (105, 119, 250), ["현관보기", "세대통화", "일반전화", "경비실", "메모"]),
        ("제어", (255, 247, 237), (242, 97, 32), ["가스", "조명", "난방", "방범", "엘리베이터"]),
        ("정보", (240, 253, 250), (35, 166, 150), ["택배", "방문", "차량", "에너지", "CCTV"])
    ]
    lane_x1 = spine_x + 24      # 316
    lane_x2 = lx + lw - 48      # 932 (exact 48px right margin from outer card!)
    for (d_name, d_bg, d_col, items), dy in zip(domains, dom_ys):
        draw.line([(spine_x, dy), (lane_x1, dy)], fill=(148, 163, 184), width=2)
        # Domain Lane Container
        draw.rounded_rectangle([lane_x1, dy - 48, lane_x2, dy + 48], radius=14, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
        # Domain Pill inside lane
        bx = lane_x1 + 16
        bw_dom = 84
        draw.rounded_rectangle([bx, dy - 22, bx + bw_dom, dy + 22], radius=22, fill=d_bg, outline=d_col, width=2)
        draw.text((bx + bw_dom // 2, dy), d_name, font=get_font(13, 'bold'), fill=d_col, anchor='mm')

        # 5 sub-item chips evenly spaced with clean right padding
        sub_x0 = bx + bw_dom + 22  # 438
        draw.line([(bx + bw_dom, dy), (sub_x0, dy)], fill=(203, 213, 225), width=2)
        iw = 88
        igap = 9
        for s_idx, it in enumerate(items):
            ix = sub_x0 + s_idx * (iw + igap)
            draw.rounded_rectangle([ix, dy - 26, ix + iw, dy + 26], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
            draw.text((ix + iw // 2, dy), it, font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='mm')

    # Bottom IA Summary (aligned symmetrically with top header margins)
    draw.rounded_rectangle([lx + 28, cy + ch - 72, lx + lw - 28, cy + ch - 22], radius=10, fill=(255, 241, 244), outline=(254, 205, 211), width=1)
    draw.text((lx + lw // 2, cy + ch - 47), "홈 런처(위젯+자주 쓰는 기능)와 3대 카테고리 앱 서랍을 분리해 메뉴 탐색 깊이(Depth)를 2단계 이내로 단축", font=get_font(11.5, 'bold'), fill=HT_DARK, anchor='mm')

    # RIGHT: USER FLOW DIAGRAM (x=1000, w=820) — Exact grid alignment & 4-way arrows
    rx, rw = 1000, 820
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_uf = draw_pill(draw, left_x=rx + 28, cy=cy + 36, text="USER FLOW · VISITOR ACCESS", font=get_font(10, 'bold'), theme='blue', pad_x=10, height=24)
    draw.text((rx + 28 + bw_uf + 12, cy + 36), "공동현관 호출 → 세대현관 개방 의사결정 플로우", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Matching inner workspace canvas on right card
    draw.rounded_rectangle([rx + 28, cy + 68, rx + rw - 28, cy + ch - 88], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)

    def draw_node(x, y, w, h, txt, fill=(255, 255, 255), bd=TEXT_MAIN, tc=TEXT_MAIN, rad=10):
        draw.rounded_rectangle([x, y, x + w, y + h], radius=rad, fill=fill, outline=bd, width=2)
        lines = txt.split('\n')
        ny = y + (h - len(lines) * 18) // 2 + 9
        for l in lines:
            draw.text((x + w // 2, ny), l, font=get_font(11, 'bold'), fill=tc, anchor='mm')
            ny += 18

    def draw_diamond(cx_d, cy_d, hw, hh, txt):
        pts = [(cx_d, cy_d - hh), (cx_d + hw, cy_d), (cx_d, cy_d + hh), (cx_d - hw, cy_d)]
        draw.polygon(pts, fill=(255, 241, 244), outline=HT_RED, width=2)
        lines = txt.split('\n')
        ny = cy_d - (len(lines) - 1) * 9
        for l in lines:
            draw.text((cx_d, ny), l, font=get_font(10.5, 'bold'), fill=HT_DARK, anchor='mm')
            ny += 18

    def draw_arr(p1, p2, col=(100, 116, 139)):
        draw.line([p1, p2], fill=col, width=2)
        x1, y1 = p1
        x2, y2 = p2
        if x1 == x2:
            if y2 > y1:
                draw.polygon([(x2 - 5, y2 - 8), (x2 + 5, y2 - 8), (x2, y2)], fill=col)
            else:
                draw.polygon([(x2 - 5, y2 + 8), (x2 + 5, y2 + 8), (x2, y2)], fill=col)
        else:
            if x2 > x1:
                draw.polygon([(x2 - 8, y2 - 5), (x2 - 8, y2 + 5), (x2, y2)], fill=col)
            else:
                draw.polygon([(x2 + 8, y2 - 5), (x2 + 8, y2 + 5), (x2, y2)], fill=col)

    # Exact column centerlines inside right card (x=1028..1792)
    c_start = rx + 112    # Col 1 center
    c_call  = rx + 276    # Col 2 center
    c_chk   = rx + 468    # Col 3 center
    c_main  = rx + 684    # Col 4 center (ALL right-side nodes share this exact axis!)

    # Row 1: Start -> Lobby Call -> Screen Check -> Lobby Open
    fy1 = cy + 128
    draw_node(c_start - 62, fy1 - 26, 124, 52, "세대방문 시작", fill=TEXT_MAIN, bd=TEXT_MAIN, tc=(255, 255, 255), rad=26)
    draw_arr((c_start + 62, fy1), (c_call - 72, fy1))
    draw_node(c_call - 72, fy1 - 26, 144, 52, "방문자 공동현관\n세대 호 호출")
    draw_arr((c_call + 72, fy1), (c_chk - 68, fy1))
    draw_diamond(c_chk, fy1, 68, 40, "월패드\n화면 확인?")
    draw_arr((c_chk + 68, fy1), (c_main - 84, fy1), col=HT_RED)
    draw.text(((c_chk + 68 + c_main - 84) // 2, fy1 - 14), "YES", font=get_font(9.5, 'bold'), fill=HT_RED, anchor='mm')
    draw_node(c_main - 84, fy1 - 26, 168, 52, "세대주 월패드\n공동현관 열림", fill=(239, 246, 255), bd=HT_BLUE, tc=HT_BLUE)

    # Row 2: NO -> Voice Check -> YES (routed cleanly to bottom-left of Lobby Open, zero line collision)
    fy2 = cy + 252
    draw_arr((c_chk, fy1 + 40), (c_chk, fy2 - 40))
    draw.text((c_chk + 18, (fy1 + 40 + fy2 - 40) // 2), "NO", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')
    draw_diamond(c_chk, fy2, 68, 40, "월패드\n통화 확인?")
    route_x = c_main - 42
    draw.line([(c_chk + 68, fy2), (route_x, fy2)], fill=HT_BLUE, width=2)
    draw_arr((route_x, fy2), (route_x, fy1 + 26), col=HT_BLUE)
    draw.text(((c_chk + 68 + route_x) // 2, fy2 - 14), "YES (통화 승인)", font=get_font(9, 'bold'), fill=HT_BLUE, anchor='mm')

    # Row 3: Door Call (aligned dead-center on c_main)
    fy3 = cy + 362
    draw_arr((c_main, fy1 + 26), (c_main, fy3 - 26))
    draw_node(c_main - 84, fy3 - 26, 168, 52, "방문자 세대현관\n초인종 호출", fill=(255, 255, 255), bd=TEXT_MAIN)

    # Row 4: Door Screen/Voice Check -> YES (left arrow fixed!) -> Safe Entry
    fy4 = cy + 474
    draw_arr((c_main, fy3 + 26), (c_main, fy4 - 40))
    draw_diamond(c_main, fy4, 70, 40, "세대현관\n화면/통화?")

    draw_arr((c_main - 70, fy4), (c_chk + 88, fy4), col=HT_TEAL)
    draw.text(((c_main - 70 + c_chk + 88) // 2, fy4 - 14), "YES", font=get_font(9.5, 'bold'), fill=HT_TEAL, anchor='mm')
    draw_node(c_chk - 88, fy4 - 26, 176, 52, "세대현관 열림 및\n방문자 안전 대면", fill=(240, 253, 250), bd=HT_TEAL, tc=HT_TEAL)

    # Row 5: Reject Branch (aligned on c_call) & End Node (aligned dead-center on c_main)
    fy5 = cy + 590
    rej_x = rx + 210
    draw.line([(c_chk - 68, fy2), (rej_x, fy2)], fill=(148, 163, 184), width=2)
    draw.text(((c_chk - 68 + rej_x) // 2, fy2 - 14), "NO (미응답)", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='mm')
    draw_arr((rej_x, fy2), (rej_x, fy5 - 26), col=(148, 163, 184))
    draw_node(rej_x - 84, fy5 - 26, 168, 52, "호출 거절 / 미응답", fill=(241, 245, 249), bd=(148, 163, 184), tc=TEXT_SUB)

    draw.line([(c_chk, fy4 + 26), (c_chk, fy5)], fill=HT_TEAL, width=2)
    draw_arr((c_chk, fy5), (c_main - 84, fy5), col=HT_TEAL)
    draw_node(c_main - 84, fy5 - 26, 168, 52, "세대방문 종료", fill=TEXT_MAIN, bd=TEXT_MAIN, tc=(255, 255, 255), rad=26)
    draw_arr((c_main, fy4 + 40), (c_main, fy5 - 26), col=(148, 163, 184))
    draw.text((c_main + 16, (fy4 + 40 + fy5 - 26) // 2), "NO", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')

    # Matching Bottom User Flow Summary Bar (symmetric with Left Card!)
    draw.rounded_rectangle([rx + 28, cy + ch - 72, rx + rw - 28, cy + ch - 22], radius=10, fill=(239, 246, 255), outline=(191, 219, 254), width=1)
    draw.text((rx + rw // 2, cy + ch - 47), "공동현관·세대현관 이중 확인(영상/통화)과 원터치 문열기로 보안성과 응대 속도를 동시 확보", font=get_font(11.5, 'bold'), fill=HT_BLUE, anchor='mm')

    draw_footer(draw, 5)
    img.save(os.path.join(OUT_DIR, "slide_05.png"), quality=95)
    print("Generated slide_05.png")

# -------------------------------------------------------------
# SLIDE 08: WIREFRAMES & MULTI-SCREEN ARCHITECTURE
# -------------------------------------------------------------
def make_slide_08():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 6, "WIREFRAMES & MULTI-SCREEN",
        "Wireframe Architecture | ", "홈 런처 · 앱 서랍 · 통화 · 메모 · 제어 멀티스크린 와이어프레임",
        "사업담당자·PM·개발자·디자이너 간 원활한 소통과 개발 완성도를 높이기 위해 6대 핵심 화면의 상세 와이어프레임을 구축했습니다.",
        right_badge=("6-SCREEN WIREFRAMES", "red")
    )

    cy, ch = 215, 745
    # Left Main Showcase: Authentic Uploaded 6-Screen Wireframe Board (x=100, w=1160)
    lx, lw = 100, 1160
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_w = draw_pill(draw, left_x=lx + 26, cy=cy + 34, text="AUTHENTIC MULTI-SCREEN WIREFRAMES", font=get_font(10, 'bold'), theme='dark', pad_x=10, height=24)
    draw.text((lx + 26 + bw_w + 14, cy + 34), "홈 대시보드 · 오류 예외처리 · 3대 카테고리 앱 서랍 · 통화 · 메모 · 기기 제어 실물", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    wf_path = os.path.join(ASSETS_DIR, "07_wireframes.png")
    if os.path.exists(wf_path):
        wf = Image.open(wf_path).convert('RGBA')
        # Crop out the top "Wireframes" title area from 07_wireframes.png (y=170..576) to show the 6 wireframe screens crisp & large!
        wf_crop = wf.crop((0, 165, wf.width, wf.height))
        inner_w, inner_h = lw - 48, ch - 104
        scale = min(inner_w / wf_crop.width, inner_h / wf_crop.height)
        tw, th = int(wf_crop.width * scale), int(wf_crop.height * scale)
        wf_res = wf_crop.resize((tw, th), Image.Resampling.LANCZOS)
        px = lx + (lw - tw) // 2
        py = cy + 72 + (inner_h - th) // 2
        img.paste(wf_res, (px, py), wf_res)
        draw.rounded_rectangle([px - 4, py - 4, px + tw + 4, py + th + 4], radius=10, outline=BORDER_LIGHT, width=1)

    # Right Column: 3 Core Wireframe Architecture Specs (x=1285, w=535)
    rx, rw = 1285, 535
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 26, cy=cy + 34, text="KEY UX ARCHITECTURE", font=get_font(10, 'bold'), theme='red', pad_x=10, height=24)
    draw.text((rx + 26, cy + 66), "멀티스크린 와이어프레임 설계 핵심", font=get_font(18, 'bold'), fill=TEXT_MAIN)

    wf_specs = [
        ("01. 위젯 기반 홈 런처 & 예외처리", "red",
         "좌측 날씨·EMS(전기·수도·가스) 실시간 게이지와 우측 6대 퀵 아이콘(N 배지 알림)을 한 화면에 배치하고, 서버 통신 오류 시 대체 안내 UI까지 완벽 설계했습니다."),
        ("02. 3대 카테고리 앱 서랍(App Drawer)", "blue",
         "소통(현관·통화·경비실·메모), 제어(조명·가스·난방·방범·엘리베이터), 정보(택배·방문·차량·에너지)를 3행 그리드로 정렬해 탐색 시간을 최소화했습니다."),
        ("03. 고시인성 통화·메모·제어 서브 뷰", "teal",
         "세대현관·공동현관·경비실 탭 전환 통화 UI, 우측 볼륨 컨트롤바, 직관적인 메모 목록 및 기기별 대형 온/오프 버튼을 일관된 하단 시스템바로 통합했습니다.")
    ]
    sy = cy + 114
    for title, th, desc in wf_specs:
        draw.rounded_rectangle([rx + 24, sy, rx + rw - 24, sy + 188], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=rx + 40, cy=sy + 28, text=title, font=get_font(11, 'bold'), theme=th, pad_x=10, height=24)
        lines = wrap_text(desc, get_font(12, 'regular'), rw - 80, draw)
        dy = sy + 60
        for l in lines[:5]:
            draw.text((rx + 40, dy), l, font=get_font(12, 'regular'), fill=(51, 65, 85))
            dy += 22
        sy += 204

    draw_footer(draw, 6)
    img.save(os.path.join(OUT_DIR, "slide_06.png"), quality=95)
    print("Generated slide_06.png")

# -------------------------------------------------------------
# SLIDE 09: LAUNCHER BOOT-TO-APP FLOW (7 Authentic Wallpad Screens)
# -------------------------------------------------------------
def make_slide_09_launcher_flow():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 8, "LAUNCHER EXECUTION FLOW",
        "Initial Launcher Flow | ", "OS 부팅부터 런처 · 앱 서랍 · 화상 통화까지 7단계 실물 실행 플로우",
        "전원 인가 후 HT 부팅 로고 → 초기 데이터 로딩 → 홈 런처 → 카테고리/전체 앱 서랍 → 앱 실행 스플래시 → 실시간 통화 UI",
        right_badge=("7-SCREEN LIVE FLOW", "red")
    )

    def paste_screen(fn, x, y, w):
        p = os.path.join(ASSETS_DIR, fn)
        im = Image.open(p).convert('RGBA')
        h = int(round(w * (im.height / im.width)))
        res = im.resize((w, h), Image.Resampling.LANCZOS)
        img.paste(res, (x, y), res)
        return h

    def draw_flow_arrow(x1, y, x2):
        draw.line([(x1, y), (x2, y)], fill=HT_RED, width=3)
        draw.polygon([(x2 - 8, y - 6), (x2 - 8, y + 6), (x2, y)], fill=HT_RED)

    # TOP ROW: 4 Screens (01 Booting -> 02 Loading -> 03 Home Launcher -> 04 Category Drawer)
    sw = 392
    gap = 50
    top_y = 228
    top_items = [
        ("01. OS 부팅 (Booting)", "HT 브랜드 로고 스플래시", "ui_01_booting.png", "red"),
        ("02. 초기 데이터 로딩", "날씨·EMS 서버 동기화 스피너", "ui_02_loading.png", "dark"),
        ("03. 홈 런처 (Home)", "위젯 대시보드 & 실시간 알림(1)", "ui_03_home_launcher.png", "red"),
        ("04. 카테고리 앱 뷰", "소통·제어·정보 3행 분류", "ui_04_category_drawer.png", "blue")
    ]
    sh_top = 0
    for idx, (pill_t, cap_t, fn, th) in enumerate(top_items):
        sx = 100 + idx * (sw + gap)
        sh_top = paste_screen(fn, sx, top_y, sw)
        draw_pill(draw, cx=sx + sw // 2, cy=top_y + sh_top + 24, text=pill_t, font=get_font(10.5, 'bold'), theme=th, solid=(idx in [0, 2]), pad_x=12, height=24)
        draw.text((sx + sw // 2, top_y + sh_top + 48), cap_t, font=get_font(11, 'medium'), fill=TEXT_SUB, anchor='mm')
        if idx < 3:
            draw_flow_arrow(sx + sw + 10, top_y + sh_top // 2, sx + sw + gap - 10)

    # Subtle divider between Row 1 and Row 2
    mid_y = top_y + sh_top + 74
    draw.line([(100, mid_y), (1820, mid_y)], fill=BORDER_LIGHT, width=1)

    # BOTTOM ROW: 3 Screens (05 Full App Drawer -> 06 App Splash -> 07 Live Call UI) + Right Summary Card
    bot_y = mid_y + 24
    bot_items = [
        ("05. 전체 앱 서랍 (24종)", "컬러 코딩 전체 IoT 앱 그리드", "ui_05_app_drawer_all.png", "teal"),
        ("06. 앱 실행 스플래시", "도메인 컬러 기반 즉각 전환 피드백", "ui_06_app_splash.png", "blue"),
        ("07. 실시간 통화 · 문열기", "고화질 영상 · 대형 CTA · 볼륨 슬라이더", "ui_prod_call.png", "red")
    ]
    sh_bot = 0
    for idx, (pill_t, cap_t, fn, th) in enumerate(bot_items):
        sx = 100 + idx * (sw + gap)
        if fn == "ui_prod_call.png":
            # Match hardware bezel of steps 01-06
            bw_b, bh_b = sw, sh_bot
            draw.rounded_rectangle([sx, bot_y, sx + bw_b, bot_y + bh_b], radius=14, fill=(24, 29, 38), outline=(71, 85, 105), width=2)
            im_c = Image.open(os.path.join(ASSETS_DIR, fn)).convert('RGB').resize((bw_b - 22, bh_b - 22), Image.Resampling.LANCZOS)
            m_c = Image.new('L', im_c.size, 0)
            ImageDraw.Draw(m_c).rounded_rectangle([0, 0, im_c.width - 1, im_c.height - 1], radius=6, fill=255)
            img.paste(im_c, (sx + 11, bot_y + 11), m_c)
        else:
            sh_bot = paste_screen(fn, sx, bot_y, sw)
        draw_pill(draw, cx=sx + sw // 2, cy=bot_y + sh_bot + 24, text=pill_t, font=get_font(10.5, 'bold'), theme=th, solid=(idx == 2), pad_x=12, height=24)
        draw.text((sx + sw // 2, bot_y + sh_bot + 48), cap_t, font=get_font(11, 'medium'), fill=TEXT_SUB, anchor='mm')
        if idx < 2:
            draw_flow_arrow(sx + sw + 10, bot_y + sh_bot // 2, sx + sw + gap - 10)

    # Bottom-Right Architecture Summary Card (aligned with 4th column of Top Row, generous inner & bottom margins)
    cx4 = 100 + 3 * (sw + gap)
    card_h4 = sh_bot + 78
    draw.rounded_rectangle([cx4, bot_y, cx4 + sw, bot_y + card_h4], radius=16, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=cx4 + 22, cy=bot_y + 26, text="UX CONTINUITY", font=get_font(9.5, 'bold'), theme='red', pad_x=10, height=22)
    draw.text((cx4 + 22, bot_y + 50), "끊김 없는 OS 부팅~실행 경험", font=get_font(15, 'bold'), fill=TEXT_MAIN)
    pts = [
        ("로딩 피드백", "초기 동기화 중 퀵 아이콘 선노출로 대기 체감 시간 최소화"),
        ("색상 코드 일관성", "소통(블루)·제어(오렌지)·정보(틸) 3색 체계를 전 화면 유지"),
        ("직관적 통화 UI", "대형 문열기·통화종료 CTA와 우측 볼륨바로 안전한 방문자 응대")
    ]
    py = bot_y + 84
    sub_h = 68
    for pt, pd in pts:
        draw.rounded_rectangle([cx4 + 20, py, cx4 + sw - 20, py + sub_h], radius=10, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
        draw.text((cx4 + 34, py + 12), pt, font=get_font(11.5, 'bold'), fill=HT_RED)
        lines = wrap_text(pd, get_font(10.2, 'regular'), sw - 68, draw)
        dy = py + 32
        for l in lines[:2]:
            draw.text((cx4 + 34, dy), l, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
            dy += 16
        py += sub_h + 10

    draw_footer(draw, 8)
    img.save(os.path.join(OUT_DIR, "slide_08.png"), quality=95)
    print("Generated slide_08.png")

# -------------------------------------------------------------
# SLIDE 10: SYSTEM COMMON BAR & BACKGROUND CHANGE
# -------------------------------------------------------------
def make_slide_10_systembar_bg():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 9, "SYSTEM BAR & PERSONALIZATION",
        "System Common Bar & Background | ", "전 화면 공통 시스템바 · 실시간 알림 및 배경화면 커스텀",
        "어느 화면에서나 즉시 제어 가능한 공통 네비게이션·알림·디바이스 상태바와 사용자 취향에 맞춘 배경화면 전환 기능",
        right_badge=("OS SYSTEM UX", "red")
    )

    cy, ch = 215, 745
    # LEFT ZONE: SYSTEM COMMON BAR (x=100, w=880)
    lx, lw = 100, 880
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 26, cy=cy + 34, text="SYSTEM COMMON BAR", font=get_font(10, 'bold'), theme='red', pad_x=10, height=24)
    draw.text((lx + 26 + bw_l + 12, cy + 34), "네비게이션 · 통합 알림 히스토리 · 누수 경고 팝업 · 디바이스 상태", font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    sb_src = Image.open(os.path.join(ASSETS_DIR, "ui_08_system_common_bar.png")).convert('RGBA')
    sw0, sh0 = sb_src.size  # 586 x 1024

    # 1) Top Bar 4-State Diagram crop (exclude blurry bitmap right labels; render crisp vector labels instead)
    bar_crop = sb_src.crop((120, 108, 456, 212))
    bh1 = 195
    bw1 = int(round(bh1 * (bar_crop.width / bar_crop.height)))  # ~630px
    bar_res = bar_crop.resize((bw1, bh1), Image.Resampling.LANCZOS)
    bx1, by1 = lx + 34, cy + 62
    img.paste(bar_res, (bx1, by1), bar_res)

    # Crisp vector labels aligned with each of the 4 system bars
    bar_labels = [
        ("비상 상태", "red", True),
        ("디바이스 상태", "dark", False),
        ("통합 알림", "blue", False),
        ("네비게이션", "gray", False)
    ]
    lbl_x = bx1 + bw1 + 18
    for bi, (blbl, bth, bsol) in enumerate(bar_labels):
        row_cy = by1 + 31 + bi * 44
        draw_pill(draw, left_x=lbl_x, cy=row_cy, text=blbl, font=get_font(11, 'bold'), theme=bth, solid=bsol, pad_x=14, height=26)

    # 2) Two real Notification screens side-by-side (Notification History & Leak Popup)
    # History tablet: y=355..575, Popup tablet: y=602..825
    hist_crop = sb_src.crop((115, 355, 470, 575))
    pop_crop = sb_src.crop((115, 602, 470, 825))
    tw_s = 398
    th_s = int(round(tw_s * (hist_crop.height / hist_crop.width)))
    sy2 = cy + 278
    img.paste(hist_crop.resize((tw_s, th_s), Image.Resampling.LANCZOS), (lx + 28, sy2))
    img.paste(pop_crop.resize((tw_s, th_s), Image.Resampling.LANCZOS), (lx + 28 + tw_s + 28, sy2))

    draw_pill(draw, cx=lx + 28 + tw_s // 2, cy=sy2 + th_s + 22, text="알림 히스토리 드로어 (전기차·우편·수도)", font=get_font(10, 'bold'), theme='blue', pad_x=10, height=22)
    draw_pill(draw, cx=lx + 28 + tw_s + 28 + tw_s // 2, cy=sy2 + th_s + 22, text="긴급 안전 알림 팝업 (누수 감지 경고)", font=get_font(10, 'bold'), theme='red', pad_x=10, height=22)

    # 3) Bottom Device State Strip (crop icon bar cleanly + render razor-sharp labels)
    dev_crop = sb_src.crop((128, 922, 458, 944))
    dw3 = lw - 64
    dh3 = 46
    dy3 = cy + ch - 84
    draw.text((lx + 28, dy3 - 26), "DEVICE STATE · 카메라 & 네트워크 실시간 6종 상태 표시", font=get_font(10.5, 'bold'), fill=TEXT_SUB)
    img.paste(dev_crop.resize((dw3, dh3), Image.Resampling.LANCZOS), (lx + 32, dy3))
    dev_labels = ["카메라 에러", "카메라 켜짐", "카메라 꺼짐", "네트워크 에러", "네트워크 켜짐", "네트워크 꺼짐"]
    dl_w = dw3 // 6
    for di, dl in enumerate(dev_labels):
        draw.text((lx + 32 + di * dl_w + dl_w // 2, dy3 + dh3 + 16), dl, font=get_font(10, 'bold'), fill=TEXT_MAIN, anchor='mm')

    # RIGHT ZONE: BACKGROUND CHANGE (x=1000, w=820)
    rx, rw = 1000, 820
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_r = draw_pill(draw, left_x=rx + 26, cy=cy + 34, text="BACKGROUND CHANGE", font=get_font(10, 'bold'), theme='blue', pad_x=10, height=24)
    draw.text((rx + 26 + bw_r + 12, cy + 34), "사용자 취향에 맞춘 3종 커스텀 테마 배경화면 전환", font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    bg_src = Image.open(os.path.join(ASSETS_DIR, "ui_09_background_change.jpg")).convert('RGBA')
    # Crop the 3 background change screens area (y=195..985)
    bg_crop = bg_src.crop((0, 195, bg_src.width, 985))
    inner_w, inner_h = rw - 52, 540
    scale = min(inner_w / bg_crop.width, inner_h / bg_crop.height)
    bw_bg, bh_bg = int(bg_crop.width * scale), int(bg_crop.height * scale)
    img.paste(bg_crop.resize((bw_bg, bh_bg), Image.Resampling.LANCZOS), (rx + (rw - bw_bg) // 2, cy + 72))

    # Bottom explanation bar inside Right Zone
    draw.rounded_rectangle([rx + 26, cy + ch - 112, rx + rw - 26, cy + ch - 24], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 42, cy=cy + ch - 84, text="PERSONALIZATION UX", font=get_font(9.5, 'bold'), theme='dark', pad_x=10, height=22)
    bg_desc = "동일한 위젯·아이콘 레이아웃을 유지하며 다크·파스텔·비비드 등 인테리어 분위기에 맞춰 배경화면을 자유롭게 전환합니다."
    lines = wrap_text(bg_desc, get_font(11.5, 'regular'), rw - 84, draw)
    dy = cy + ch - 62
    for l in lines[:2]:
        draw.text((rx + 42, dy), l, font=get_font(11.5, 'regular'), fill=(51, 65, 85))
        dy += 20

    draw_footer(draw, 9)
    img.save(os.path.join(OUT_DIR, "slide_09.png"), quality=95)
    print("Generated slide_09.png")

# -------------------------------------------------------------
# SLIDE 11: CORE FUNCTIONS PRODUCTION UI SHOWCASE (5 AUTHENTIC SCREENS)
# -------------------------------------------------------------
def make_slide_11_app_functions():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 10, "CORE FUNCTIONS · PRODUCTION UI",
        "Core Functions UI | ", "소통(Blue) · 제어(Orange) 5대 핵심 상용 UI 고도화",
        "실제 양산 적용된 화상통화·메모·조명·환기·엘리베이터 5대 핵심 화면을 도메인 컬러 코딩과 공통 하단 시스템바로 표준화했습니다.",
        right_badge=("PRODUCTION UI 5종", "red")
    )

    def paste_wallpad_frame(fname, x, y, w, h, bezel=6, radius=14):
        # Outer dark titanium wallpad frame + soft drop shadow
        sh = Image.new('RGBA', (w + 32, h + 32), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([14, 14, w + 18, h + 18], radius=radius + 2, fill=(15, 23, 42, 75))
        sh = sh.filter(ImageFilter.GaussianBlur(8))
        img.paste(sh, (x - 16, y - 10), sh)

        draw.rounded_rectangle([x, y, x + w, y + h], radius=radius, fill=(20, 25, 36), outline=(71, 85, 105), width=1)
        im = Image.open(os.path.join(ASSETS_DIR, fname)).convert('RGB')
        iw, ih = w - bezel * 2, h - bezel * 2
        res = im.resize((iw, ih), Image.Resampling.LANCZOS)
        mask = Image.new('L', (iw, ih), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=max(4, radius - 5), fill=255)
        img.paste(res, (x + bezel, y + bezel), mask)

    # TOP ROW (y=214, h=350): 2 Large Communication Cards (Indigo Blue #6378FF)
    top_y, top_h = 214, 350
    top_w = 848
    comm_cards = [
        (
            100, "COMMUNICATION 01", "세대현관 화상통화 & 원격 문열기", "ui_prod_call.png",
            [
                ("5대 통화 채널", "세대현관·공동현관·세대통화·경비실·일반전화 상단 탭 통합"),
                ("원터치 핵심 CTA", "방문자 고화질 영상 하단 [통화종료·문열기·화면저장] 대형 배치"),
                ("직관적 볼륨/타이머", "좌측 00:25 통화 타이머 및 우측 세로 볼륨 슬라이더 직관 제어")
            ]
        ),
        (
            972, "COMMUNICATION 02", "가족 음성 · 영상 메모 녹화", "ui_prod_memo.png",
            [
                ("대형 상태 피드백", "원거리에서도 한눈에 인지되는 대형 그라데이션 마이크 & 저장 완료 토스트"),
                ("1-Tap 모드 전환", "하단 [영상 / 음성] 토글과 오렌지 원형 녹음 버튼으로 오조작 방지"),
                ("공통 시스템바 고정", "모든 서브 앱 하단에 뒤로·홈·멀티태스킹·상태 아이콘 일관 고정")
            ]
        )
    ]

    for cx0, badge_t, title_t, fn, specs in comm_cards:
        draw.rounded_rectangle([cx0, top_y, cx0 + top_w, top_y + top_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        bw = draw_pill(draw, left_x=cx0 + 22, cy=top_y + 28, text=badge_t, font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
        draw.text((cx0 + 22 + bw + 12, top_y + 28), title_t, font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

        # Left crisp framed wallpad screen (w=448, h=276)
        paste_wallpad_frame(fn, cx0 + 22, top_y + 54, 448, 276, bezel=6, radius=14)

        # Right UX spec cards (x=cx0+490, w=336)
        sx0 = cx0 + 488
        sw0 = top_w - 510
        sy = top_y + 56
        for st, sd in specs:
            draw.rounded_rectangle([sx0, sy, sx0 + sw0, sy + 82], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
            draw.text((sx0 + 14, sy + 14), st, font=get_font(11.5, 'bold'), fill=(79, 70, 229))
            lines = wrap_text(sd, get_font(10.5, 'regular'), sw0 - 28, draw)
            ly = sy + 36
            for l in lines[:2]:
                draw.text((sx0 + 14, ly), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
                ly += 18
            sy += 92

    # BOTTOM ROW (y=584, h=376): 3 Crisp Home Control Cards (Warm Orange #F05A1A)
    bot_y, bot_h = 584, 376
    bot_w = 558
    bot_gap = 23
    ctrl_cards = [
        (
            "CONTROL 01 · 조명", "실별 8단 디밍 & 전체 ON/OFF", "ui_prod_lighting.png",
            "거실·큰방·작은방 등 6개 실별 밝기(도트 숫자 3·8단 레벨바)와 로딩·미연결 상태를 직관 시각화"
        ),
        (
            "CONTROL 02 · 환기", "3단 풍량 블레이드 & 트러블 알림", "ui_prod_ventilation.png",
            "거실·화장실 탭 분기, 약·중·강 회전 블레이드 상태 표현 및 트러블 스윙 발생 시 즉시 경고·예약"
        ),
        (
            "CONTROL 03 · 엘리베이터", "LED 도트 매트릭스 원격 콜", "ui_prod_elevator.png",
            "1.5m 원거리에서도 즉각 판독되는 대형 LED 도트 층수(↑ B2) 표시기와 우측 상/하 원터치 호출 버튼"
        )
    ]

    for idx, (btag, btitle, fn, bdesc) in enumerate(ctrl_cards):
        bx = 100 + idx * (bot_w + bot_gap)
        draw.rounded_rectangle([bx, bot_y, bx + bot_w, bot_y + bot_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        # Orange pill badge matching real Home Control domain header (#F05A1A)
        bw_c = int(draw.textlength(btag, font=get_font(9.5, 'bold'))) + 20
        draw.rounded_rectangle([bx + 20, bot_y + 16, bx + 20 + bw_c, bot_y + 38], radius=11, fill=(240, 90, 26))
        draw.text((bx + 20 + bw_c // 2, bot_y + 27), btag, font=get_font(9.5, 'bold'), fill=(255, 255, 255), anchor='mm')
        draw.text((bx + 20 + bw_c + 12, bot_y + 27), btitle, font=get_font(13.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

        # Framed production screen centered (w=396, h=244)
        paste_wallpad_frame(fn, bx + (bot_w - 396) // 2, bot_y + 50, 396, 244, bezel=6, radius=13)

        # Bottom concise description strip
        draw.rounded_rectangle([bx + 20, bot_y + 306, bx + bot_w - 20, bot_y + bot_h - 14], radius=10, fill=(255, 247, 237), outline=(254, 215, 170), width=1)
        lines = wrap_text(bdesc, get_font(10.5, 'medium'), bot_w - 64, draw)
        ly = bot_y + 316
        for l in lines[:2]:
            draw.text((bx + 32, ly), l, font=get_font(10.5, 'medium'), fill=(124, 45, 18))
            ly += 18

    draw_footer(draw, 10)
    img.save(os.path.join(OUT_DIR, "slide_10.png"), quality=95)
    print("Generated slide_10.png")

# -------------------------------------------------------------
# SLIDE 12: HVAC & SMART INFO / HEMS PRODUCTION UI (6 AUTHENTIC SCREENS)
# -------------------------------------------------------------
def make_slide_12_hvac_info():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 11, "CORE FUNCTIONS 02 · HVAC & SMART INFO",
        "HVAC & Smart Info UI | ", "냉난방(Orange) · HEMS·정보(Teal) 6대 상용 UI 고도화",
        "실별 직관적 온도·풍량 공조 제어(Orange)와 실시간 검침·HEMS 에너지미터링·연간 통계·주민투표(Teal) 데이터 시각화 표준화",
        right_badge=("PRODUCTION UI 6종", "red")
    )

    def paste_wallpad_frame(fname, x, y, w, h, bezel=6, radius=13):
        sh = Image.new('RGBA', (w + 28, h + 28), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([12, 12, w + 16, h + 16], radius=radius + 2, fill=(15, 23, 42, 70))
        sh = sh.filter(ImageFilter.GaussianBlur(7))
        img.paste(sh, (x - 14, y - 8), sh)

        draw.rounded_rectangle([x, y, x + w, y + h], radius=radius, fill=(20, 25, 36), outline=(71, 85, 105), width=1)
        im = Image.open(os.path.join(ASSETS_DIR, fname)).convert('RGB')
        iw, ih = w - bezel * 2, h - bezel * 2
        res = im.resize((iw, ih), Image.Resampling.LANCZOS)
        mask = Image.new('L', (iw, ih), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=max(4, radius - 5), fill=255)
        img.paste(res, (x + bezel, y + bezel), mask)

    # TOP ROW (y=214, h=350): 2 Large HVAC Cards (Warm Orange #F05A1A)
    top_y, top_h, top_w = 214, 350, 848
    hvac_cards = [
        (
            100, "CONTROL 04 · 난방", "실별 온도 설정 & 원거리 대형 숫자 대비", "ui_prod_heating.png",
            [
                ("6대 실별 상단 탭", "전체·거실·큰방·작은방·방1·방2 1-Tap 공간 전환"),
                ("현재 vs 설정 대비", "22°C(차콜) vs 38°C(오렌지) 대형 타이포로 원거리 즉시 판독"),
                ("직관적 원터치 조작", "대형 원형 [+/-] 버튼·정상 운행 상태 표시 및 원터치 [끄기]")
            ]
        ),
        (
            972, "CONTROL 05 · 냉방", "온도 · 풍량 게이지 · 5대 공조 모드 통합", "ui_prod_cooling.png",
            [
                ("좌/우 2열 기능 분리", "좌측 온도 제어(30°C→22°C)와 우측 풍량·모드 설정 명확 분리"),
                ("직관적 풍량 게이지", "자동/약/중/강 버튼과 연동되는 상승형 풍량 막대 시각화"),
                ("5대 모드 원터치 칩", "자동·냉방·제습·난방·송풍 아이콘 칩으로 학습 없는 조작 구현")
            ]
        )
    ]

    for cx0, badge_t, title_t, fn, specs in hvac_cards:
        draw.rounded_rectangle([cx0, top_y, cx0 + top_w, top_y + top_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        bw_c = int(draw.textlength(badge_t, font=get_font(9.5, 'bold'))) + 20
        draw.rounded_rectangle([cx0 + 22, top_y + 17, cx0 + 22 + bw_c, top_y + 39], radius=11, fill=(240, 90, 26))
        draw.text((cx0 + 22 + bw_c // 2, top_y + 28), badge_t, font=get_font(9.5, 'bold'), fill=(255, 255, 255), anchor='mm')
        draw.text((cx0 + 22 + bw_c + 12, top_y + 28), title_t, font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

        paste_wallpad_frame(fn, cx0 + 22, top_y + 54, 448, 276, bezel=6, radius=14)

        sx0 = cx0 + 488
        sw0 = top_w - 510
        sy = top_y + 56
        for st, sd in specs:
            draw.rounded_rectangle([sx0, sy, sx0 + sw0, sy + 82], radius=10, fill=(255, 247, 237), outline=(254, 215, 170), width=1)
            draw.text((sx0 + 14, sy + 14), st, font=get_font(11.5, 'bold'), fill=(194, 65, 12))
            lines = wrap_text(sd, get_font(10.5, 'regular'), sw0 - 28, draw)
            ly = sy + 36
            for l in lines[:2]:
                draw.text((sx0 + 14, ly), l, font=get_font(10.5, 'regular'), fill=(124, 45, 18))
                ly += 18
            sy += 92

    # BOTTOM ROW (y=584, h=376): 4 Crisp Smart Info & HEMS Cards (Teal #1AA38B)
    bot_y, bot_h = 584, 376
    bot_w = 415
    bot_gap = 20
    info_cards = [
        ("INFO 01 · HEMS", "에너지미터링 게이지", "ui_prod_hems.png", "도트 숫자(546W)·세그먼트 원형 게이지·누적요금·목표 사용률 바"),
        ("INFO 02 · 실시간 검침", "가스·수도·난방 추이", "ui_prod_metering.png", "최소(101)·현재(134)·최대(168kWh) 핵심 수치 & 20초 영역 차트"),
        ("INFO 03 · 에너지 통계", "연간·월간 막대 그래프", "ui_prod_energy.png", "일/월간/연간 3단 탭 분기 및 1~12월 라임그린 직관 비교 차트"),
        ("INFO 04 · 생활정보", "공지사항 · 주민투표", "ui_prod_living.png", "신규 N 뱃지·진행상태(준비/진행중/종료)별 [투표하기/결과보기]")
    ]

    for idx, (itag, ititle, fn, idesc) in enumerate(info_cards):
        bx = 100 + idx * (bot_w + bot_gap)
        draw.rounded_rectangle([bx, bot_y, bx + bot_w, bot_y + bot_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        bw_t = int(draw.textlength(itag, font=get_font(9.5, 'bold'))) + 18
        draw.rounded_rectangle([bx + 16, bot_y + 16, bx + 16 + bw_t, bot_y + 38], radius=11, fill=(26, 163, 139))
        draw.text((bx + 16 + bw_t // 2, bot_y + 27), itag, font=get_font(9.5, 'bold'), fill=(255, 255, 255), anchor='mm')
        draw.text((bx + 16 + bw_t + 10, bot_y + 27), ititle, font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

        paste_wallpad_frame(fn, bx + (bot_w - 375) // 2, bot_y + 52, 375, 232, bezel=5, radius=12)

        draw.rounded_rectangle([bx + 16, bot_y + 298, bx + bot_w - 16, bot_y + bot_h - 14], radius=10, fill=(240, 253, 250), outline=(153, 246, 228), width=1)
        lines = wrap_text(idesc, get_font(10.5, 'medium'), bot_w - 52, draw)
        ly = bot_y + 310
        for l in lines[:2]:
            draw.text((bx + 26, ly), l, font=get_font(10.5, 'medium'), fill=(17, 94, 89))
            ly += 18

    draw_footer(draw, 11)
    img.save(os.path.join(OUT_DIR, "slide_11.png"), quality=95)
    print("Generated slide_11.png")

# -------------------------------------------------------------
# SLIDE 12: CROSS-DEVICE APP CONNECTION (WALLPAD x MOBILE APP)
# -------------------------------------------------------------
def make_slide_12_app_connection():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 12, "CROSS-DEVICE ECOSYSTEM · APP CONNECTION",
        "App Connection | ", "월패드 · imazu 2.0 · IoT 모바일 앱 기획·설계 및 상용 개발",
        "HT 통합 계정(SSO) 1회 가입만으로 세대 월패드와 직접 설계·개발 완료한 모바일 앱(imazu 2.0 · IoT 앱)을 실시간 양방향 연동합니다.",
        right_badge=("WALLPAD × SHIPPED APPS", "red")
    )

    def paste_device_rgba(fname, x, y, target_w=None, target_h=None, shadow_alpha=68):
        im = Image.open(os.path.join(ASSETS_DIR, fname)).convert('RGBA')
        if target_w is not None:
            tw = target_w
            th = int(round(tw * (im.height / im.width)))
        else:
            th = target_h
            tw = int(round(th * (im.width / im.height)))
        res = im.resize((tw, th), Image.Resampling.LANCZOS)
        sh = Image.new('RGBA', (tw + 48, th + 48), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([22, 26, tw + 26, th + 26], radius=22, fill=(15, 23, 42, shadow_alpha))
        sh = sh.filter(ImageFilter.GaussianBlur(14))
        img.paste(sh, (x - 24, y - 18), sh)
        img.paste(res, (x, y), res)
        return tw, th

    def paste_realistic_phone(fname, x, y, pw, ph):
        """Render a realistic modern smartphone chassis with top status bar (9:41, punch-hole, signal/Wi-Fi/battery) and bottom home indicator."""
        # Drop shadow
        sh = Image.new('RGBA', (pw + 56, ph + 56), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([24, 28, pw + 32, ph + 32], radius=34, fill=(0, 0, 0, 150))
        sh = sh.filter(ImageFilter.GaussianBlur(16))
        img.paste(sh, (x - 28, y - 22), sh)

        # Side hardware buttons (left volume, right power)
        draw.rounded_rectangle([x - 3, y + 92, x + 2, y + 132], radius=2, fill=(100, 116, 139))
        draw.rounded_rectangle([x - 3, y + 144, x + 2, y + 184], radius=2, fill=(100, 116, 139))
        draw.rounded_rectangle([x + pw - 2, y + 116, x + pw + 3, y + 164], radius=2, fill=(100, 116, 139))

        # Outer titanium rim + inner dark bezel
        draw.rounded_rectangle([x, y, x + pw, y + ph], radius=32, fill=(30, 34, 42), outline=(148, 163, 184), width=2)
        draw.rounded_rectangle([x + 3, y + 3, x + pw - 3, y + ph - 3], radius=29, fill=(15, 18, 24))

        # Inner screen area
        bz = 10
        sx, sy = x + bz, y + bz
        sw, sh_s = pw - bz * 2, ph - bz * 2
        scr = Image.new('RGB', (sw, sh_s), (255, 255, 255))
        sdraw = ImageDraw.Draw(scr)

        # 1) Authentic Top Status Bar (26px)
        sb_h = 26
        sdraw.rectangle([0, 0, sw, sb_h], fill=(255, 255, 255))
        sdraw.text((16, 13), "09:41", font=get_font(9.5, 'bold'), fill=(15, 23, 42), anchor='lm')
        # Center punch-hole camera dot
        sdraw.ellipse([sw // 2 - 5, 8, sw // 2 + 5, 18], fill=(15, 18, 24))
        # Right status icons: Cellular signal bars + Wi-Fi arcs + Battery
        rx_s = sw - 16
        # Battery
        sdraw.rounded_rectangle([rx_s - 20, 8, rx_s - 2, 18], radius=2, outline=(15, 23, 42), width=1)
        sdraw.rectangle([rx_s - 2, 11, rx_s, 15], fill=(15, 23, 42))
        sdraw.rectangle([rx_s - 18, 10, rx_s - 5, 16], fill=(15, 23, 42))
        # Signal bars
        for bi, bh in enumerate([4, 6, 8, 10]):
            bx_b = rx_s - 42 + bi * 4
            sdraw.rectangle([bx_b, 18 - bh, bx_b + 2, 18], fill=(15, 23, 42))
        # Wi-Fi indicator dot/arc
        sdraw.arc([rx_s - 57, 8, rx_s - 45, 20], start=210, end=330, fill=(15, 23, 42), width=2)
        sdraw.ellipse([rx_s - 52, 15, rx_s - 50, 17], fill=(15, 23, 42))

        # 2) App Screen Content (crop out original outer bezel + erase ONLY the 4 rounded bezel corner triangles to pure white)
        src_im = Image.open(os.path.join(ASSETS_DIR, fname)).convert('RGB')
        inner_crop = src_im.crop((29, 30, src_im.width - 29, src_im.height - 30)).copy()
        icw, ich = inner_crop.size
        px_data = inner_crop.load()
        cr_r = 44  # radius of baked-in bezel corner arc
        for cy_c in range(ich):
            if cr_r <= cy_c < ich - cr_r:
                continue
            dy_c = (cr_r - cy_c) if cy_c < cr_r else (cy_c - (ich - 1 - cr_r))
            for cx_c in list(range(cr_r)) + list(range(icw - cr_r, icw)):
                dx_c = (cr_r - cx_c) if cx_c < cr_r else (cx_c - (icw - 1 - cr_r))
                if dx_c * dx_c + dy_c * dy_c > (cr_r - 12) * (cr_r - 12):
                    r_p, g_p, b_p = px_data[cx_c, cy_c]
                    if max(r_p, g_p, b_p) < 240 and abs(r_p - g_p) < 18 and abs(g_p - b_p) < 18:
                        px_data[cx_c, cy_c] = (255, 255, 255)
        nav_h = 16
        app_h = sh_s - sb_h - nav_h
        app_res = inner_crop.resize((sw, app_h), Image.Resampling.LANCZOS)
        scr.paste(app_res, (0, sb_h))

        # 3) Bottom Gesture Home Indicator Bar (16px)
        sdraw.rectangle([0, sh_s - nav_h, sw, sh_s], fill=(255, 255, 255))
        sdraw.rounded_rectangle([sw // 2 - 42, sh_s - 8, sw // 2 + 42, sh_s - 4], radius=2, fill=(148, 163, 184))

        # Paste masked rounded screen onto main slide
        smask = Image.new('L', (sw, sh_s), 0)
        ImageDraw.Draw(smask).rounded_rectangle([0, 0, sw - 1, sh_s - 1], radius=22, fill=255)
        img.paste(scr, (sx, sy), smask)

    def draw_conn_arrow(x1, y, x2):
        draw.line([(x1, y), (x2, y)], fill=HT_RED, width=3)
        draw.polygon([(x2 - 9, y - 6), (x2 - 9, y + 6), (x2, y)], fill=HT_RED)

    # TOP-LEFT & TOP-CENTER: STEP 01 (HT 통합 계정) & STEP 02 (월패드 마이홈 연동)
    top_y, top_h = 215, 515

    # STEP 01 CARD (x=100, w=486)
    s1_x, s1_w = 100, 486
    draw.rounded_rectangle([s1_x, top_y, s1_x + s1_w, top_y + top_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=s1_x + 24, cy=top_y + 32, text="STEP 01 · UNIFIED ACCOUNT", font=get_font(9.5, 'bold'), theme='red', solid=True, pad_x=10, height=22)
    draw.text((s1_x + 24, top_y + 60), "HT 통합 회원가입 (SSO)", font=get_font(16, 'bold'), fill=TEXT_MAIN)
    draw.text((s1_x + 24, top_y + 84), "약관동의 → 가입인증 → 계정등록 3단계 통합 ID 발급", font=get_font(11, 'regular'), fill=TEXT_SUB)
    tw1, th1 = paste_device_rgba("app_conn_01_signup.png", s1_x + 24, top_y + 114, target_w=s1_w - 48)
    draw.rounded_rectangle([s1_x + 24, top_y + 114 + th1 + 18, s1_x + s1_w - 24, top_y + top_h - 20], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((s1_x + 38, top_y + 114 + th1 + 36), "• 1회 계정 생성으로 월패드 · 모바일 앱 전체 인증 통합", font=get_font(11, 'medium'), fill=TEXT_MAIN)
    draw.text((s1_x + 38, top_y + 114 + th1 + 62), "• 세대별 독립 권한(Administrator / Family) 안전 관리", font=get_font(11, 'regular'), fill=TEXT_SUB)

    # Arrow 01 -> 02
    draw_conn_arrow(s1_x + s1_w + 8, top_y + 250, s1_x + s1_w + 42)

    # STEP 02 CARD (x=636, w=486)
    s2_x, s2_w = 636, 486
    draw.rounded_rectangle([s2_x, top_y, s2_x + s2_w, top_y + top_h], radius=16, fill=CARD_LIGHT, outline=(242, 97, 32), width=2)
    draw_pill(draw, left_x=s2_x + 24, cy=top_y + 32, text="STEP 02 · WALLPAD MY HOME", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((s2_x + 24, top_y + 60), "월패드 설정 → 마이홈 계정 연동", font=get_font(16, 'bold'), fill=TEXT_MAIN)
    draw.text((s2_x + 24, top_y + 84), "세대 월패드에서 통합 계정 로그인 및 즉시 바인딩 적용", font=get_font(11, 'regular'), fill=TEXT_SUB)
    tw2, th2 = paste_device_rgba("app_conn_02_myhome.png", s2_x + 24, top_y + 114, target_w=s2_w - 48)
    draw.rounded_rectangle([s2_x + 24, top_y + 114 + th2 + 18, s2_x + s2_w - 24, top_y + top_h - 20], radius=10, fill=(255, 247, 237), outline=(253, 186, 116), width=1)
    draw.text((s2_x + 38, top_y + 114 + th2 + 36), "• 다세대(my home 03 등) 멀티 홈 프로필 선택 지원", font=get_font(11, 'bold'), fill=(194, 65, 12))
    draw.text((s2_x + 38, top_y + 114 + th2 + 62), "• '적용이 완료되었습니다' 토스트로 즉시 연동 피드백", font=get_font(11, 'regular'), fill=TEXT_MAIN)

    # Arrow 02 -> 03
    draw_conn_arrow(s2_x + s2_w + 8, top_y + 250, s2_x + s2_w + 42)

    # RIGHT FULL-HEIGHT DARK ECOSYSTEM CARD: STEP 03 (x=1172, w=648, y=215..958)
    s3_x, s3_w, s3_h = 1172, 648, 743
    draw.rounded_rectangle([s3_x, top_y, s3_x + s3_w, top_y + s3_h], radius=18, fill=(17, 24, 39))
    bw_s3 = draw_pill(draw, left_x=s3_x + 28, cy=top_y + 34, text="STEP 03 · MOBILE APPS SHIPPED", font=get_font(9.5, 'bold'), theme='red', solid=True, pad_x=12, height=24)
    draw_pill(draw, left_x=s3_x + 28 + bw_s3 + 10, cy=top_y + 34, text="iOS · Android 상용 앱 개발 완료", font=get_font(9.5, 'bold'), theme='teal', solid=True, pad_x=10, height=24)
    draw.text((s3_x + 28, top_y + 64), "imazu 2.0 · IoT 모바일 앱 전담 설계 & 상용 출시", font=get_font(17.5, 'bold'), fill=(255, 255, 255))
    draw.text((s3_x + 28, top_y + 92), "월패드와 연동되는 2종 모바일 앱 UI/UX 전담 설계 및 실제 상용 개발 완료", font=get_font(11.5, 'regular'), fill=(148, 163, 184))

    # Two realistic smartphones with top status bar & bottom gesture indicator
    ph_w, ph_h = 272, 474
    gap_ph = 36
    start_ph_x = s3_x + (s3_w - (ph_w * 2 + gap_ph)) // 2
    ph_y = top_y + 124

    paste_realistic_phone("app_conn_03_imazu.png", start_ph_x, ph_y, ph_w, ph_h)
    paste_realistic_phone("app_conn_04_iot_app.png", start_ph_x + ph_w + gap_ph, ph_y, ph_w, ph_h)

    # Bottom captions under each phone
    cap_y = ph_y + ph_h + 18
    phone_caps = [
        (start_ph_x, "imazu 2.0 홈넷 앱 (상용 출시)", "날씨·미세먼지 · 공지/택배/방문자 · 전기/수도/가스 동기화", (35, 166, 150)),
        (start_ph_x + ph_w + gap_ph, "HT 스마트홈 IoT 앱 (상용 출시)", "Armed(Home/Away) 방범 · 실별 IoT 기기 · 시나리오/이력", (105, 119, 250))
    ]
    for pcx, pt, pd, pcol in phone_caps:
        draw.rounded_rectangle([pcx, cap_y, pcx + ph_w, top_y + s3_h - 22], radius=12, fill=(30, 41, 59), outline=(51, 65, 85), width=1)
        draw.text((pcx + 16, cap_y + 20), pt, font=get_font(12, 'bold'), fill=pcol)
        lines = wrap_text(pd, get_font(10.5, 'regular'), ph_w - 32, draw)
        ly_p = cap_y + 46
        for l in lines[:2]:
            draw.text((pcx + 16, ly_p), l, font=get_font(10.5, 'regular'), fill=(203, 213, 225))
            ly_p += 18

    # BOTTOM-LEFT SUMMARY STRIP (x=100..1122, y=750..958, h=208): 3 Cross-Device UX Highlights
    bot_y, bot_h = 750, 208
    draw.rounded_rectangle([100, bot_y, 1122, bot_y + bot_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_b = draw_pill(draw, left_x=126, cy=bot_y + 30, text="CROSS-DEVICE UX VALUE", font=get_font(9.5, 'bold'), theme='dark', pad_x=10, height=22)
    draw.text((126 + bw_b + 12, bot_y + 30), "월패드부터 모바일 상용 앱 2종까지 엔드투엔드 통합 설계·개발", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    vals = [
        ("01 · 단일 계정 SSO 연동", "복잡한 페어링 없이 HT 통합 계정 1회 로그인으로 월패드·모바일 앱 일괄 연동", HT_RED),
        ("02 · 외출·귀가 원격 방범/제어", "외출 시 Armed(Away) 보안·가전 OFF, 귀가 전 스마트폰 냉난방 원격 예열", HT_BLUE),
        ("03 · 생활 알림·에너지 동기화", "택배(6)·방문자(2)·동평형 대비 에너지 사용량을 imazu 2.0 대시보드에 실시간 반영", HT_TEAL)
    ]
    vc_w = (1022 - 52 - 32) // 3
    for vi, (vt, vd, vcol) in enumerate(vals):
        vx = 126 + vi * (vc_w + 16)
        draw.rounded_rectangle([vx, bot_y + 56, vx + vc_w, bot_y + bot_h - 20], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw.text((vx + 16, bot_y + 74), vt, font=get_font(12, 'bold'), fill=vcol)
        lines = wrap_text(vd, get_font(10.5, 'regular'), vc_w - 32, draw)
        ly_v = bot_y + 100
        for l in lines[:3]:
            draw.text((vx + 16, ly_v), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ly_v += 18

    draw_footer(draw, 12)
    img.save(os.path.join(OUT_DIR, "slide_12.png"), quality=95)
    print("Generated slide_12.png")

# -------------------------------------------------------------
# SLIDE 12: TEAM PROJECT · UPGRADE LAUNCHER (6 CUSTOM THEMES)
# -------------------------------------------------------------
def make_slide_12_upgrade_launcher():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 13, "TEAM PROJECT · UPGRADE LAUNCHER",
        "Upgrade Launcher | ", "위젯부터 테마까지 사용자 커스텀 가능한 차세대 런처 고도화",
        "다양한 입주민 니즈를 반영하기 위해 사용자·관리자 설정 IA, 커스터마이징 와이어프레임 및 6종 맞춤형 런처 테마를 제안했습니다.",
        right_badge=("6-THEME CUSTOMIZER", "red")
    )

    cy, ch = 215, 745
    up_src = Image.open(os.path.join(ASSETS_DIR, "ui_12_upgrade_launcher.jpg")).convert('RGB')
    uw0, uh0 = up_src.size  # 568 x 1024

    # LEFT ZONE: IA & SETTINGS WIREFRAME + STRATEGY (x=100, w=720)
    lx, lw = 100, 720
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 26, cy=cy + 34, text="CUSTOMIZATION ARCHITECTURE", font=get_font(10, 'bold'), theme='dark', pad_x=10, height=24)
    draw.text((lx + 26 + bw_l + 12, cy + 34), "사용자·관리자 설정 IA 및 테마·위젯 커스텀 와이어프레임", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Crop IA + Wireframe (y=130..505)
    ia_wf = up_src.crop((18, 130, uw0 - 18, 505))
    tw_i = lw - 52
    th_i = int(round(tw_i * (ia_wf.height / ia_wf.width)))
    if th_i > 440:
        th_i = 440
        tw_i = int(round(th_i * (ia_wf.width / ia_wf.height)))
    img.paste(ia_wf.resize((tw_i, th_i), Image.Resampling.LANCZOS), (lx + (lw - tw_i) // 2, cy + 68))

    # Bottom 2-Col Upgrade Strategy Specs
    sp_y = cy + 68 + th_i + 24
    sp_h = cy + ch - sp_y - 24
    scw = (lw - 52 - 16) // 2
    up_specs = [
        ("사용자 설정 (User)", "배경화면·앱모드·위젯(날씨/EMS)·테마·애니메이션까지 입주민이 직접 조합하는 모듈형 커스텀 런처"),
        ("관리자 설정 (Admin)", "건설사·단지별 브랜드 아이덴티티에 맞춰 기본 배치 및 프리셋 테마를 원격 일괄 배포하는 관리자 모드")
    ]
    for idx, (ut, ud) in enumerate(up_specs):
        ux = lx + 26 + idx * (scw + 16)
        draw.rounded_rectangle([ux, sp_y, ux + scw, sp_y + sp_h], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw.text((ux + 18, sp_y + 20), ut, font=get_font(13, 'bold'), fill=HT_RED if idx == 0 else HT_BLUE)
        lines = wrap_text(ud, get_font(11, 'regular'), scw - 36, draw)
        dy = sp_y + 48
        for l in lines[:4]:
            draw.text((ux + 18, dy), l, font=get_font(11, 'regular'), fill=TEXT_SUB)
            dy += 19

    # RIGHT ZONE: 6-THEME CUSTOM LAUNCHER SHOWCASE (x=845, w=975)
    rx, rw = 845, 975
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    bw_r = draw_pill(draw, left_x=rx + 26, cy=cy + 34, text="6-THEME LAUNCHER GALLERY", font=get_font(10, 'bold'), theme='red', solid=True, pad_x=10, height=24)
    draw.text((rx + 26 + bw_r + 12, cy + 34), "다크 미니멀 · 비비드 · 네이비 대시보드 · 라이트 일러스트 등 6종 테마 제안", font=get_font(12.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Crop the 6 launcher mockups grid (y=515..985)
    themes_crop = up_src.crop((24, 515, uw0 - 24, 985))
    inner_w, inner_h = rw - 52, ch - 110
    sc2 = min(inner_w / themes_crop.width, inner_h / themes_crop.height)
    tw_t, th_t = int(themes_crop.width * sc2), int(themes_crop.height * sc2)
    px_t = rx + (rw - tw_t) // 2
    py_t = cy + 72 + (inner_h - th_t) // 2
    img.paste(themes_crop.resize((tw_t, th_t), Image.Resampling.LANCZOS), (px_t, py_t))

    draw_footer(draw, 13)
    img.save(os.path.join(OUT_DIR, "slide_13.png"), quality=95)
    print("Generated slide_13.png")

# -------------------------------------------------------------
# SLIDE 13: DESIGN SYSTEM & UNIVERSAL UX TOKENS
# -------------------------------------------------------------
def _draw_smarthome_icon(draw, cx, cy, kind, col):
    if kind == 'door':
        draw.rounded_rectangle([cx - 8, cy - 11, cx + 8, cy + 11], radius=2, outline=col, width=2)
        draw.ellipse([cx + 2, cy - 1, cx + 5, cy + 2], fill=col)
    elif kind == 'guard':
        draw.ellipse([cx - 6, cy - 10, cx + 6, cy + 2], outline=col, width=2)
        draw.arc([cx - 10, cy + 2, cx + 10, cy + 16], start=180, end=360, fill=col, width=2)
    elif kind == 'lock':
        draw.rounded_rectangle([cx - 9, cy - 2, cx + 9, cy + 10], radius=3, outline=col, width=2)
        draw.arc([cx - 6, cy - 10, cx + 6, cy + 2], start=180, end=360, fill=col, width=2)
    elif kind == 'elev':
        draw.rounded_rectangle([cx - 9, cy - 10, cx + 9, cy + 10], radius=2, outline=col, width=2)
        draw.polygon([(cx - 4, cy - 2), (cx, cy - 6), (cx + 4, cy - 2)], fill=col)
        draw.polygon([(cx - 4, cy + 2), (cx, cy + 6), (cx + 4, cy + 2)], fill=col)
    elif kind == 'bulb':
        draw.ellipse([cx - 7, cy - 10, cx + 7, cy + 4], outline=col, width=2)
        draw.line([(cx - 4, cy + 7), (cx + 4, cy + 7)], fill=col, width=2)
        draw.line([(cx - 3, cy + 10), (cx + 3, cy + 10)], fill=col, width=2)
    elif kind == 'energy':
        draw.polygon([(cx + 1, cy - 11), (cx - 7, cy + 1), (cx, cy + 1), (cx - 1, cy + 11), (cx + 7, cy - 1), (cx, cy - 1)], outline=col, width=2)
    elif kind == 'box':
        draw.rounded_rectangle([cx - 9, cy - 8, cx + 9, cy + 9], radius=2, outline=col, width=2)
        draw.line([(cx - 9, cy - 2), (cx + 9, cy - 2)], fill=col, width=2)
        draw.line([(cx, cy - 8), (cx, cy - 2)], fill=col, width=2)
    elif kind == 'cctv':
        draw.rounded_rectangle([cx - 10, cy - 6, cx + 6, cy + 5], radius=2, outline=col, width=2)
        draw.polygon([(cx + 6, cy - 3), (cx + 11, cy - 6), (cx + 11, cy + 4), (cx + 6, cy + 1)], outline=col, width=2)

def make_slide_13():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 7, "DESIGN SYSTEM · SEMANTIC TOKENS & COMPONENT LIBRARY",
        "Design System | ", "시맨틱 토큰 체계 & 월패드 전용 UI 컴포넌트 라이브러리",
        "W3C·Figma Variables 표준({category}/{scale}) 기반 파운데이션과 양산 월패드 전 화면에 일관 적용된 4대 핵심 컴포넌트",
        right_badge=("TOKENS + COMPONENT KIT", "red")
    )

    # =========================================================
    # ROW 1 (y=212..540, h=328): 3 CLEAN FOUNDATION CARDS
    # Col A: x=100..650 (w=550) | Col B: x=670..1240 (w=570) | Col C: x=1260..1820 (w=560)
    # =========================================================
    r1_y, r1_h = 212, 328

    # --- CARD A: TYPOGRAPHY (x=100, w=550) — Clean Monochrome Hierarchy ---
    ax, aw = 100, 550
    draw.rounded_rectangle([ax, r1_y, ax + aw, r1_y + r1_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_a = draw_pill(draw, left_x=ax + 26, cy=r1_y + 30, text="01 · TYPOGRAPHY", font=get_font(9.5, 'bold'), theme='dark', pad_x=10, height=22)
    draw.text((ax + 26 + bw_a + 12, r1_y + 30), "Noto Sans CJK KR · LH 130%", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    th_y = r1_y + 56
    draw.line([(ax + 26, th_y + 22), (ax + aw - 26, th_y + 22)], fill=BORDER_LIGHT, width=1)
    draw.text((ax + 30, th_y + 10), "Token", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')
    draw.text((ax + 190, th_y + 10), "Size", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='mm')
    draw.text((ax + 272, th_y + 10), "Weight", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='mm')
    draw.text((ax + 340, th_y + 10), "Usage", font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')

    # Consistent monochrome charcoal tokens differentiated cleanly by proportional size & weight
    typos = [
        ("display/lg", "36px", "Medium", "온도 · HEMS 계측 수치", 14.5, 'medium'),
        ("heading/lg", "26px", "Bold",   "상단 GNB · 도메인 헤더", 13.5, 'bold'),
        ("heading/md", "26px", "Medium", "주요 본문 · 서브 수치", 13.0, 'medium'),
        ("title/lg",   "22px", "Medium", "서브 탭 · 설정 메뉴", 12.2, 'medium'),
        ("title/md",   "20px", "Bold",   "카드 타이틀 · 섹션 헤더", 12.0, 'bold'),
        ("body/lg",    "22px", "Medium", "상태 안내 · 기본 본문", 11.5, 'regular'),
        ("label/md",   "18px", "Medium", "런처 아이콘 · 보조 라벨", 11.0, 'regular'),
    ]
    ty = th_y + 24
    row_h_t = 33
    for i, (tn, sz, wt, usg, disp_sz, fw) in enumerate(typos):
        cy_r = ty + row_h_t // 2
        draw.text((ax + 30, cy_r), tn, font=get_font(disp_sz, fw), fill=TEXT_MAIN, anchor='lm')
        draw.text((ax + 190, cy_r), sz, font=get_font(11, 'semibold'), fill=TEXT_MAIN, anchor='mm')
        draw.text((ax + 272, cy_r), wt, font=get_font(10.5, 'bold' if wt == 'Bold' else 'regular'), fill=TEXT_MAIN if wt == 'Bold' else TEXT_SUB, anchor='mm')
        draw.text((ax + 340, cy_r), usg, font=get_font(10.5, 'regular'), fill=TEXT_SUB, anchor='lm')
        if i < len(typos) - 1:
            draw.line([(ax + 26, ty + row_h_t), (ax + aw - 26, ty + row_h_t)], fill=(241, 245, 249), width=1)
        ty += row_h_t

    # --- CARD B: UNIFIED COLOR SWATCHES & TRUE 1:1 ICON KEYLINE (x=670, w=570) ---
    bx, bw = 670, 570
    draw.rounded_rectangle([bx, r1_y, bx + bw, r1_y + r1_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_b = draw_pill(draw, left_x=bx + 26, cy=r1_y + 30, text="02 · COLOR & ICON GRID", font=get_font(9.5, 'bold'), theme='dark', pad_x=10, height=22)
    draw.text((bx + 26 + bw_b + 12, r1_y + 30), "시맨틱 컬러 10종 · 48×48px 키라인", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    # Uniform 2x5 horizontal rectangular swatches (100% consistent shape across all 10 tokens)
    colors = [
        ("comm/primary", "#6977FA", (105, 119, 250)),
        ("control/primary", "#F26120", (242, 97, 32)),
        ("info/primary", "#23A696", (35, 166, 150)),
        ("status/danger", "#FF3645", (255, 54, 69)),
        ("status/warning", "#FCC74B", (252, 199, 75)),
        ("surface/system", "#232222", (35, 34, 34)),
        ("status/info", "#36C3FF", (54, 195, 255)),
        ("status/success", "#ACD933", (172, 217, 51)),
        ("neutral/700", "#474747", (71, 71, 71)),
        ("neutral/300", "#C5C5C5", (197, 197, 197)),
    ]
    sw_w, sw_h = 94, 58
    for idx, (cn, chx, rgb) in enumerate(colors):
        r, c = idx // 5, idx % 5
        sx = bx + 26 + c * (sw_w + 12)
        sy = r1_y + 56 + r * (sw_h + 8)
        draw.rounded_rectangle([sx, sy, sx + sw_w, sy + 24], radius=6, fill=rgb, outline=(226, 232, 240), width=1)
        draw.text((sx + 1, sy + 30), cn, font=get_font(8.2, 'bold'), fill=TEXT_MAIN)
        draw.text((sx + 1, sy + 43), chx, font=get_font(8, 'medium'), fill=TEXT_SUB)

    # True 1:1 Aspect-Ratio Preserved 48x48 Icon Keyline Grid (ZERO distortion!)
    ic_y = r1_y + 190
    draw.line([(bx + 26, ic_y), (bx + bw - 26, ic_y)], fill=BORDER_LIGHT, width=1)
    grid_p = os.path.join(ASSETS_DIR, "ds_icon_grid.png")
    if os.path.exists(grid_p):
        gim = Image.open(grid_p).convert('RGB')
        g_crop = gim.crop((0, 96, gim.width, gim.height - 6))
        max_gw, max_gh = 330, 108
        sc_g = min(max_gw / g_crop.width, max_gh / g_crop.height)
        gw_t = int(round(g_crop.width * sc_g))
        gh_t = int(round(g_crop.height * sc_g))
        g_res = g_crop.resize((gw_t, gh_t), Image.Resampling.LANCZOS)
        g_mask = Image.new('L', (gw_t, gh_t), 0)
        ImageDraw.Draw(g_mask).rounded_rectangle([0, 0, gw_t - 1, gh_t - 1], radius=10, fill=255)
        gy_ic = ic_y + 14 + (max_gh - gh_t) // 2
        img.paste(g_res, (bx + 26, gy_ic), g_mask)
        draw.rounded_rectangle([bx + 26, gy_ic, bx + 26 + gw_t, gy_ic + gh_t], radius=10, outline=BORDER_LIGHT, width=1)

        rx_ic = bx + 26 + gw_t + 20
        draw.text((rx_ic, ic_y + 20), "48×48px ICON GRID", font=get_font(10, 'bold'), fill=TEXT_MAIN)
        for ii, pt in enumerate(["40×40px 라이브 영역", "상하좌우 4px 안전 여백", "24·44·64px 비율 스케일", "런처 스퀘어클 표준화"]):
            draw.text((rx_ic, ic_y + 44 + ii * 20), f"· {pt}", font=get_font(10, 'regular'), fill=TEXT_SUB)

    # --- CARD C: MINIMALIST LAYOUT TOKENS (x=1260, w=560) — Airy & Simple ---
    cx, cw = 1260, 560
    draw.rounded_rectangle([cx, r1_y, cx + cw, r1_y + r1_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_c = draw_pill(draw, left_x=cx + 26, cy=r1_y + 30, text="03 · LAYOUT TOKENS", font=get_font(9.5, 'bold'), theme='dark', pad_x=10, height=22)
    draw.text((cx + 26 + bw_c + 12, r1_y + 30), "4px 그리드 · 래디어스 · 보더 · 섀도우", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    # Row 1: Simple Borderless 6-Stop Spacing Scale (airy, zero box clutter)
    sp_y = r1_y + 60
    draw.text((cx + 26, sp_y), "SPACING · 4px Base Grid", font=get_font(9.5, 'bold'), fill=TEXT_SUB)
    sp_stops = [("4px", 8), ("8px", 14), ("16px", 24), ("24px", 36), ("32px", 48), ("48px", 64)]
    sx_p = cx + 26
    for slbl, bar_w in sp_stops:
        col_w_sp = 82
        draw.rounded_rectangle([sx_p, sp_y + 24, sx_p + bar_w, sp_y + 34], radius=3, fill=(100, 116, 139))
        draw.text((sx_p, sp_y + 44), slbl, font=get_font(9.5, 'semibold'), fill=TEXT_MAIN)
        sx_p += col_w_sp + 4

    # Row 2: Simple 4-Step Border Radius (generous spacing)
    cr_y = sp_y + 74
    draw.line([(cx + 26, cr_y - 8), (cx + cw - 26, cr_y - 8)], fill=(241, 245, 249), width=1)
    draw.text((cx + 26, cr_y + 4), "BORDER RADIUS", font=get_font(9.5, 'bold'), fill=TEXT_SUB)
    radii = [("xs · 2px", 2), ("sm · 4px", 4), ("md · 8px", 8), ("xl · 22px", 14), ("full · 999", 21)]
    rx_p = cx + 26
    for rlbl, rpx in radii:
        rw_r = 92
        draw.rounded_rectangle([rx_p, cr_y + 26, rx_p + rw_r, cr_y + 68], radius=rpx, fill=(248, 250, 252), outline=(203, 213, 225), width=1)
        draw.text((rx_p + rw_r // 2, cr_y + 47), rlbl, font=get_font(9.5, 'semibold'), fill=TEXT_MAIN, anchor='mm')
        rx_p += rw_r + 12

    # Row 3: Clean Border Width & Elevation Shadow (minimalist hairline list)
    bs_y = cr_y + 88
    draw.line([(cx + 26, bs_y - 8), (cx + cw - 26, bs_y - 8)], fill=(241, 245, 249), width=1)
    draw.text((cx + 26, bs_y + 4), "BORDER WIDTH", font=get_font(9.5, 'bold'), fill=TEXT_SUB)
    for si, (sl, sw_px) in enumerate([("thin · 1px", 1), ("base · 2px", 2), ("thick · 3px", 3)]):
        ly_s = bs_y + 30 + si * 21
        draw.line([(cx + 26, ly_s), (cx + 116, ly_s)], fill=(51, 65, 85), width=sw_px)
        draw.text((cx + 128, ly_s), sl, font=get_font(10, 'medium'), fill=TEXT_MAIN, anchor='lm')

    draw.line([(cx + 264, bs_y + 4), (cx + 264, r1_y + r1_h - 20)], fill=(241, 245, 249), width=1)
    draw.text((cx + 286, bs_y + 4), "ELEVATION SHADOW", font=get_font(9.5, 'bold'), fill=TEXT_SUB)
    for ei, (el, ev) in enumerate([("shadow/sm", "Y1 Blur2 · 10%"), ("shadow/md", "Y1 Blur2 · 16%"), ("shadow/lg", "Y1 Blur4 · 30%")]):
        ly_e = bs_y + 30 + ei * 21
        draw.text((cx + 286, ly_e), el, font=get_font(10, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((cx + 382, ly_e), ev, font=get_font(9.5, 'regular'), fill=TEXT_SUB, anchor='lm')

    # =========================================================
    # ROW 2 (y=560..960, h=400): FULL-WIDTH 4-COLUMN COMPONENT LIBRARY
    # Equal visual density across all 4 columns (no awkward bottom gaps!)
    # =========================================================
    r2_y, r2_h = 560, 400
    draw.rounded_rectangle([100, r2_y, 1820, r2_y + r2_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_k = draw_pill(draw, left_x=124, cy=r2_y + 30, text="04 · WALLPAD UI COMPONENT LIBRARY", font=get_font(9.5, 'bold'), theme='red', solid=True, pad_x=12, height=22)
    draw.text((124 + bw_k + 14, r2_y + 30), "양산 월패드 전 화면에 표준 적용된 4대 핵심 컴포넌트 (버튼·스위치·디밍·GNB·슬라이더·공통 시스템바)", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')

    col_w, col_gap = 404, 18
    c_top, c_bot = r2_y + 56, r2_y + r2_h - 22  # h = 322

    # --- COMP COL 1: BUTTONS, STEPPERS & MEDIA CONTROLS ---
    k1 = 124
    draw.rounded_rectangle([k1, c_top, k1 + col_w, c_bot], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((k1 + 18, c_top + 16), "A. Action CTAs · Steppers · Media", font=get_font(11, 'bold'), fill=TEXT_MAIN)

    draw.rounded_rectangle([k1 + 18, c_top + 46, k1 + 134, c_top + 86], radius=20, fill=(242, 97, 32))
    draw.text((k1 + 76, c_top + 66), "통화종료", font=get_font(12, 'bold'), fill=(255, 255, 255), anchor='mm')
    draw.rounded_rectangle([k1 + 146, c_top + 46, k1 + 262, c_top + 86], radius=20, fill=(255, 255, 255), outline=(71, 71, 71), width=1)
    draw.text((k1 + 204, c_top + 66), "문열기", font=get_font(12, 'medium'), fill=TEXT_MAIN, anchor='mm')
    draw.rounded_rectangle([k1 + 274, c_top + 46, k1 + 386, c_top + 86], radius=20, fill=(255, 255, 255), outline=(203, 213, 225), width=1)
    draw.text((k1 + 330, c_top + 66), "화면저장", font=get_font(12, 'medium'), fill=(148, 163, 184), anchor='mm')

    draw.text((k1 + 18, c_top + 108), "Circular Steppers & Paging", font=get_font(9.5, 'medium'), fill=TEXT_SUB)
    st_y2 = c_top + 132
    for si, (sym, col_b) in enumerate([("+", TEXT_MAIN), ("-", TEXT_MAIN), ("<", TEXT_MAIN), (">", (180, 180, 180))]):
        scx = k1 + 42 + si * 58
        draw.ellipse([scx - 20, st_y2, scx + 20, st_y2 + 40], fill=(255, 255, 255), outline=col_b, width=1)
        draw.text((scx, st_y2 + 20), sym, font=get_font(16, 'bold'), fill=col_b, anchor='mm')
    draw.text((k1 + 292, st_y2 + 20), "22°C", font=get_font(20, 'bold'), fill=(242, 97, 32), anchor='lm')

    draw.text((k1 + 18, c_top + 194), "Video / Voice Memo Controls", font=get_font(9.5, 'medium'), fill=TEXT_SUB)
    draw.rounded_rectangle([k1 + 18, c_top + 218, k1 + col_w - 18, c_bot - 18], radius=12, fill=(30, 35, 48))
    mc_y = c_top + 260
    mx1 = k1 + 66
    draw.ellipse([mx1 - 21, mc_y - 21, mx1 + 21, mc_y + 21], outline=(255, 255, 255), width=2)
    draw.polygon([(mx1 - 6, mc_y - 8), (mx1 - 6, mc_y + 8), (mx1 + 9, mc_y)], fill=(255, 255, 255))
    mx2 = k1 + 154
    draw.ellipse([mx2 - 21, mc_y - 21, mx2 + 21, mc_y + 21], outline=(255, 255, 255), width=2)
    draw.rounded_rectangle([mx2 - 7, mc_y - 7, mx2 + 7, mc_y + 7], radius=2, fill=(255, 255, 255))
    mx3 = k1 + 242
    draw.ellipse([mx3 - 21, mc_y - 21, mx3 + 21, mc_y + 21], outline=(242, 97, 32), width=2)
    draw.ellipse([mx3 - 8, mc_y - 8, mx3 + 8, mc_y + 8], fill=(242, 97, 32))
    mx4 = k1 + 330
    draw.ellipse([mx4 - 21, mc_y - 21, mx4 + 21, mc_y + 21], outline=(255, 255, 255), width=2)
    draw.rounded_rectangle([mx4 - 7, mc_y - 8, mx4 - 2, mc_y + 8], radius=1, fill=(255, 255, 255))
    draw.rounded_rectangle([mx4 + 2, mc_y - 8, mx4 + 7, mc_y + 8], radius=1, fill=(255, 255, 255))

    # --- COMP COL 2: DOMAIN TOGGLES, DIMMING & MODE PILLS ---
    k2 = k1 + col_w + col_gap
    draw.rounded_rectangle([k2, c_top, k2 + col_w, c_bot], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((k2 + 18, c_top + 16), "B. Domain Toggles · Dimming · Modes", font=get_font(11, 'bold'), fill=TEXT_MAIN)

    toggles = [("OFF", (197, 197, 197), False), ("소통", (105, 119, 250), True), ("제어", (242, 97, 32), True), ("정보", (35, 166, 150), True)]
    for ti, (tl, tc, is_on) in enumerate(toggles):
        tx = k2 + 24 + ti * 94
        draw.rounded_rectangle([tx, c_top + 46, tx + 56, c_top + 72], radius=13, fill=tc)
        kx = tx + 43 if is_on else tx + 13
        draw.ellipse([kx - 14, c_top + 45, kx + 14, c_top + 73], fill=(255, 255, 255), outline=(197, 197, 197), width=1)
        draw.text((tx + 28, c_top + 86), tl, font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='mm')

    draw.text((k2 + 18, c_top + 108), "Lighting Dimming Tile (OFF / ON 8-Step)", font=get_font(9.5, 'medium'), fill=TEXT_SUB)
    draw.rounded_rectangle([k2 + 18, c_top + 130, k2 + 154, c_top + 186], radius=14, fill=(255, 255, 255), outline=(242, 97, 32), width=2)
    draw.text((k2 + 86, c_top + 158), "거실 OFF", font=get_font(11.5, 'bold'), fill=(242, 97, 32), anchor='mm')
    draw.rounded_rectangle([k2 + 168, c_top + 130, k2 + 322, c_top + 186], radius=14, fill=(242, 97, 32))
    draw.text((k2 + 245, c_top + 158), "큰방 ON · 3", font=get_font(11.5, 'bold'), fill=(255, 255, 255), anchor='mm')
    for bi in range(8):
        by_d = c_top + 180 - bi * 7
        b_col = (242, 97, 32) if bi < 3 else (216, 222, 232)
        draw.rounded_rectangle([k2 + 334, by_d, k2 + 382, by_d + 4], radius=2, fill=b_col)

    draw.text((k2 + 18, c_top + 206), "HVAC · Ventilation Mode & Batch Control", font=get_font(9.5, 'medium'), fill=TEXT_SUB)
    modes = [("자동", True), ("냉방", False), ("제습", False), ("송풍", False), ("취침", False)]
    for mi, (ml, act) in enumerate(modes):
        mx = k2 + 18 + mi * 75
        fill_m = (242, 97, 32) if act else (255, 255, 255)
        out_m = (242, 97, 32) if act else BORDER_LIGHT
        tc_m = (255, 255, 255) if act else TEXT_MAIN
        draw.rounded_rectangle([mx, c_top + 228, mx + 66, c_top + 260], radius=16, fill=fill_m, outline=out_m, width=1)
        draw.text((mx + 33, c_top + 244), ml, font=get_font(10.5, 'bold'), fill=tc_m, anchor='mm')
    # Bottom batch control pair (fills bottom cleanly to align with Col 1 & 4)
    draw.rounded_rectangle([k2 + 18, c_top + 272, k2 + 196, c_bot - 18], radius=16, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
    draw.text((k2 + 107, c_top + 288), "전체끄기", font=get_font(10.5, 'medium'), fill=TEXT_MAIN, anchor='mm')
    draw.rounded_rectangle([k2 + 208, c_top + 272, k2 + col_w - 18, c_bot - 18], radius=16, fill=(242, 97, 32))
    draw.text((k2 + 297, c_top + 288), "전체켜기", font=get_font(10.5, 'bold'), fill=(255, 255, 255), anchor='mm')

    # --- COMP COL 3: GNB TABS, PROGRESS BARS, SLIDER & SUB-TABS ---
    k3 = k2 + col_w + col_gap
    draw.rounded_rectangle([k3, c_top, k3 + col_w, c_bot], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((k3 + 18, c_top + 16), "C. Domain GNB · Progress · Sliders", font=get_font(11, 'bold'), fill=TEXT_MAIN)

    draw.rounded_rectangle([k3 + 18, c_top + 44, k3 + col_w - 18, c_top + 82], radius=8, fill=(105, 119, 250))
    draw.rectangle([k3 + 96, c_top + 44, k3 + 194, c_top + 82], fill=(79, 91, 213))
    for gx_i, gt, gact in [(k3 + 56, "통화", True), (k3 + 145, "세대현관", True), (k3 + 244, "공동현관", False), (k3 + 336, "경비실", False)]:
        draw.text((gx_i, c_top + 63), gt, font=get_font(11, 'bold' if gact else 'medium'), fill=(255, 255, 255) if gact else (210, 218, 255), anchor='mm')

    draw.text((k3 + 18, c_top + 98), "4-Stage Air Quality & Energy Progress", font=get_font(9.5, 'medium'), fill=TEXT_SUB)
    progs = [("좋음", (54, 195, 255), 0.28), ("보통", (172, 217, 51), 0.54), ("나쁨", (252, 199, 75), 0.78), ("위험", (242, 97, 32), 1.0)]
    for pi, (pl, pcol, pct) in enumerate(progs):
        py_p = c_top + 120 + pi * 22
        draw.text((k3 + 18, py_p + 6), pl, font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        bar_x, bar_w = k3 + 60, col_w - 78
        draw.rounded_rectangle([bar_x, py_p, bar_x + bar_w, py_p + 11], radius=5, fill=(226, 232, 240))
        draw.rounded_rectangle([bar_x, py_p, bar_x + int(bar_w * pct), py_p + 11], radius=5, fill=pcol)

    draw.text((k3 + 18, c_top + 216), "Volume & HEMS Target Slider", font=get_font(9.5, 'medium'), fill=TEXT_SUB)
    sl_y = c_top + 244
    draw.rounded_rectangle([k3 + 18, sl_y - 4, k3 + col_w - 18, sl_y + 4], radius=4, fill=(226, 232, 240))
    draw.rounded_rectangle([k3 + 18, sl_y - 4, k3 + 230, sl_y + 4], radius=4, fill=(105, 119, 250))
    draw.ellipse([k3 + 217, sl_y - 13, k3 + 243, sl_y + 13], fill=(105, 119, 250))
    draw.ellipse([k3 + 224, sl_y - 6, k3 + 236, sl_y + 6], fill=(255, 255, 255))
    draw.rectangle([k3 + 318, sl_y - 9, k3 + 321, sl_y + 9], fill=(242, 97, 32))
    draw.text((k3 + 320, sl_y - 16), "목표", font=get_font(8.5, 'bold'), fill=(242, 97, 32), anchor='mm')

    # Bottom HEMS Sub-Tab Switcher (aligns cleanly with Col 1, 2, 4 bottom)
    draw.rounded_rectangle([k3 + 18, c_top + 272, k3 + col_w - 18, c_bot - 18], radius=10, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
    for ti, (tl, tact) in enumerate([("전기", True), ("가스", False), ("수도", False)]):
        tx_t = k3 + 18 + ti * 122 + 61
        draw.text((tx_t, c_top + 286), tl, font=get_font(10.5, 'bold' if tact else 'medium'), fill=(35, 166, 150) if tact else TEXT_SUB, anchor='mm')
        if tact:
            draw.rectangle([tx_t - 34, c_bot - 22, tx_t + 34, c_bot - 19], fill=(35, 166, 150))

    # --- COMP COL 4: COMMON SYSTEM BARS & FEEDBACK TOASTS (DARK CARD) ---
    k4 = k3 + col_w + col_gap
    draw.rounded_rectangle([k4, c_top, k4 + col_w, c_bot], radius=12, fill=(20, 25, 36))
    draw.text((k4 + 18, c_top + 16), "D. System Bars · Toasts · Badges", font=get_font(11, 'bold'), fill=(255, 255, 255))

    draw.text((k4 + 18, c_top + 44), "Common Android System Bar (Normal)", font=get_font(9, 'medium'), fill=(148, 163, 184))
    draw.rounded_rectangle([k4 + 18, c_top + 64, k4 + col_w - 18, c_top + 100], radius=8, fill=(35, 34, 34), outline=(71, 85, 105), width=1)
    draw.text((k4 + 34, c_top + 82), "← 뒤로  ·  홈  ·  최근앱", font=get_font(10.5, 'bold'), fill=(241, 245, 249), anchor='lm')
    draw.text((k4 + col_w - 32, c_top + 82), "CAM · NET · 오후 12:34", font=get_font(9.5, 'medium'), fill=(203, 213, 225), anchor='rm')

    draw.text((k4 + 18, c_top + 114), "Emergency Alert System Bar (#FF2300)", font=get_font(9, 'medium'), fill=(252, 165, 165))
    draw.rounded_rectangle([k4 + 18, c_top + 134, k4 + col_w - 18, c_top + 170], radius=8, fill=(255, 35, 0))
    draw.text((k4 + 34, c_top + 152), "← 뒤로  ·  홈  ·  최근앱", font=get_font(10.5, 'bold'), fill=(255, 255, 255), anchor='lm')
    draw.text((k4 + col_w - 32, c_top + 152), "긴급 경보 · 오후 12:34", font=get_font(9.5, 'bold'), fill=(255, 255, 255), anchor='rm')

    draw.text((k4 + 18, c_top + 188), "System Feedback Toast & Status Badges", font=get_font(9, 'medium'), fill=(148, 163, 184))
    draw.rounded_rectangle([k4 + 18, c_top + 210, k4 + col_w - 18, c_top + 244], radius=17, fill=(65, 68, 76))
    draw.text((k4 + col_w // 2, c_top + 227), "적용이 완료되었습니다", font=get_font(11, 'bold'), fill=(255, 255, 255), anchor='mm')

    badges = [("알림 1", (255, 54, 69)), ("CAM ON", (35, 166, 150)), ("NET OK", (105, 119, 250)), ("외출 방범", (242, 97, 32))]
    bx_s = k4 + 18
    for bl, bcol in badges:
        bw_s = 86
        draw.rounded_rectangle([bx_s, c_top + 266, bx_s + bw_s, c_bot - 18], radius=16, fill=bcol)
        draw.text((bx_s + bw_s // 2, c_top + 285), bl, font=get_font(9.5, 'bold'), fill=(255, 255, 255), anchor='mm')
        bx_s += bw_s + 8

    draw_footer(draw, 7)
    img.save(os.path.join(OUT_DIR, "slide_07.png"), quality=95)
    print("Generated slide_07.png")

# -------------------------------------------------------------
# SLIDE 14: BUSINESS IMPACT & STAR RETROSPECTIVE (EDITORIAL MINIMALIST)
# -------------------------------------------------------------
# -------------------------------------------------------------
# SLIDE 14: B2B MULTI-FORM-FACTOR VARIATION & UX DEV TEAM DIRECTING
# -------------------------------------------------------------
def make_slide_14_b2b_variations():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 14, "B2B VARIATION & UX DEV TEAM DIRECTING",
        "건설사 B2B 확장 | ", "코어 디자인 시스템 기반 멀티 폼팩터 베리에이션 & UX개발팀 디렉팅",
        "초기 단독 구축한 코어 OS 시스템을 기반으로 UX개발팀을 직접 신설·채용하고, 1군 건설사 맞춤형 7~13.3인치 월패드·로비폰 확장을 총괄 디렉팅했습니다.",
        right_badge=("UX개발팀 · 6 LINEUPS", "red")
    )

    var_dir = os.path.join(ASSETS_DIR, "b2b_variations")
    items = [
        ("posco_10_13.png", "POSCO", "blue", "포스코건설 전용 10.1/13.3\" 월패드",
         "하이엔드 네이비 글래스 UI · 방문자 조회 및 제어 고도화",
         ("홈 대시보드", "에너지 게이지·조명/난방 퀵 타일 3단 구성"),
         ("방문자 조회", "현관 실영상 녹화·확인 목록·문열림 원터치 CTA")),
        ("hyundai_hems.png", "HYUNDAI", "red", "HT/현대건설 범용 월패드",
         "HEMS 실시간 전력·가스·수도 에너지 미터링 대시보드",
         ("통합 홈", "날씨·미세먼지·EMS 링 차트·8대 퀵 아이콘"),
         ("HEMS 미터링", "실시간 사용량 게이지·누적 요금·목표 대비율 시각화")),
        ("kumho_13.png", "KUMHO", "dark", "금호건설 전용 13.3\" 월패드",
         "대화면 3분할 멀티 대시보드 · 직관적 엘리베이터 호출",
         ("13.3\" 멀티 홈", "공지/주차(좌)·시계/에너지(중)·제어/호출(우) 3단"),
         ("엘리베이터", "1·2호기 실시간 층수 대형 표기 및 목적층 원터치")),
        ("hanyang_10.png", "HANYANG", "teal", "한양건설 전용 10.1\" 월패드",
         "건설사 브랜드 커스텀 컬러 테마(퍼플·민트) · EMS 그래프",
         ("브랜드 테마", "건설사 BI(퍼플·민트) 토큰 스킨 적용 및 우측 퀵바"),
         ("EMS 그래프", "전기·수도·가스 월별 사용량 vs 동평형 평균 비교")),
        ("hyundai_eng_7.png", "7\" PORTRAIT", "red", "HT/현대엔지니어링 범용 7\" 월패드",
         "세로형 폼팩터 최적화 · 퀵 제어 및 무인택배 확인 UI",
         ("세로형 홈", "일괄소등·쿡탑차단·엘리베이터 상단 원형 퀵버튼 배치"),
         ("무인택배", "도착 알림 리스트 및 택배 보관함 상태 즉시 확인")),
        ("ht_lobby_10.png", "LOBBY PHONE", "blue", "HT 범용 10.1\" 안면인식 로비폰",
         "공용부 얼굴인식 출입 · 세대호출 대형 키패드 UX 확장",
         ("로비폰 대기", "날씨·얼굴인식·세대/경비 호출 및 하단 키패드 안내"),
         ("세대 호출", "고대비 대형 동·호수 표시 및 오입력 방지 넘버패드"))
    ]

    card_w, card_h = 556, 374
    gap_x, gap_y = 26, 18
    start_x, start_y = 100, 206

    for idx, (fn, badge, th, title, sub, cap_l, cap_r) in enumerate(items):
        col = idx % 3
        row = idx // 3
        cx = start_x + col * (card_w + gap_x)
        cy = start_y + row * (card_h + gap_y)

        # Clean editorial card
        draw.rounded_rectangle([cx, cy, cx + card_w, cy + card_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)

        # Header row inside card
        bw = draw_pill(draw, left_x=cx + 18, cy=cy + 25, text=badge, font=get_font(9.2, 'bold'), theme=th, solid=(idx == 0), pad_x=9, height=21)
        draw.text((cx + 18 + bw + 10, cy + 25), title, font=get_font(12.8, 'bold'), fill=TEXT_MAIN, anchor='lm')
        draw.text((cx + 18, cy + 48), sub, font=get_font(10.3, 'regular'), fill=TEXT_SUB, anchor='lm')

        im = Image.open(os.path.join(var_dir, fn)).convert('RGBA')
        sx1, sx2 = cx + 14, cx + card_w - 14
        stage_w = sx2 - sx1

        if im.height > im.width:
            # Horizontal wallpad pair -> tight stage + crisp 2-column UX annotation footer (ZERO dead space!)
            sy1, sy2 = cy + 64, cy + 266
            stage_h = sy2 - sy1
            draw.rounded_rectangle([sx1, sy1, sx2, sy2], radius=11, fill=(241, 245, 249), outline=(226, 232, 240), width=1)

            mid = im.height // 2
            top_im = im.crop((0, 0, im.width, mid))
            bot_im = im.crop((0, mid, im.width, im.height))
            top_im = top_im.crop(top_im.getbbox()) if top_im.getbbox() else top_im
            bot_im = bot_im.crop(bot_im.getbbox()) if bot_im.getbbox() else bot_im

            inner_gap = 12
            avail_w = (stage_w - 22 - inner_gap) // 2
            avail_h = stage_h - 18
            sc = min(avail_w / top_im.width, avail_h / top_im.height, avail_w / bot_im.width, avail_h / bot_im.height)
            tw1, th1 = int(round(top_im.width * sc)), int(round(top_im.height * sc))
            tw2, th2 = int(round(bot_im.width * sc)), int(round(bot_im.height * sc))
            total_w = tw1 + inner_gap + tw2
            px1 = sx1 + (stage_w - total_w) // 2
            py1 = sy1 + (stage_h - th1) // 2
            py2 = sy1 + (stage_h - th2) // 2
            r1 = top_im.resize((tw1, th1), Image.Resampling.LANCZOS)
            r2 = bot_im.resize((tw2, th2), Image.Resampling.LANCZOS)
            img.paste(r1, (px1, py1), r1)
            img.paste(r2, (px1 + tw1 + inner_gap, py2), r2)

            # 2-column structured UX insight boxes directly below (y = 274..360)
            by1, by2 = cy + 275, cy + card_h - 14
            box_w = (stage_w - 10) // 2
            for b_idx, (b_lbl, b_txt) in enumerate([cap_l, cap_r]):
                bx1 = sx1 + b_idx * (box_w + 10)
                draw.rounded_rectangle([bx1, by1, bx1 + box_w, by2], radius=9, fill=(248, 250, 252), outline=(226, 232, 240), width=1)
                lbl_col = HT_BLUE if th == 'blue' else (HT_RED if th == 'red' else (HT_TEAL if th == 'teal' else TEXT_MAIN))
                draw.text((bx1 + 12, by1 + 12), f"• {b_lbl}", font=get_font(9.8, 'bold'), fill=lbl_col)
                lines = wrap_text(b_txt, get_font(9.6, 'regular'), box_w - 24, draw)
                ly = by1 + 32
                for l in lines[:2]:
                    draw.text((bx1 + 12, ly), l, font=get_font(9.6, 'regular'), fill=(51, 65, 85))
                    ly += 17
        else:
            # Portrait pair (7" wallpad / 10.1" lobbyphone) -> Left full-height stage + Right stacked 2-row UX insight panel!
            sy1, sy2 = cy + 64, cy + card_h - 14
            stage_h = sy2 - sy1
            left_stage_w = 342
            right_gap = 10
            rx1 = sx1 + left_stage_w + right_gap
            right_w = sx2 - rx1

            # Left portrait hardware stage
            draw.rounded_rectangle([sx1, sy1, sx1 + left_stage_w, sy2], radius=11, fill=(241, 245, 249), outline=(226, 232, 240), width=1)
            im = im.crop(im.getbbox()) if im.getbbox() else im
            max_w = left_stage_w - 18
            max_h = stage_h - 16
            sc = min(max_w / im.width, max_h / im.height)
            tw, th_px = int(round(im.width * sc)), int(round(im.height * sc))
            res = im.resize((tw, th_px), Image.Resampling.LANCZOS)
            px = sx1 + (left_stage_w - tw) // 2
            py = sy1 + (stage_h - th_px) // 2
            img.paste(res, (px, py), res)

            # Right stacked 2 UX insight boxes
            box_h = (stage_h - 10) // 2
            lbl_col = HT_BLUE if th == 'blue' else HT_RED
            for b_idx, (b_lbl, b_txt) in enumerate([cap_l, cap_r]):
                by1 = sy1 + b_idx * (box_h + 10)
                by2 = by1 + box_h
                draw.rounded_rectangle([rx1, by1, rx1 + right_w, by2], radius=10, fill=(248, 250, 252), outline=(226, 232, 240), width=1)
                draw.text((rx1 + 12, by1 + 14), f"• {b_lbl}", font=get_font(10.0, 'bold'), fill=lbl_col)
                lines = wrap_text(b_txt, get_font(9.6, 'regular'), right_w - 24, draw)
                ly = by1 + 36
                for l in lines[:4]:
                    draw.text((rx1 + 12, ly), l, font=get_font(9.6, 'regular'), fill=(51, 65, 85))
                    ly += 18

    draw_footer(draw, 14)
    img.save(os.path.join(OUT_DIR, "slide_14.png"), quality=95)
    print("Generated slide_14.png")

def make_slide_15_outcomes():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 15, "OUTCOMES & RETROSPECTIVE",
        "Outcomes & Retrospective | ", "차세대 스마트홈 OS 표준 확립 및 6년의 회고",
        "1군 건설사 플래그십 라인업 전환 성과와 임베디드 OS·모바일 앱 통합 설계 핵심 회고",
        right_badge=("PROJECT OUTCOMES", "red")
    )

    # ---------------------------------------------------------
    # TIER 1 (y=212..344, h=132): 4 CLEAN EXECUTIVE KPI CARDS
    # ---------------------------------------------------------
    t1_y, t1_h, mw = 212, 132, 412
    kpis = [
        ("DURATION", "6 Years", "2018.05 – 2024.02 장기 총괄", HT_RED),
        ("LEADERSHIP", "Solo → Team", "초기 100% 단독 구축 후 UX개발팀 신설·디렉팅", HT_RED),
        ("TIER-1 CLIENTS", "6+ Brands", "현대·포스코·금호·한양·대우건설 등 확장", HT_BLUE),
        ("ECOSYSTEM", "OS + App + Lobby", "월패드 · imazu 2.0 · HT HOME · 로비폰", HT_TEAL)
    ]
    for idx, (kb, kv, kd, accent) in enumerate(kpis):
        mx = 100 + idx * (mw + 24)
        draw.rounded_rectangle([mx, t1_y, mx + mw, t1_y + t1_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        # Subtle top color indicator bar
        draw.rounded_rectangle([mx + 26, t1_y + 20, mx + 58, t1_y + 24], radius=2, fill=accent)
        draw.text((mx + 68, t1_y + 22), kb, font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((mx + 26, t1_y + 42), kv, font=get_font(28, 'black'), fill=TEXT_MAIN)
        draw.text((mx + 26, t1_y + 94), kd, font=get_font(11.5, 'medium'), fill=TEXT_SUB)

    # ---------------------------------------------------------
    # TIER 2 (y=366..626, h=260): CLEAN BEFORE (LIGHT) -> AFTER (DARK FLAGSHIP)
    # ---------------------------------------------------------
    t2_y, t2_h, half_w = 366, 260, 836
    # LEFT: BEFORE (Clean Neutral Slate — zero muddy pink)
    lx = 100
    draw.rounded_rectangle([lx, t2_y, lx + half_w, t2_y + t2_h], radius=16, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    bw_bf = draw_pill(draw, left_x=lx + 28, cy=t2_y + 34, text="BEFORE · LEGACY LINUX", font=get_font(9.5, 'bold'), theme='gray', pad_x=10, height=22)
    draw.text((lx + 28 + bw_bf + 12, t2_y + 34), "확장성 한계 · 복잡한 메뉴 · 낮은 가독성", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    before_rows = [
        ("OS 확장성", "폐쇄형 리눅스 구조로 신규 IoT·건설사 커스텀 대응 지연"),
        ("탐색 · 알림", "앱 서랍·공통 시스템바·통합 알림 부재로 기능 탐색 혼란"),
        ("조작성", "작은 글씨·낮은 대비·좁은 터치 영역으로 입주 CS 빈발")
    ]
    for i, (k, v) in enumerate(before_rows):
        ry = t2_y + 72 + i * 58
        draw.line([(lx + 28, ry), (lx + half_w - 28, ry)], fill=BORDER_LIGHT, width=1)
        draw.text((lx + 28, ry + 29), k, font=get_font(12, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((lx + 156, ry + 29), v, font=get_font(12, 'regular'), fill=(71, 85, 105), anchor='lm')

    # Center Transition Arrow Circle
    acx, acy = 960, t2_y + t2_h // 2
    draw.ellipse([acx - 20, acy - 20, acx + 20, acy + 20], fill=HT_RED)
    draw.text((acx, acy - 1), "→", font=get_font(18, 'bold'), fill=(255, 255, 255), anchor='mm')

    # RIGHT: AFTER (Sleek Dark Navy Flagship Card for high-contrast visual impact)
    rx = 984
    draw.rounded_rectangle([rx, t2_y, rx + half_w, t2_y + t2_h], radius=16, fill=(15, 23, 42))
    bw_af = draw_pill(draw, left_x=rx + 28, cy=t2_y + 34, text="AFTER · ANDROID CUSTOM OS", font=get_font(9.5, 'bold'), theme='red', solid=True, pad_x=10, height=22)
    draw.text((rx + 28 + bw_af + 12, t2_y + 34), "1군 건설사 차세대 스마트홈 플래그십 표준", font=get_font(14.5, 'bold'), fill=(255, 255, 255), anchor='lm')

    after_rows = [
        ("OS 확장성", "Android Custom OS 전면 전환으로 건설사 맞춤형 확장성 확보"),
        ("탐색 · 알림", "업계 최초 3대 앱 서랍 · 공통 시스템바 · 통합 알림 센터 구축"),
        ("생태계 연동", "원거리 고대비 UI · 월패드–모바일(imazu 2.0/IoT) 양방향 연동")
    ]
    for i, (k, v) in enumerate(after_rows):
        ry = t2_y + 72 + i * 58
        draw.line([(rx + 28, ry), (rx + half_w - 28, ry)], fill=(30, 41, 59), width=1)
        draw.text((rx + 28, ry + 29), k, font=get_font(12, 'bold'), fill=(251, 113, 133), anchor='lm')
        draw.text((rx + 156, ry + 29), v, font=get_font(12, 'semibold'), fill=(241, 245, 249), anchor='lm')

    # ---------------------------------------------------------
    # TIER 3 (y=648..960, h=312): EDITORIAL 4-COLUMN STAR RETROSPECTIVE
    # ---------------------------------------------------------
    sy, sw, sh = 648, 1720, 312
    draw.rounded_rectangle([100, sy, 100 + sw, sy + sh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=sy + 32, text="STAR RETROSPECTIVE", font=get_font(9.5, 'bold'), theme='dark', solid=True, pad_x=10, height=22)
    draw.text((128 + bw_s + 14, sy + 32), "임베디드 리눅스에서 차세대 Android Custom OS · 모바일 앱 생태계까지 완주한 핵심 회고", font=get_font(13.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.line([(128, sy + 58), (1792, sy + 58)], fill=BORDER_LIGHT, width=1)

    stars = [
        ("01 · SITUATION", "폐쇄형 OS의 확장성 한계", HT_RED,
         "기존 리눅스 월패드는 건설사별 커스텀과 신규 IoT 확장에 한계가 있었으며, 복잡한 메뉴와 낮은 시인성으로 입주 후 CS가 누적되는 구조적 문제가 있었습니다."),
        ("02 · TASK", "전 세대 스마트홈 OS 표준 수립", HT_BLUE,
         "부팅·런처·앱서랍까지 Android Custom OS 아키텍처를 전면 재설계하고, 1군 건설사 요구와 온 가족의 직관적 사용성을 동시에 충족하는 UX 표준을 세워야 했습니다."),
        ("03 · ACTION", "초기 단독 구축 후 UX개발팀 신설·디렉팅", HT_TEAL,
         "월패드 OS·HT HOME·imazu 2.0을 초기 1인 단독으로 기획·디자인해 코어 시스템을 완성한 뒤, 이를 기반으로 UX개발팀을 직접 신설·채용하고 R&R 분담 및 건설사 확장을 디렉팅했습니다."),
        ("04 · RESULT", "1군 건설사 멀티 폼팩터 생태계 안착", HT_RED,
         "현대건설·포스코·금호·한양·현대엔지니어링 등 국내 1군 건설사에 7~24인치 월패드, 10.1인치 안면인식 로비폰, 연동 모바일 앱까지 통합 스마트홈 표준을 성공적으로 안착시켰습니다.")
    ]
    col_w_s = (1664 - 72) // 4  # 398px each, 24px gap
    for idx, (tag, headline, accent, body) in enumerate(stars):
        sx = 128 + idx * (col_w_s + 24)
        if idx > 0:
            draw.line([(sx - 12, sy + 76), (sx - 12, sy + sh - 26)], fill=(241, 245, 249), width=1)
        draw.text((sx, sy + 80), tag, font=get_font(10, 'bold'), fill=accent)
        draw.text((sx, sy + 104), headline, font=get_font(15, 'bold'), fill=TEXT_MAIN)
        lines = wrap_text(body, get_font(12, 'regular'), col_w_s - 6, draw)
        ly = sy + 140
        for l in lines[:5]:
            draw.text((sx, ly), l, font=get_font(12, 'regular'), fill=(71, 85, 105))
            ly += 24

    draw_footer(draw, 15)
    img.save(os.path.join(OUT_DIR, "slide_15.png"), quality=95)
    print("Generated slide_15.png")

if __name__ == '__main__':
    for fn in [
        make_slide_01, make_slide_03, make_slide_03_research,
        make_slide_06, make_slide_07, make_slide_08, make_slide_13,
        make_slide_09_launcher_flow, make_slide_10_systembar_bg,
        make_slide_11_app_functions, make_slide_12_hvac_info,
        make_slide_12_app_connection, make_slide_12_upgrade_launcher,
        make_slide_14_b2b_variations, make_slide_15_outcomes
    ]:
        fn()
    pdf_path = os.path.join(BASE_DIR, "HT_Android_Custom_Wallpad_Portfolio.pdf")
    slides = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert('RGB') for i in range(1, TOTAL_SLIDES + 1)]
    slides[0].save(pdf_path, save_all=True, append_images=slides[1:], resolution=100.0)
    print(f"Successfully compiled {len(slides)} slides -> {pdf_path}")
