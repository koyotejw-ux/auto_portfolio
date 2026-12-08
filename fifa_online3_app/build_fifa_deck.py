import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
ROOT = r"d:\097.flutter_project\auto_portfolio"
BASE_DIR = os.path.join(ROOT, "fifa_online3_app")
SLICE_DIR = os.path.join(BASE_DIR, "assets", "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
HUB_ASSETS = os.path.join(ROOT, "assets")
os.makedirs(OUT_DIR, exist_ok=True)

# FIFA Online 3 Bespoke Theme Palette — Night Stadium Pitch Emerald-Navy
BG_DARK = (6, 22, 24)           # #061618 Stadium Pitch Dark
CARD_DARK = (12, 34, 38)        # #0C2226 Pitch Card
SURFACE_DARK = (18, 48, 54)     # #123036 Elevated Pitch Surface
BORDER_DARK = (30, 76, 82)      # #1E4C52 Stadium Teal Border
TEAL = (20, 184, 166)           # #14B8A6 (Pitch Emerald)
BLUE = (29, 143, 225)           # #1D8FE1 (FIFA Blue)
GOLD = (245, 183, 39)
TEXT_MAIN = (248, 250, 252)
TEXT_SUB = (180, 195, 216)
TEXT_MUTED = (120, 140, 168)

TOTAL_SLIDES = 5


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
    gd.ellipse([1060, -180, 2120, 700], fill=(20, 184, 166, 40))
    gd.ellipse([-240, 600, 620, 1280], fill=(132, 204, 22, 24))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img = Image.alpha_composite(base, glow).convert("RGB")
    return img, ImageDraw.Draw(img)


def draw_pill(draw, left_x=None, cx=None, cy=0, text="", font=None, bg=(12, 42, 46), border=TEAL, text_col=TEAL, pad_x=12, height=26):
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
    rb_txt = "FIFA3 COMPANION APP"
    rb_f = get_font(10, 'bold')
    rb_w = int(round(draw.textlength(rb_txt, font=rb_f) + 28))
    draw_pill(draw, left_x=1820 - rb_w, cy=78, text=rb_txt, font=rb_f,
              bg=TEAL, border=TEAL, text_col=(6, 22, 24), pad_x=14, height=26)
    f_t = get_font(31, 'bold')
    tw_clean = title_w.rstrip()
    if tw_clean.endswith("|") or tw_clean.endswith("·") or tw_clean.endswith(":"):
        left_part = tw_clean[:-1].rstrip()
        wl = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_MAIN)
        sep_x = int(round(100 + wl + 16))
        draw.line([(sep_x, 124), (sep_x, 152)], fill=(56, 112, 118), width=2)
        draw.text((sep_x + 16, 118), title_accent.lstrip(), font=f_t, fill=TEAL)
    else:
        wl = draw.textlength(title_w, font=f_t)
        draw.text((100, 118), title_w, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + wl, 118), title_accent, font=f_t, fill=TEAL)
    draw.text((100, 168), subtitle, font=get_font(14, 'regular'), fill=TEXT_SUB)


def draw_standard_footer(draw, page_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_DARK, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "FIFA ONLINE 3 · COMPANION APP"
    draw.text((100, 1018), brand, font=f_b, fill=TEAL)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   넥슨코리아 피파온라인3 모바일 소셜 앱 UX/UI", font=get_font(10.5, 'medium'), fill=TEXT_MUTED)
    draw.text((1060, 1018), "Android / iOS · 원형 레이더 허브 & 실시간 소셜 컴패니언", font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='mt')
    draw.text((1820, 1018), f"PAGE {page_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')


def make_portrait_phone_mockup(img_name, screen_w, screen_h):
    im = Image.open(os.path.join(SLICE_DIR, img_name)).convert("RGB")
    screen = im.resize((screen_w, screen_h), Image.Resampling.LANCZOS)
    bezel_x, bezel_y = 12, 22
    pw, ph = screen_w + bezel_x * 2, screen_h + bezel_y * 2
    pad = 36
    ss = 2
    cw, ch = (pw + pad * 2) * ss, (ph + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox, oy, bw_s, bh_s = pad * ss, pad * ss, pw * ss, ph * ss
    r_out, r_in = 30 * ss, 16 * ss

    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([ox + 5 * ss, oy + 14 * ss, ox + bw_s + 5 * ss, oy + bh_s + 14 * ss],
                                         radius=r_out, fill=(0, 0, 0, 155))
    sh = sh.filter(ImageFilter.GaussianBlur(14 * ss))
    canvas = Image.alpha_composite(canvas, sh)
    d = ImageDraw.Draw(canvas)

    d.rounded_rectangle([ox, oy, ox + bw_s, oy + bh_s], radius=r_out,
                        fill=(20, 28, 42, 255), outline=(88, 114, 148, 255), width=2 * ss)
    d.rounded_rectangle([ox + 4 * ss, oy + 4 * ss, ox + bw_s - 4 * ss, oy + bh_s - 4 * ss], radius=r_out - 4 * ss,
                        fill=(8, 12, 20, 255), outline=(36, 50, 72, 255), width=1 * ss)
    # Top speaker pill
    d.rounded_rectangle([ox + bw_s // 2 - 22 * ss, oy + 10 * ss, ox + bw_s // 2 + 22 * ss, oy + 14 * ss],
                        radius=2 * ss, fill=(44, 58, 80, 255))

    sc_2x = screen.resize((screen_w * ss, screen_h * ss), Image.Resampling.LANCZOS)
    mask = Image.new("L", (screen_w * ss, screen_h * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, screen_w * ss - 1, screen_h * ss - 1], radius=r_in, fill=255)
    canvas.paste(sc_2x, (ox + bezel_x * ss, oy + bezel_y * ss), mask)
    return canvas.resize((pw + pad * 2, ph + pad * 2), Image.Resampling.LANCZOS)


# =========================================================
# SLIDE 01: Hero Cover (Standard Flagship + 3 Aligned Portrait Phones)
# =========================================================
def make_slide_01():
    img = Image.new("RGBA", (W, H), (*BG_DARK, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([960, -140, 2060, 860], fill=(20, 184, 166, 36))
    gd.ellipse([1220, 440, 2040, 1140], fill=(29, 143, 225, 30))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)

    draw.line([(100, 48), (1820, 48)], fill=BORDER_DARK, width=1)
    draw_pill(draw, left_x=100, cy=78, text="MOBILE COMPANION APP UX/UI", font=get_font(10.5, 'bold'), pad_x=14, height=26)
    draw.text((1820, 78), "모바일 앱 UX/UI 디자인 · Android / iOS · 넥슨코리아", font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 146), "FIFA ONLINE 3 · MOBILE COMPANION APP", font=get_font(12, 'bold'), fill=TEAL)
    f_hero = get_font(30, 'black')
    h1 = "피파의 역동성을 모바일로, "
    h2 = "피파온라인3 컴패니언 앱."
    w1 = draw.textlength(h1, font=f_hero)
    draw.text((100, 184), h1, font=f_hero, fill=TEXT_MAIN)
    draw.text((100 + w1, 184), h2, font=f_hero, fill=TEAL)

    draw.text((100, 252), "피파온라인3 PC 본편의 브랜드 아이덴티티와 역동적 축구 감성을 모바일에 이식하고,", font=get_font(12.5, 'regular'), fill=TEXT_SUB)
    draw.text((100, 280), "실시간 접속 친구·추천 매칭·1:1 메신저·알림 설정까지 직관적인 소셜 허브 UX로 설계", font=get_font(12.5, 'regular'), fill=TEXT_SUB)

    features = [
        ("01", "브랜드 연속성", "PC 피파온라인3 아이덴티티 이식", "Brand Continuity",
         "본편 게임에서 자주 사용되는 딥블루·피치 에메랄드 컬러와 다이나믹 라이팅을 모바일에 일관 적용했습니다."),
        ("02", "원형 허브 UX", "게임중 실시간 상태 원형 레이더 대시보드", "Dynamic Main Hub",
         "접속 친구 수(43명)·신청(25)·메세지(33)·추천(04)을 역동적인 원형 레이더 구조로 배치해 즉각 인지하게 설계했습니다."),
        ("03", "실시간 소셜", "추천 매칭 · 1:1 메신저 · 친구 바텀시트", "Social Companion",
         "최근 접속 추천 친구 매칭부터 실시간 게임 채팅, 프로필/대화/삭제 원터치 바텀시트까지 소셜 동선을 단축했습니다."),
        ("04", "디자인 시스템", "Brand · Simple · Dynamic 아이콘 & 타이포", "Mobile UI System",
         "나눔고딕 명료한 가독성과 6종 심플 벡터 아이콘, 다크 토글 스위치 컴포넌트로 깔끔한 앱 체계를 완성했습니다."),
    ]
    fy = 342
    for num, badge, title, eng, desc in features:
        draw.text((100, fy + 10), num, font=get_font(10.5, 'black'), fill=BLUE, anchor='lm')
        bw = draw_pill(draw, left_x=136, cy=fy + 10, text=badge, font=get_font(9.2, 'bold'), pad_x=10, height=22)
        tx = 136 + bw + 14
        draw.text((tx, fy + 10), title, font=get_font(12.3, 'bold'), fill=TEXT_MAIN, anchor='lm')
        tw = draw.textlength(title, font=get_font(12.3, 'bold'))
        draw.text((tx + tw + 10, fy + 10), f"· {eng}", font=get_font(10, 'medium'), fill=TEXT_MUTED, anchor='lm')
        draw.text((136, fy + 38), desc, font=get_font(10.2, 'regular'), fill=TEXT_SUB)
        draw.line([(100, fy + 76), (860, fy + 76)], fill=(22, 34, 56), width=1)
        fy += 96

    # Right Hero: 3 Aligned Portrait Mobile Mockups (Center Hero Main + Left Recommend + Right Message, balanced 4-side margins!)
    p_left = make_portrait_phone_mockup("fifa_02_recommend.png", 232, 398)
    p_right = make_portrait_phone_mockup("fifa_03_message.png", 232, 398)
    p_center = make_portrait_phone_mockup("fifa_01_main.png", 274, 466)

    img.alpha_composite(p_left, (966, 224))
    img.alpha_composite(p_right, (1450, 224))
    img.alpha_composite(p_center, (1186, 174))

    img = img.convert("RGB")
    draw = ImageDraw.Draw(img)

    # Bottom 4-Column Summary Strip
    by1, by2 = 824, 948
    draw.rounded_rectangle([100, by1, 1820, by2], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    summary_cols = [
        ("담당 역할", "신규 앱 UX/UI 디자인 100%", "컨셉 정의 · 정보 구조 · 5대 핵심 화면 · 아이콘 시스템"),
        ("소속 / 플랫폼", "넥슨코리아 · Android / iOS", "피파온라인3 PC 본편 연동 공식 소셜 컴패니언 앱"),
        ("디자인 시스템", "Brand · Simple · Dynamic", "딥블루·피치 에메랄드 · 나눔고딕 · 6종 심플 아이콘"),
        ("핵심 설계 포인트", "원형 레이더 허브 & 실시간 소셜", "접속 현황·추천 친구·1:1 채팅·알림 설정 원스톱 UX"),
    ]
    col_w = 1720 // 4
    for i, (k, v, s) in enumerate(summary_cols):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, by1 + 22), (cx, by2 - 22)], fill=BORDER_DARK, width=1)
        draw.text((cx + 28, by1 + 22), k, font=get_font(9.5, 'bold'), fill=TEAL)
        draw.text((cx + 28, by1 + 50), v, font=get_font(12.2, 'bold'), fill=TEXT_MAIN)
        draw.text((cx + 28, by1 + 84), s, font=get_font(9.5, 'regular'), fill=TEXT_MUTED)

    draw_standard_footer(draw, 1)
    img.save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated fifa slide_01.png")

    # Hub Thumbnail & App Icon
    hub = Image.new("RGBA", (1200, 760), (0, 0, 0, 0))
    hl = make_portrait_phone_mockup("fifa_02_recommend.png", 286, 492)
    hr = make_portrait_phone_mockup("fifa_03_message.png", 286, 492)
    hc = make_portrait_phone_mockup("fifa_01_main.png", 336, 572)
    hub.alpha_composite(hl, (92, 118))
    hub.alpha_composite(hr, (730, 118))
    hub.alpha_composite(hc, (386, 56))
    hub.save(os.path.join(HUB_ASSETS, "fifa_online3_app_clean_devices.png"), "PNG")

    ico = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    idraw = ImageDraw.Draw(ico)
    idraw.rounded_rectangle([8, 8, 248, 248], radius=56, fill=(10, 24, 38, 255), outline=(20, 184, 166, 255), width=6)
    idraw.rounded_rectangle([24, 24, 232, 232], radius=44, fill=(16, 40, 62, 255))
    idraw.text((128, 108), "FO3", font=get_font(62, 'black'), fill=TEAL, anchor='mm')
    idraw.text((128, 184), "MOBILE APP", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='mm')
    ico.save(os.path.join(HUB_ASSETS, "fifa_online3_app_icon.png"), "PNG")
    print("Generated FIFA hub thumbnail & app icon")


# =========================================================
# SLIDE 02: Overview, IA & Social Companion Flow
# =========================================================
def make_slide_02():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "02  프로젝트 개요 & UX 아키텍처",
        "PC 본편과 모바일을 하나로 잇는 ", "실시간 소셜 컴패니언 UX 전략",
        "피파온라인3 유저가 PC 앞을 떠나 있을 때도 친구 접속 현황·추천 매칭·1:1 대화·이벤트 소식을 놓치지 않도록 직관적인 모바일 컴패니언 UX를 설계했습니다."
    )

    # Top 3 Strategy Cards
    cards = [
        ("STRATEGY 01 · BRAND", "PC 본편과의 시각적 연속성",
         "피파온라인3 인게임에서 익숙한 딥블루·피치 에메랄드 컬러와 스포티한 원형 그래픽을 모바일에 그대로 계승했습니다.", TEAL),
        ("STRATEGY 02 · DYNAMIC", "역동적 원형 레이더 메인 허브",
         "정적인 리스트 대신 중앙 대형 원형 게이지로 현재 게임중인 친구(43명)와 알림(신청·메세지·추천)을 한눈에 시각화했습니다.", BLUE),
        ("STRATEGY 03 · SIMPLE", "원터치 소셜 매칭 & 알림 제어",
         "최근 접속 추천 친구 매칭, 실시간 채팅, 친구 프로필 바텀시트, 세밀한 푸시 ON/OFF 설정까지 2-Tap 이내로 완결합니다.", GOLD),
    ]
    cw = 556
    for i, (tag, tt, ds, col) in enumerate(cards):
        cx = 100 + i * (cw + 26)
        draw.rounded_rectangle([cx, 216, cx + cw, 444], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([cx, 216, cx + cw, 221], radius=3, fill=col)
        draw.text((cx + 26, 242), tag, font=get_font(9.5, 'bold'), fill=col)
        draw.text((cx + 26, 270), tt, font=get_font(16, 'bold'), fill=TEXT_MAIN)
        ty = 314
        for l in wrap_text(ds, get_font(10.8, 'regular'), cw - 52, draw):
            draw.text((cx + 26, ty), l, font=get_font(10.8, 'regular'), fill=TEXT_SUB)
            ty += 25

    # Bottom IA & User Flow Diagram (x=100..1820, y=470..962)
    draw.rounded_rectangle([100, 470, 1820, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw = draw_pill(draw, left_x=128, cy=508, text="APP IA & USER FLOW", font=get_font(9.5, 'bold'), pad_x=12, height=24)
    draw.text((128 + bw + 14, 508), "원형 메인 허브를 중심으로 5대 핵심 화면이 유기적으로 연결되는 소셜 컴패니언 구조", font=get_font(12.2, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Root Node -> 5 Screen Nodes
    rcx = 960
    draw.rounded_rectangle([rcx - 190, 548, rcx + 190, 608], radius=30, fill=TEAL, outline=TEAL, width=1)
    draw.text((rcx, 578), "01. 메인 원형 레이더 허브 (게임중 43)", font=get_font(12, 'black'), fill=BG_DARK, anchor='mm')

    nodes = [
        ("02. 추천 친구", "최근 접속 시간 기준\n추천 매칭 · 1:1 신청", TEAL),
        ("03. 메세지 (33)", "실시간 게임 친구\n1:1 말풍선 채팅", BLUE),
        ("04. 친구 목록 (34)", "접속/오프라인 구분\n프로필·대화 바텀시트", TEAL),
        ("05. 설정", "친구추천·계정저장\n항목별 알림 ON/OFF", GOLD),
        ("06. 이벤트 · 더보기", "본편 프로모션 알림\n공지·연동 메뉴 진입", BLUE),
    ]
    nw = 312
    ngap = 22
    sx0 = 136
    draw.line([(rcx, 608), (rcx, 646)], fill=(72, 100, 138), width=2)
    draw.line([(sx0 + nw // 2, 646), (sx0 + 4 * (nw + ngap) + nw // 2, 646)], fill=(72, 100, 138), width=2)

    for i, (nt, nd, col) in enumerate(nodes):
        nx = sx0 + i * (nw + ngap)
        ncx = nx + nw // 2
        draw.line([(ncx, 646), (ncx, 678)], fill=col, width=2)
        draw.polygon([(ncx, 684), (ncx - 5, 674), (ncx + 5, 674)], fill=col)
        draw.rounded_rectangle([nx, 684, nx + nw, 856], radius=14, fill=SURFACE_DARK, outline=col, width=1)
        draw.text((ncx, 718), nt, font=get_font(12.2, 'bold'), fill=col, anchor='mm')
        draw.line([(nx + 24, 744), (nx + nw - 24, 744)], fill=BORDER_DARK, width=1)
        ty = 772
        for line in nd.split('\n'):
            draw.text((ncx, ty), line, font=get_font(10.5, 'medium'), fill=TEXT_MAIN, anchor='mm')
            ty += 28

    draw.rounded_rectangle([128, 882, 1792, 938], radius=10, fill=(12, 42, 46), outline=TEAL, width=1)
    draw.text((960, 910), "메인 레이더에서 신청·메세지·추천 수치를 즉시 확인하고 1-Tap으로 대화·매칭까지 진입하는 마찰 없는 컴패니언 동선",
              font=get_font(10.5, 'bold'), fill=TEAL, anchor='mm')

    draw_standard_footer(draw, 2)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated fifa slide_02.png")


# =========================================================
# SLIDE 03: Complete Mobile Design System (Brand · Simple · Dynamic)
# =========================================================
def make_slide_03():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "03  모바일 디자인 시스템",
        "Brand · Simple · Dynamic, ", "피파온라인3 컴패니언 디자인 시스템",
        "PC 본편의 컬러 아이덴티티를 계승한 4대 컬러 토큰, 나눔고딕 타이포그래피, 6종 개별 슬라이스 아이콘 및 모바일 컴포넌트 규격을 정립했습니다."
    )

    lx, lw = 100, 880
    # 01. Colors
    draw.rounded_rectangle([lx, 214, lx + lw, 468], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 234), "01. BRAND · SIMPLE · DYNAMIC COLOR PALETTE", font=get_font(10, 'bold'), fill=TEAL)
    draw.text((lx + 26, 260), "피파온라인3 게임 본편에서 자주 사용되는 컬러와 매칭해 시각적 연속성 부여", font=get_font(11, 'medium'), fill=TEXT_SUB)

    swatches = [
        ("FIFA Blue", "헤더 · 강조", "#1B6296", (27, 98, 150)),
        ("Dark Pitch", "앱 베이스", "#243442", (36, 52, 66)),
        ("Emerald", "활성 · ON", "#148F84", (20, 143, 132)),
        ("Pure White", "핵심 텍스트", "#FFFFFF", (255, 255, 255)),
    ]
    sw_w = 196
    for i, (sn, srole, shx, scol) in enumerate(swatches):
        sx = lx + 26 + i * (sw_w + 14)
        draw.rounded_rectangle([sx, 298, sx + sw_w, 446], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.rounded_rectangle([sx + 10, 308, sx + sw_w - 10, 370], radius=8, fill=scol)
        draw.text((sx + 14, 380), sn, font=get_font(11, 'bold'), fill=TEXT_MAIN)
        draw.text((sx + 14, 402), srole, font=get_font(9, 'medium'), fill=TEXT_SUB)
        draw.text((sx + 14, 422), shx, font=get_font(8.6, 'regular'), fill=TEXT_MUTED)

    # 02. Typography
    draw.rounded_rectangle([lx, 488, lx + lw, 716], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 508), "02. TYPOGRAPHY HIERARCHY (나눔고딕)", font=get_font(10, 'bold'), fill=TEAL)
    rows = [
        ("Hero Metric", "나눔고딕 ExtraBold · 42px", "게임중 43  ·  신청 25  ·  메세지 33", TEAL),
        ("App Bar", "나눔고딕 Bold · 18px", "딸기맛지시3 · 친구(34) · 추천 친구", TEXT_MAIN),
        ("List / Chat", "나눔고딕 Medium · 14px", "평균 플레이 시간기준 20분 남음 · 한판 할까?", TEXT_SUB),
        ("Switch / Meta", "나눔고딕 Regular · 12px", "친구추천 ON · 계정저장 · 알림 설정", TEXT_MUTED),
    ]
    ty = 542
    for lbl, spec, sample, col in rows:
        draw.rounded_rectangle([lx + 24, ty, lx + lw - 24, ty + 36], radius=8, fill=SURFACE_DARK)
        draw.text((lx + 38, ty + 18), lbl, font=get_font(9.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((lx + 165, ty + 18), spec, font=get_font(9.2, 'medium'), fill=TEAL, anchor='lm')
        draw.text((lx + 385, ty + 18), sample, font=get_font(10.5, 'bold'), fill=col, anchor='lm')
        ty += 41

    # 03. 6 Individual Sliced Icons
    draw.rounded_rectangle([lx, 736, lx + lw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw.text((lx + 26, 756), "03. SLICED APP ICONOGRAPHY (6 CORE ICONS)", font=get_font(10, 'bold'), fill=TEAL)
    draw.text((lx + 26, 782), "디자인 컨셉에 어울리도록 심플하고 명료하게 제작한 6종 핵심 앱 아이콘 개별 슬라이스", font=get_font(10.6, 'regular'), fill=TEXT_SUB)
    labels = ["활동 · 전적", "친구 추가", "검색", "환경설정", "차단 · 알림", "모바일 연동"]
    iw_t = 128
    for i, lbl in enumerate(labels, 1):
        tx = lx + 26 + (i - 1) * (iw_t + 12)
        draw.rounded_rectangle([tx, 816, tx + iw_t, 940], radius=12, fill=(9, 18, 32), outline=BORDER_DARK, width=1)
        ic_im = Image.open(os.path.join(SLICE_DIR, f"icon_fifa_{i:02d}.png")).convert("RGB")
        sc = min(56 / ic_im.width, 56 / ic_im.height)
        nw, nh = int(ic_im.width * sc), int(ic_im.height * sc)
        img.paste(ic_im.resize((nw, nh), Image.Resampling.LANCZOS), (tx + (iw_t - nw) // 2, 830 + (56 - nh) // 2))
        draw.text((tx + iw_t // 2, 918), lbl, font=get_font(9.2, 'semibold'), fill=TEXT_SUB, anchor='mm')

    # Right Column: Applied Main Radar Screen + Component Highlights
    rx, rw = 1006, 814
    draw.rounded_rectangle([rx, 214, rx + rw, 962], radius=16, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    draw_pill(draw, left_x=rx + 24, cy=248, text="APPLIED MAIN RADAR UI", font=get_font(9.2, 'bold'), pad_x=11, height=22)
    draw.text((rx + 224, 248), "원형 레이더 허브 & 컴포넌트 적용 결과", font=get_font(11.8, 'bold'), fill=TEXT_MAIN, anchor='lm')

    p_main = make_portrait_phone_mockup("fifa_01_main.png", 336, 572)
    img_rgba = img.convert("RGBA")
    img_rgba.alpha_composite(p_main, (rx + 22, 274))
    img = img_rgba.convert("RGB")
    draw = ImageDraw.Draw(img)

    # Right Callout Cards beside phone
    callouts = [
        ("01  동적 원형 레이더", "현재 접속 중인 게임 친구(43명)를 중앙 대형 링으로 강조하고, 주변에 신청·메세지·추천 위성 배지를 배치했습니다.", TEAL),
        ("02  본편 컬러 연속성", "딥블루 상단바와 피치 에메랄드 글로우를 결합해 피파온라인3 PC 본편의 브랜드 감각을 그대로 유지합니다.", BLUE),
        ("03  원터치 하단 액션", "이벤트·더보기 2단 하단 바 및 다크 모드 스위치(ON/OFF)로 한 손 조작 편의성을 높였습니다.", GOLD),
    ]
    cy = 310
    for ct, cd, col in callouts:
        draw.rounded_rectangle([rx + 422, cy, rx + rw - 24, cy + 178], radius=12, fill=SURFACE_DARK, outline=BORDER_DARK, width=1)
        draw.text((rx + 440, cy + 20), ct, font=get_font(11.5, 'bold'), fill=col)
        ty = cy + 52
        for l in wrap_text(cd, get_font(10, 'regular'), rw - 480, draw):
            draw.text((rx + 440, ty), l, font=get_font(10, 'regular'), fill=TEXT_SUB)
            ty += 22
        cy += 196

    draw_standard_footer(draw, 3)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated fifa slide_03.png")


# =========================================================
# SLIDE 04: 5 Core Mobile Screens Showcase
# =========================================================
def make_slide_04():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "04  핵심 5대 모바일 화면",
        "메인 레이더부터 추천·메세지·친구·설정까지, ", "5대 핵심 모바일 UI",
        "피파온라인3 유저의 일일 소셜 루프에 맞춰 설계한 5대 핵심 모바일 화면의 실제 GUI 구현 결과입니다."
    )

    screens = [
        ("01", "메인 허브", "게임중 43명 원형 레이더\n신청·메세지·추천 위성 배지", "fifa_01_main.png"),
        ("02", "추천 친구", "평균 플레이 시간 기준\n최근 접속 추천 친구 매칭", "fifa_02_recommend.png"),
        ("03", "메세지", "실시간 1:1 말풍선 채팅\n즉시 게임 초대 소통", "fifa_03_message.png"),
        ("04", "친구 목록", "접속 친구 상태 리스트 &\n프로필·대화·삭제 바텀시트", "fifa_04_friends.png"),
        ("05", "환경 설정", "친구추천·계정저장 및\n세부 푸시 알림 ON/OFF", "fifa_05_settings.png"),
    ]
    cw = 326
    gap = 22
    img_rgba = img.convert("RGBA")
    for i, (num, title, desc, fn) in enumerate(screens):
        cx = 100 + i * (cw + gap)
        cy = 216
        d_rgba = ImageDraw.Draw(img_rgba)
        d_rgba.rounded_rectangle([cx, cy, cx + cw, 962], radius=16, fill=(*CARD_DARK, 255), outline=(*BORDER_DARK, 255), width=1)
        phone = make_portrait_phone_mockup(fn, 248, 424)
        # center phone (body 272x468, pad 36 -> 344x540)
        img_rgba.alpha_composite(phone, (cx + (cw - phone.width) // 2, cy + 8))

    img = img_rgba.convert("RGB")
    draw = ImageDraw.Draw(img)
    for i, (num, title, desc, fn) in enumerate(screens):
        cx = 100 + i * (cw + gap)
        draw.line([(cx + 22, 766), (cx + cw - 22, 766)], fill=BORDER_DARK, width=1)
        draw.text((cx + 24, 796), num, font=get_font(12, 'black'), fill=TEAL, anchor='lm')
        draw.text((cx + 60, 796), title, font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
        ty = 832
        for line in desc.split('\n'):
            draw.text((cx + 24, ty), line, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ty += 24

    draw_standard_footer(draw, 4)
    img.save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated fifa slide_04.png")


# =========================================================
# SLIDE 05: Outcomes & STAR Retrospective
# =========================================================
def make_slide_05():
    img, draw = new_dark_canvas()
    draw_standard_header(
        draw, "05  OUTCOMES & RETROSPECTIVE",
        "Outcomes & STAR |", "피파온라인3 모바일 컴패니언 앱 성과 및 회고",
        "대형 온라인 스포츠 게임의 브랜드 아이덴티티를 모바일 소셜 앱으로 자연스럽게 확장한 UX/UI 설계 성과와 STAR 회고입니다."
    )

    kpis = [
        ("OWNERSHIP", TEAL, "100%", "컨셉·IA·5대 핵심 화면·아이콘 단독 설계"),
        ("SOCIAL HUB", BLUE, "5대 화면", "레이더 허브·추천·메세지·바텀시트·알림"),
        ("INTERACTION", GOLD, "2-Tap", "원형 허브에서 대화·매칭까지 최단 동선"),
        ("BRAND SYNC", (139, 61, 255), "100%", "PC 본편 딥블루·에메랄드 톤앤매너 계승"),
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
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · STATIC MESSENGER", font=get_font(10, 'bold'),
                     bg=SURFACE_DARK, border=BORDER_DARK, text_col=TEXT_SUB, pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "정적 친구 리스트 · 분산된 소셜 동선", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for j, (k, v) in enumerate([
        ("브랜드감", "일반 텍스트 리스트형 메신저는 스포츠 게임 특유의 역동성 부재"),
        ("상태 인지", "접속 친구·친구 신청·메세지가 탭별로 흩어져 즉각 파악 어려움"),
        ("조작 동선", "프로필 조회·1:1 대화·알림 설정까지 불필요한 다단계 화면 전환"),
    ]):
        ry = 446 + j * 54
        draw.line([(128, ry), (904, ry)], fill=BORDER_DARK, width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_MUTED, anchor='lm')
        draw.text((240, ry + 26), v, font=get_font(11.5, 'regular'), fill=TEXT_SUB, anchor='lm')

    draw.ellipse([936, 478, 984, 526], fill=TEAL)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(6, 22, 24), anchor='mm')

    draw.rounded_rectangle([988, 372, 1820, 628], radius=18, fill=(8, 36, 40), outline=TEAL, width=2)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · RADAR SOCIAL HUB", font=get_font(10, 'bold'),
                     bg=TEAL, border=TEAL, text_col=(6, 22, 24), pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "원형 레이더 허브 & 한 손 2-Tap 소셜 UX", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for j, (k, v) in enumerate([
        ("브랜드감", "PC 본편 딥블루·에메랄드 피치 라이팅을 모바일에 일관 이식"),
        ("상태 인지", "중앙 대형 원형 게이지('게임중 43') + 위성 배지로 1초 상태 파악"),
        ("조작 동선", "추천 매칭·1:1 채팅·친구 바텀시트·ON/OFF 토글 2-Tap 완결"),
    ]):
        ry = 446 + j * 54
        draw.line([(1016, ry), (1792, ry)], fill=(20, 68, 74), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEAL, anchor='lm')
        draw.text((1128, ry + 26), v, font=get_font(11.5, 'semibold'), fill=TEXT_MAIN, anchor='lm')

    # Bottom 4-Col STAR Retrospective
    draw.rounded_rectangle([100, 652, 1820, 962], radius=18, fill=CARD_DARK, outline=BORDER_DARK, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'),
                     bg=TEAL, border=TEAL, text_col=(6, 22, 24), pad_x=12, height=24)
    draw.text((128 + bw_s + 14, 688), "PC 온라인 게임 IP를 모바일 소셜 컴패니언으로 확장한 핵심 회고", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=BORDER_DARK, width=1)

    stars = [
        ("01 · SITUATION", TEAL, "정적 메신저의 몰입감 한계",
         "PC 피파온라인3 유저를 위한 모바일 연동 앱은 일반 메신저처럼 보이면 스포츠 게임 특유의 역동성과 재방문 동기가 떨어지는 문제가 있었습니다."),
        ("02 · TASK", BLUE, "1초 인지 허브 & 한 손 조작 UX",
         "본편 아이덴티티를 계승하면서도 접속 친구·신청·메세지 상태를 1초 만에 파악하고 한 손으로 즉시 대화·매칭하는 동선이 필요했습니다."),
        ("03 · ACTION", GOLD, "원형 레이더 · 바텀시트 · 아이콘",
         "중앙 대형 원형 레이더('게임중 43')와 위성 배지를 설계하고, 플레이 시간 기반 추천·바텀시트·6종 심플 벡터 아이콘 체계를 구축했습니다."),
        ("04 · RESULT", (139, 61, 255), "2-Tap 소셜 컴패니언 기준 정립",
         "브랜드 연속성과 정보 직관성을 동시에 확보해 2-Tap 이내로 핵심 소셜 액션을 완결하는 피파온라인3 공식 모바일 UX 기준을 완성했습니다."),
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

    draw_standard_footer(draw, 5)
    img.save(os.path.join(OUT_DIR, "slide_05.png"), quality=95)
    print("Generated fifa slide_05.png")


def main():
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()
    make_slide_05()
    imgs = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert("RGB") for i in range(1, TOTAL_SLIDES + 1)]
    pdf_path = os.path.join(BASE_DIR, "FIFA_Online3_Mobile_App_Portfolio.pdf")
    imgs[0].save(pdf_path, save_all=True, append_images=imgs[1:], resolution=100.0)
    print(f"Compiled {TOTAL_SLIDES}p PDF -> {pdf_path}")


if __name__ == "__main__":
    main()
