import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\nexon_promotion"
ASSETS_DIR = os.path.join(BASE_DIR, "assets")
SLICED_DIR = os.path.join(ASSETS_DIR, "sliced_additions")
SLICED_ALL = os.path.join(ASSETS_DIR, "sliced_all")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# NEXON Signature Promotion Palette (Sky Cyan + Lime Green + Deep Slate)
NX_BLUE = (0, 157, 220)        # #009DDC Nexon Cyan-Blue
NX_BLUE_DARK = (3, 105, 161)   # #0369A1 Deep Sky
NX_LIME = (132, 204, 22)       # #84CC16 Nexon Lime
NX_LIME_DARK = (77, 124, 15)   # #4D7C0F Deep Lime
NX_ORANGE = (249, 115, 22)     # #F97316 Event Accent
BG_LIGHT = (243, 248, 253)     # #F3F8FD Crisp Nexon Sky-Ice Editorial BG
BG_HERO = (245, 250, 255)      # #F5FAFF Nexon Sky Hero BG
CARD_LIGHT = (255, 255, 255)
BORDER_LIGHT = (218, 230, 242) # Cool Sky Border
TEXT_MAIN = (15, 23, 42)
TEXT_SUB = (100, 116, 139)

TOTAL_SLIDES = 15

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
        os.path.join(r"d:\097.flutter_project\auto_portfolio", "assets", "fonts"),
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

def draw_pill(draw, cx=None, cy=0, text="", font=None, theme='blue', pad_x=12, height=24, left_x=None, solid=False):
    themes = {
        'blue': {
            'bg': NX_BLUE if solid else (240, 249, 255),
            'border': NX_BLUE,
            'text': (255, 255, 255) if solid else NX_BLUE_DARK
        },
        'lime': {
            'bg': NX_LIME if solid else (247, 254, 231),
            'border': NX_LIME,
            'text': (255, 255, 255) if solid else NX_LIME_DARK
        },
        'orange': {
            'bg': NX_ORANGE if solid else (255, 247, 237),
            'border': NX_ORANGE,
            'text': (255, 255, 255) if solid else (194, 65, 12)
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
    th = themes.get(theme, themes['blue'])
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
    draw_pill(draw, left_x=100, cy=78, text=f"{slide_num:02d} {cat}", font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=26)
    if right_badge:
        txt, th = right_badge
        bw = draw.textlength(txt, font=get_font(10.5, 'bold')) + 28
        draw_pill(draw, left_x=1820 - bw, cy=78, text=txt, font=get_font(10.5, 'bold'), theme=th, solid=True, pad_x=14, height=28)
    f_t = get_font(33, 'bold')
    if "|" in title_dark:
        left_part = title_dark.split("|")[0].rstrip()
        w_left = draw.textlength(left_part, font=f_t)
        draw.text((100, 118), left_part, font=f_t, fill=TEXT_MAIN)
        sep_x = int(round(100 + w_left + 16))
        draw.line([(sep_x, 124), (sep_x, 150)], fill=(203, 213, 225), width=2)
        draw.text((sep_x + 16, 118), title_accent, font=f_t, fill=NX_BLUE)
    else:
        w_d = draw.textlength(title_dark, font=f_t)
        draw.text((100, 118), title_dark, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + w_d, 118), title_accent, font=f_t, fill=NX_BLUE)
    draw.text((100, 166), subtitle, font=get_font(14.5, 'regular'), fill=TEXT_SUB)

def draw_footer(draw, slide_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_LIGHT, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "NEXON · PROMOTION DESIGN ARCHIVE"
    draw.text((100, 1018), brand, font=f_b, fill=NX_BLUE)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   넥슨 대표 11대 게임 대형 프로모션 & 온·오프라인 아트 디렉션", font=get_font(11, 'medium'), fill=(148, 163, 184))
    draw.text((1120, 1018), "영웅시대 · 클로저스 · 엘소드 · 크아 · 카트 · 바람 · 테일즈위버 · 피파3 · 에버플래닛 · 삼국지를 품다 · 군주", font=get_font(9.5, 'medium'), fill=(148, 163, 184), anchor='mt')
    draw.text((1820, 1018), f"PAGE {slide_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')

def draw_bottom_highlights(draw, highlights, by=798, bh=162):
    sw = (1720 - 48) // 3
    for idx, (st, sd, th_c) in enumerate(highlights):
        sx = 100 + idx * (sw + 24)
        draw.rounded_rectangle([sx, by, sx + sw, by + bh], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=sx + 22, cy=by + 28, text=st, font=get_font(10.5, 'bold'), theme=th_c, pad_x=10, height=22)
        lines = wrap_text(sd, get_font(11.5, 'regular'), sw - 44, draw)
        dy = by + 56
        for l in lines[:3]:
            draw.text((sx + 22, dy), l, font=get_font(11.5, 'regular'), fill=(51, 65, 85))
            dy += 21

def paste_framed(base_rgba, img_path, x, y, max_w, max_h, radius=10, shadow=True, border=(203, 213, 225), center_x=True, center_y=True):
    im = Image.open(img_path).convert('RGBA')
    sc = min(max_w / im.width, max_h / im.height)
    tw, th = max(1, int(round(im.width * sc))), max(1, int(round(im.height * sc)))
    res = im.resize((tw, th), Image.Resampling.LANCZOS)
    px = x + (max_w - tw) // 2 if center_x else x
    py = y + (max_h - th) // 2 if center_y else y

    if shadow:
        pad = 24
        sh = Image.new('RGBA', (tw + pad * 2, th + pad * 2), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([pad, pad + 4, pad + tw, pad + th + 4], radius=radius, fill=(15, 23, 42, 42))
        sh = sh.filter(ImageFilter.GaussianBlur(10))
        base_rgba.alpha_composite(sh, (px - pad, py - pad))

    mask = Image.new('L', (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw, th], radius=radius, fill=255)
    base_rgba.paste(res, (px, py), mask)

    if border is not None:
        d = ImageDraw.Draw(base_rgba)
        d.rounded_rectangle([px, py, px + tw, py + th], radius=radius, outline=border, width=1)
    return px, py, tw, th

# -------------------------------------------------------------
# SLIDE 01: HERO COVER
# -------------------------------------------------------------
def make_slide_01():
    base = Image.new('RGBA', (W, H), (*BG_HERO, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([860, 80, 1880, 820], fill=(0, 157, 220, 26))
    gd.ellipse([1040, 220, 1780, 780], fill=(132, 204, 22, 22))
    glow = glow.filter(ImageFilter.GaussianBlur(130))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    draw.line([(100, 52), (1820, 52)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=76, text="NEXON KOREA · PROMOTION & EVENT ARCHIVE", font=get_font(11, 'bold'), theme='blue', pad_x=12, height=28)
    meta = "Web & Offline Promotion  ·  11 Flagship Titles  ·  참여율 100%  ·  Art Direction · UI · Promotion Design"
    draw.text((1820, 76), meta, font=get_font(12, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 132), "NEXON FLAGSHIP TITLES · MULTI-GENRE CAMPAIGNS", font=get_font(12.5, 'bold'), fill=NX_BLUE)
    draw.text((100, 162), "유저의 시선과 참여를 이끌다,", font=get_font(30, 'bold'), fill=TEXT_MAIN)
    draw.text((100, 214), "PROMOTION DESIGN", font=get_font(44, 'black'), fill=NX_BLUE)

    sub1 = "무협·이능 액션·캐주얼·클래식 RPG·스포츠까지 넥슨코리아 대표 11대 게임 타이틀의"
    sub2 = "웹 운영 프로세스, 대형 업데이트 프로모션, 참여형 이벤트 및 오프라인 랩핑 아카이브입니다."
    draw.text((100, 294), sub1, font=get_font(13, 'regular'), fill=(71, 85, 105))
    draw.text((100, 320), sub2, font=get_font(13, 'semibold'), fill=(30, 41, 59))

    strengths = [
        ("01", "멀티 장르", "11대 넥슨 대표 타이틀 맞춤형 톤앤매너", "All-Genre Art Direction",
         "영웅시대·클로저스·엘소드·크아·카트·바람·테일즈위버·피파3·에버플래닛·삼국지를 품다·군주 각 IP 세계관에 최적화된 비주얼을 구축했습니다."),
        ("02", "운영 프로세스", "챕터별 메인 교체 & 5단 채널 배너 계층", "Live Ops Design System",
         "공식 포털 챕터별 비주얼 교체 구조부터 단독 랜딩·사이트 내 핫타임·인게임/메인/컨텐츠 배너까지 체계적 운영 디자인 시스템을 정립했습니다."),
        ("03", "참여형 UX", "퀴즈·퍼즐·룰렛·오락실 게이미피케이션", "Gamified Event Flows",
         "단순 정보 나열을 넘어 룰렛·틀린그림찾기·능력시험·퍼즐·오디션 등 유저가 직접 클릭하고 즐기는 인터랙티브 이벤트를 설계했습니다."),
        ("04", "온·오프 확장", "웹 랜딩·결제 UI부터 오프라인 랩핑 버스까지", "Omni-Channel Expansion",
         "대형 프로모션 랜딩, 서버 점검 카운트다운, 넥슨캐시 충전 UI, 삼국지를 품다 랩핑 버스 전개도까지 전 접점 브랜드 경험을 완성했습니다.")
    ]
    max_bw = max(draw.textlength(t, font=get_font(10, 'bold')) + 16 for _, t, _, _, _ in strengths)
    title_x = int(round(144 + max_bw + 18))

    ky = 388
    for idx, (num, tag, tko, ten, desc) in enumerate(strengths):
        rcy = ky + 14
        draw.rounded_rectangle([100, ky + 1, 134, ky + 27], radius=6, fill=(241, 245, 249), outline=(203, 213, 225), width=1)
        draw.text((117, rcy), num, font=get_font(11, 'bold'), fill=NX_BLUE, anchor='mm')
        draw_pill(draw, left_x=144, cy=rcy, text=tag, font=get_font(10, 'bold'), theme='blue' if idx % 2 == 0 else 'lime', pad_x=8, height=24)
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

    # Right Side: 4-Game Dynamic Visual Collage
    col_path = os.path.join(ASSETS_DIR, "promo_collage_hero.png")
    if os.path.exists(col_path):
        col_im = Image.open(col_path).convert('RGBA')
        tw = 840
        th = int(col_im.height * (tw / col_im.width))
        col_res = col_im.resize((tw, th), Image.Resampling.LANCZOS)
        px, py = 975, 198
        sh = Image.new('RGBA', (tw + 80, th + 80), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([40, 48, tw + 40, th + 48], radius=24, fill=(15, 23, 42, 85))
        sh = sh.filter(ImageFilter.GaussianBlur(28))
        base.paste(sh, (px - 40, py - 32), sh)
        mask = Image.new('L', (tw, th), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw, th], radius=20, fill=255)
        base.paste(col_res, (px, py), mask)

        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([px + 20, py + th + 24, px + tw - 20, py + th + 78], radius=12, fill=(255, 255, 255, 240), outline=BORDER_LIGHT, width=1)
        bw_d = draw_pill(draw, left_x=px + 38, cy=py + th + 51, text="11 FLAGSHIP TITLES", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
        draw.text((px + 38 + bw_d + 14, py + th + 51), "FIFA Online 3 · 엘소드 · 카트라이더 · 에버플래닛 · 삼국지를 품다 · 군주 외 5종", font=get_font(11, 'bold'), fill=TEXT_MAIN, anchor='lm')

    draw = ImageDraw.Draw(base)
    bar_y, bar_h = 836, 118
    draw.rounded_rectangle([100, bar_y, 1820, bar_y + bar_h], radius=16, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
    col_w = 1720 // 4
    specs = [
        ("CLIENT", "넥슨코리아 (Nexon Korea)", "국내 대표 11대 라이브 게임 타이틀 프로모션 총괄"),
        ("ARCHIVE SCOPE", "50+ 대형 업데이트 & 이벤트", "운영 웹 · 랜딩 · 참여형 이벤트 · 배너 · 랩핑 버스"),
        ("CORE CAPABILITY", "Art Direction · Promotion UI", "챕터 교체 시스템 · 커스텀 타이포 · 인터랙션 기획"),
        ("GENRE SPECTRUM", "RPG · Action · Casual · Sports", "무협·이능·캐주얼·클래식 RPG·실사 스포츠 전 장르")
    ]
    for i, (cat, vb, vd) in enumerate(specs):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, bar_y + 20), (cx, bar_y + bar_h - 20)], fill=BORDER_LIGHT, width=1)
        draw.text((cx + 28, bar_y + 20), cat, font=get_font(10.5, 'bold'), fill=NX_BLUE)
        draw.text((cx + 28, bar_y + 45), vb, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        draw.text((cx + 28, bar_y + 76), vd, font=get_font(10.5, 'regular'), fill=TEXT_SUB)

    draw_footer(draw, 1)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")

# -------------------------------------------------------------
# SLIDE 02: PROCESS 01 — LIVE WEBSITE VISUAL RENEWAL (FROM PAGE 24)
# -------------------------------------------------------------
def make_slide_02():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 2, "PROCESS 01 · LIVE WEBSITE RENEWAL",
        "운영 웹사이트 정의 | ", "챕터별 메인 비주얼 교체 & 리뉴얼 프로세스",
        "서비스 중인 공식 웹사이트 운영에 필요한 에피소드별 메인 키비주얼 교체, 컨텐츠 리뉴얼 및 UI 애니메이션 운영 체계",
        right_badge=("LIVE OPS PROCESS", "blue")
    )

    cy, ch = 215, 563
    # Left Card: Full Portal Base (Hokan)
    lx, lw = 100, 835
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 24, cy=cy + 32, text="BASE PORTAL LAYOUT", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((lx + 24 + bw_l + 12, cy + 32), "테일즈위버 공식 포털 · 혹한 메인 적용 화면", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "p24_tw_hokan_full.png"), lx + 24, cy + 58, lw - 48, ch - 82, radius=10)

    # Center Flow Arrows (x=935..985)
    draw = ImageDraw.Draw(base)
    mid_y = cy + ch // 2
    for offset, alpha_col in [(-14, (147, 197, 253)), (0, NX_BLUE), (14, NX_BLUE_DARK)]:
        ax = 960 + offset
        draw.polygon([(ax - 7, mid_y - 12), (ax + 7, mid_y), (ax - 7, mid_y + 12)], fill=alpha_col)

    # Right Card: Chapter Header Swaps (Benya + Requiem)
    rx, rw = 985, 835
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_r = draw_pill(draw, left_x=rx + 24, cy=cy + 32, text="CHAPTER KEY VISUAL SWAP", font=get_font(9.5, 'bold'), theme='lime', solid=True, pad_x=10, height=22)
    draw.text((rx + 24 + bw_r + 12, cy + 32), "챕터·에피소드 업데이트에 따른 상단 메인 비주얼 교체", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Top Sub-card: Ep.3 Benya
    s1_y, s1_h = cy + 62, 232
    draw.rounded_rectangle([rx + 24, s1_y, rx + rw - 24, s1_y + s1_h], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    bw_b1 = draw_pill(draw, left_x=rx + 40, cy=s1_y + 22, text="EPISODE 3 · 공명 Benya", font=get_font(9.5, 'bold'), theme='blue', pad_x=10, height=20)
    draw.text((rx + 40 + bw_b1 + 10, s1_y + 22), "몽환적 퍼플 톤 · 신규 캐릭터 중심 구도", font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "p24_tw_benya_hdr.png"), rx + 40, s1_y + 40, rw - 80, 178, radius=8, shadow=True)

    # Bottom Sub-card: Ch.8 Requiem
    draw = ImageDraw.Draw(base)
    s2_y, s2_h = cy + 312, 232
    draw.rounded_rectangle([rx + 24, s2_y, rx + rw - 24, s2_y + s2_h], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    bw_b2 = draw_pill(draw, left_x=rx + 40, cy=s2_y + 22, text="CHAPTER 8 · Requiem", font=get_font(9.5, 'bold'), theme='orange', pad_x=10, height=20)
    draw.text((rx + 40 + bw_b2 + 10, s2_y + 22), "운명의 진혼곡 · 서사적 노을 배경 & 타이포", font=get_font(10.5, 'medium'), fill=TEXT_SUB, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "p24_tw_requiem_hdr.png"), rx + 40, s2_y + 40, rw - 80, 178, radius=8, shadow=True)

    draw = ImageDraw.Draw(base)
    draw_bottom_highlights(draw, [
        ("01. 고정 IA & 가변 히어로 모듈", "로그인·Game Start·공지사항 등 핵심 탐색 구조는 고정 유지하고 상단 히어로 비주얼만 교체하는 모듈형 설계로 유저 혼선을 방지했습니다.", "blue"),
        ("02. 챕터 세계관 맞춤 컬러 디렉션", "혹한(빙결 블루) · Ep.3 Benya(몽환 퍼플) · Ch.8 Requiem(황금 노을) 등 에피소드 서사에 맞춘 메인 무드와 GNB 시인성을 동시에 확보했습니다.", "lime"),
        ("03. 빠른 라이브 운영 파이프라인", "정기 업데이트 주기에 맞춰 비주얼 교체·배너 리뉴얼·애니메이션 적용까지 즉시 배포 가능한 표준 가이드와 리소스 규격을 정립했습니다.", "orange")
    ])

    draw_footer(draw, 2)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")

# -------------------------------------------------------------
# SLIDE 03: PROCESS 02 — PROMOTION CHANNEL HIERARCHY (FROM PAGE 25)
# -------------------------------------------------------------
def make_slide_03():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 3, "PROCESS 02 · PROMOTION CHANNEL HIERARCHY",
        "운영 프로모션 정의 | ", "랜딩 · 사이트 내 · 인게임/메인/컨텐츠 배너 계층",
        "운영에 필요한 대형 단독 랜딩페이지부터 사이트 내 시즌 프로모션, 인게임·메인·컨텐츠 배너까지 전 채널을 아우르는 5단 설계 체계",
        right_badge=("5-TIER CHANNEL SYSTEM", "orange")
    )

    cy, ch = 215, 563
    # Col 1: Landing Promotion (x=100, w=770)
    c1x, c1w = 100, 770
    draw.rounded_rectangle([c1x, cy, c1x + c1w, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw1 = draw_pill(draw, left_x=c1x + 22, cy=cy + 30, text="01. LANDING PROMOTION", font=get_font(9.5, 'bold'), theme='orange', solid=True, pad_x=10, height=22)
    draw.text((c1x + 22 + bw1 + 10, cy + 30), "단독 이벤트 랜딩 · 선물이 땅땅땅 빵!", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "p25_cl_landing.png"), c1x + 22, cy + 56, c1w - 44, 415, radius=10)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([c1x + 22, cy + 486, c1x + c1w - 22, cy + ch - 18], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((c1x + 38, cy + 506), "대형 단독 랜딩페이지 : 강렬한 캐릭터 키비주얼 + 4단계 참여 가이드로 공식친구 전환 극대화", font=get_font(11, 'semibold'), fill=TEXT_MAIN)
    draw.text((c1x + 38, cy + 528), "외부 광고·메인 배너 유입 트래픽이 최종 도달하는 전환(Conversion) 거점 페이지", font=get_font(10.5, 'regular'), fill=TEXT_SUB)

    # Col 2: In-Site Promotion (x=894, w=320)
    c2x, c2w = 894, 320
    draw.rounded_rectangle([c2x, cy, c2x + c2w, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=c2x + 20, cy=cy + 30, text="02. IN-SITE PROMO", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((c2x + 20, cy + 56), "2015 설맞이 핫타임! (세로 스크롤)", font=get_font(11, 'bold'), fill=TEXT_MAIN)
    paste_framed(base, os.path.join(SLICED_DIR, "p25_cl_hottime.png"), c2x + 20, cy + 80, c2w - 40, ch - 98, radius=10)

    # Col 3: 3-Tier Banner System (x=1238, w=582)
    draw = ImageDraw.Draw(base)
    c3x, c3w = 1238, 582
    draw.rounded_rectangle([c3x, cy, c3x + c3w, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw3 = draw_pill(draw, left_x=c3x + 22, cy=cy + 30, text="03. MULTI-CHANNEL BANNERS", font=get_font(9.5, 'bold'), theme='lime', solid=True, pad_x=10, height=22)
    draw.text((c3x + 22 + bw3 + 10, cy + 30), "3단 접점 배너 시스템", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    banner_rows = [
        ("인게임 배너", "용의 숨결 2성 코스튬 패키지 한정 판매", "게임 클라이언트 접속 즉시 노출되는 직관적 상품·업데이트 팝업 배너", "p25_cl_ingame_banner.png", cy + 58, 178, "orange"),
        ("메인 배너", "공식 홈페이지 개편 미리보기", "포털 최상단 롤링 영역에서 주요 소식을 전달하는 고시인성 히어로 배너", "p25_cl_main_banner.png", cy + 250, 142, "blue"),
        ("컨텐츠 배너", "클로저스 CBT... 하지 않겠는가?", "게시판·사이드 영역에서 위트 있는 밈(Meme) 카피로 클릭을 유도하는 서브 배너", "p25_cl_content_banner.png", cy + 406, 138, "lime"),
    ]
    for btag, btitle, bdesc, bfn, by_r, bh_r, bth in banner_rows:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([c3x + 22, by_r, c3x + c3w - 22, by_r + bh_r], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, bfn), c3x + 34, by_r + 12, 224, bh_r - 24, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        tx = c3x + 276
        draw_pill(draw, left_x=tx, cy=by_r + 28, text=btag, font=get_font(9.5, 'bold'), theme=bth, pad_x=9, height=20)
        draw.text((tx, by_r + 48), btitle, font=get_font(11.5, 'bold'), fill=TEXT_MAIN)
        lines = wrap_text(bdesc, get_font(10.5, 'regular'), c3x + c3w - 38 - tx, draw)
        ly = by_r + 74
        for l in lines[:3]:
            draw.text((tx, ly), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ly += 18

    draw = ImageDraw.Draw(base)
    draw_bottom_highlights(draw, [
        ("01. 목적별 5단 채널 계층화", "단독 랜딩(전환) · 사이트 내(상세 보상) · 인게임/메인/컨텐츠 배너(유입)로 역할을 명확히 분리해 트래픽 퍼널 효율을 극대화했습니다.", "orange"),
        ("02. 시즌성 이벤트 즉시 대응", "2015 양의 해 설맞이 핫타임 등 명절·주말 한정 캠페인에 캐릭터 모티브 일러스트와 명확한 날짜별 보상표를 결합해 참여를 유도했습니다.", "blue"),
        ("03. 일관된 IP 브랜드 톤 유지", "서로 다른 규격과 노출 위치에서도 클로저스 특유의 경쾌한 액션 톤과 가독성 높은 타이포그래피 위계를 일관되게 적용했습니다.", "lime")
    ])

    draw_footer(draw, 3)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")

# -------------------------------------------------------------
# SLIDE 04: HERO AGE (영웅시대) — FULL-HEIGHT VERTICAL + 2-ROW DESC
# -------------------------------------------------------------
def make_slide_04():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 4, "TITLE 01 · HERO AGE (영웅시대)",
        "영웅시대 | ", "오픈기념 BIG 이벤트 레이어 아트 디렉션 & 4대 대형 캠페인",
        "동양 무협 판타지 세계관을 극대화한 메인 프로모션 패럴랙스 레이어 설계 및 용호문·레벨워프·영웅의 봄 룰렛 이벤트",
        right_badge=("MARTIAL ARTS RPG", "blue")
    )

    cy, ch = 215, 745
    # Left Full-Height Vertical Card: Episode I 용호문 (x=100..650, w=550, h=745)
    lx, lw = 100, 550
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 22, cy=cy + 30, text="EPISODE I · 용호문", font=get_font(9.5, 'bold'), theme='orange', solid=True, pad_x=10, height=22)
    draw.text((lx + 22 + bw_l + 10, cy + 30), "수묵·금박 캘리그래피 대형 캠페인", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_framed(base, os.path.join(SLICED_ALL, "hero_ep1_yongho.png"), lx + 20, cy + 56, lw - 40, ch - 148, radius=10, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([lx + 20, cy + ch - 78, lx + lw - 20, cy + ch - 18], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    lines_l = wrap_text("강렬한 수묵 붓터치와 금박 타이포그래피로 동양 무협 서사의 웅장함을 극대화한 대규모 에피소드 업데이트 랜딩입니다.", get_font(10.5, 'regular'), lw - 68, draw)
    ly = cy + ch - 66
    for l in lines_l[:2]:
        draw.text((lx + 34, ly), l, font=get_font(10.5, 'regular'), fill=(51, 65, 85))
        ly += 19

    # Right Zone (x=674..1820, w=1146): 2 Horizontal Rows with Descriptions
    rx, rw = 674, 1146
    # Row 1 (y=215..578, h=363): Main Promo & Parallax Layer
    r1h = 363
    draw.rounded_rectangle([rx, cy, rx + rw, cy + r1h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    m_im = Image.open(os.path.join(ASSETS_DIR, "02_hero_age_main.png")).convert('RGBA')
    m_crop = m_im.crop((0, 78, m_im.width, m_im.height))
    tmp_main = os.path.join(SLICED_ALL, "_tmp_hero_main.png")
    m_crop.convert('RGB').save(tmp_main, "PNG")
    paste_framed(base, tmp_main, rx + 22, cy + 20, 620, r1h - 40, radius=10, shadow=True)
    draw = ImageDraw.Draw(base)
    tx1 = rx + 664
    draw_pill(draw, left_x=tx1, cy=cy + 44, text="01. MAIN PROMOTION & PARALLAX", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((tx1, cy + 72), "오픈기념 BIG 이벤트 & 3단 레이어 합성", font=get_font(15, 'bold'), fill=TEXT_MAIN)
    d_r1 = "배경(신비로운 숲) · 광원 파티클 · 캐릭터(전경)를 3개 레이어로 분리 설계해 역동적인 깊이감을 구현했습니다.\n\n하단 3분할 슬라이더(검성회·빅3이벤트·지목문)로 주요 캠페인 탐색과 GAME START 전환 동선을 직관화했습니다."
    lines_r1 = wrap_text(d_r1, get_font(11.5, 'regular'), rx + rw - 28 - tx1, draw)
    ly = cy + 114
    for l in lines_r1[:7]:
        if l == "":
            ly += 10
            continue
        draw.text((tx1, ly), l, font=get_font(11.5, 'regular'), fill=(51, 65, 85))
        ly += 22

    # Row 2 (y=598..960, h=362): 2 Side-by-Side Campaign Cards with Descriptions
    r2y, r2h = 598, 362
    cw2 = (rw - 20) // 2
    row2_items = [
        ("02. LEVEL WARP PROJECT", "만렙해제 레벨워프 프로젝트", "메탈릭 사이버 타이포그래피와 직관적 보상 단계 UI로 고속 성장 이벤트의 기대감을 극대화했습니다.", "hero_levelwarp.png", "blue"),
        ("03. SPRING ROULETTE", "영웅의 봄 참여형 룰렛 이벤트", "화사한 봄 톤과 직접 돌려 보상을 획득하는 룰렛 보드 게이미피케이션으로 일일 접속을 유도했습니다.", "hero_spring_roulette.png", "lime"),
    ]
    for i, (ptag, ptitle, pdesc, pfn, pth) in enumerate(row2_items):
        cx2 = rx + i * (cw2 + 20)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([cx2, r2y, cx2 + cw2, r2y + r2h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_ALL, pfn), cx2 + 18, r2y + 16, cw2 - 36, 224, radius=10, shadow=True)
        draw = ImageDraw.Draw(base)
        bw_p = draw_pill(draw, left_x=cx2 + 20, cy=r2y + 266, text=ptag, font=get_font(9, 'bold'), theme=pth, pad_x=9, height=20)
        draw.text((cx2 + 20 + bw_p + 10, r2y + 266), ptitle, font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        lines2 = wrap_text(pdesc, get_font(10.5, 'regular'), cw2 - 40, draw)
        ly = r2y + 292
        for l in lines2[:2]:
            draw.text((cx2 + 20, ly), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ly += 19

    draw_footer(draw, 4)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")

# -------------------------------------------------------------
# PATTERN A HELPER: 2 HORIZONTAL ROWS WITH DESC + 2 FULL-HEIGHT VERTICALS + BANNERS
# (Used by Slides 05 클로저스, 07 크아, 08 카트라이더, 09 바람의나라, 10 테일즈위버)
# -------------------------------------------------------------
def make_vertical_2row_slide(slide_num, cat, title_dark, title_accent, subtitle, right_badge,
                             row1, row2, vert1, vert2, banners, banner_note):
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(draw, slide_num, cat, title_dark, title_accent, subtitle, right_badge=right_badge)

    cy, ch = 215, 745
    # LEFT ZONE: 2 Horizontal Rows with Descriptions (x=100..780, w=680)
    lx, lw = 100, 680
    rows = [(cy, 363, row1), (cy + 383, 362, row2)]
    for ry, rh, (rtag, rtitle, rdesc, rfn, rth) in rows:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([lx, ry, lx + lw, ry + rh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_ALL, rfn), lx + 18, ry + 16, lw - 36, 224, radius=10, shadow=True)
        draw = ImageDraw.Draw(base)
        bw = draw_pill(draw, left_x=lx + 20, cy=ry + 266, text=rtag, font=get_font(9.5, 'bold'), theme=rth, solid=True, pad_x=10, height=22)
        draw.text((lx + 20 + bw + 12, ry + 266), rtitle, font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
        lines = wrap_text(rdesc, get_font(11, 'regular'), lw - 40, draw)
        ly = ry + 292
        for l in lines[:2]:
            draw.text((lx + 20, ly), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
            ly += 20

    # CENTER ZONE: 2 Full-Height Vertical Cards (x=800..1516, h=745 — 세로로 끝까지 배치!)
    verts = [(800, 348, vert1), (1168, 348, vert2)]
    for vx, vw, (vtag, vfn, vth) in verts:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([vx, cy, vx + vw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=vx + 18, cy=cy + 28, text=vtag, font=get_font(9.5, 'bold'), theme=vth, pad_x=10, height=22)
        paste_framed(base, os.path.join(SLICED_ALL, vfn), vx + 14, cy + 52, vw - 28, ch - 68, radius=10, shadow=True)

    # RIGHT ZONE: Season Banners Stack + Note (x=1536..1820, w=284, h=745)
    draw = ImageDraw.Draw(base)
    rx, rw = 1536, 284
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 18, cy=cy + 28, text=f"SEASON BANNERS ({len(banners)})", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)

    bnr_area_top = cy + 54
    bnr_area_h = 500
    n_b = len(banners)
    slot_h = (bnr_area_h - (n_b - 1) * 14) // n_b
    for i, bfn in enumerate(banners):
        by_b = bnr_area_top + i * (slot_h + 14)
        paste_framed(base, os.path.join(SLICED_ALL, bfn), rx + 18, by_b, rw - 36, slot_h, radius=8, shadow=True)

    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([rx + 16, cy + ch - 170, rx + rw - 16, cy + ch - 18], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 28, cy=cy + ch - 146, text="BANNER & UX NOTE", font=get_font(8.5, 'bold'), theme='lime', pad_x=8, height=18)
    lines_b = wrap_text(banner_note, get_font(10.5, 'regular'), rw - 56, draw)
    ly = cy + ch - 124
    for l in lines_b[:5]:
        draw.text((rx + 28, ly), l, font=get_font(10.5, 'regular'), fill=(51, 65, 85))
        ly += 19

    draw_footer(draw, slide_num)
    base.convert('RGB').save(os.path.join(OUT_DIR, f"slide_{slide_num:02d}.png"), quality=95)
    print(f"Generated slide_{slide_num:02d}.png")

# -------------------------------------------------------------
# SLIDE 06: ELSWORD (엘소드) — 2 HORIZONTAL ROWS + 1 FULL-HEIGHT VERTICAL + 7 BANNERS
# -------------------------------------------------------------
def make_slide_06_elsword():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 6, "TITLE 03 · ELSWORD (엘소드)",
        "엘소드 | ", "전문직업 업데이트 · 대전 시즌 III & 한정 아바타 프로모션",
        "스타일리시 액션 RPG 엘소드의 핵심 업데이트(전문직업·대전 시즌 III)와 시즌 한정 아바타·황금연휴 프로모션 아카이브",
        right_badge=("ACTION RPG", "blue")
    )

    cy, ch = 215, 745
    # Left 2 Horizontal Rows with Descriptions (x=100..772, w=672)
    lx, lw = 100, 672
    rows = [
        (cy, 363, ("01. NEW JOB UPDATE", "전문직업 대규모 업데이트 메인", "네온 퍼플·스포트라이트 대비와 3종 전문직업 아이콘 셀렉터로 신규 시스템의 기대감을 극대화했습니다.", "el_wide1_job.png", "blue")),
        (cy + 383, 362, ("02. PVP SEASON III", "엘소드 대전 시즌 III 키비주얼", "화염 이펙트와 캐릭터 9인 라인업 구도를 결합해 대규모 PVP 시즌 개막의 긴장감과 액션을 전달했습니다.", "el_wide2_pvp.png", "orange")),
    ]
    for ry, rh, (rtag, rtitle, rdesc, rfn, rth) in rows:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([lx, ry, lx + lw, ry + rh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_ALL, rfn), lx + 18, ry + 16, lw - 36, 224, radius=10, shadow=True)
        draw = ImageDraw.Draw(base)
        bw = draw_pill(draw, left_x=lx + 20, cy=ry + 266, text=rtag, font=get_font(9.5, 'bold'), theme=rth, solid=True, pad_x=10, height=22)
        draw.text((lx + 20 + bw + 12, ry + 266), rtitle, font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
        lines = wrap_text(rdesc, get_font(11, 'regular'), lw - 40, draw)
        ly = ry + 292
        for l in lines[:2]:
            draw.text((lx + 20, ly), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
            ly += 20

    # Center Full-Height Vertical (x=792..1168, w=376, h=745)
    draw = ImageDraw.Draw(base)
    vx, vw = 792, 376
    draw.rounded_rectangle([vx, cy, vx + vw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=vx + 18, cy=cy + 28, text="대전 시즌 III · 풀 랜딩", font=get_font(9.5, 'bold'), theme='orange', pad_x=10, height=22)
    paste_framed(base, os.path.join(SLICED_ALL, "el_vert_pvp.png"), vx + 16, cy + 52, vw - 32, ch - 68, radius=10, shadow=True)

    # Right Zone: 7 Avatar & Event Banners (x=1188..1820, w=632, h=745)
    draw = ImageDraw.Draw(base)
    rx, rw = 1188, 632
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_r = draw_pill(draw, left_x=rx + 22, cy=cy + 28, text="LIMITED AVATAR & EVENT BANNERS (7)", font=get_font(9.5, 'bold'), theme='lime', solid=True, pad_x=10, height=22)
    draw.text((rx + 22 + bw_r + 10, cy + 28), "한정 아바타 · 시즌 이벤트 배너", font=get_font(11, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Left sub-col: 3 Square Avatar Banners (x=rx+22, w=280)
    for i, av_fn in enumerate(["el_av1.png", "el_av2.png", "el_av3.png"]):
        paste_framed(base, os.path.join(SLICED_ALL, av_fn), rx + 22, cy + 56 + i * 174, 280, 160, radius=10, shadow=True)
    # Right sub-col: 4 Wide Banners (x=rx+322, w=288)
    for i, b_fn in enumerate(["el_bnr1.png", "el_bnr2.png", "el_bnr3.png", "el_bnr4.png"]):
        paste_framed(base, os.path.join(SLICED_ALL, b_fn), rx + 322, cy + 56 + i * 130, 288, 114, radius=8, shadow=True)

    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([rx + 22, cy + ch - 144, rx + rw - 22, cy + ch - 18], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 36, cy=cy + ch - 118, text="03. AVATAR & SEASON CAMPAIGN STRATEGY", font=get_font(9, 'bold'), theme='blue', pad_x=9, height=20)
    d_el = "빨간두건·그레이스 페어리·테디베어 등 한정 아바타 컨셉에 맞춘 라운드 프레임과 대천사 라미엘·황금연휴 최대 50% 할인 등 고전환 이벤트 배너 세트를 통합 제작했습니다."
    lines_el = wrap_text(d_el, get_font(11, 'regular'), rw - 72, draw)
    ly = cy + ch - 92
    for l in lines_el[:3]:
        draw.text((rx + 36, ly), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
        ly += 20

    draw_footer(draw, 6)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_06.png"), quality=95)
    print("Generated slide_06.png")

# -------------------------------------------------------------
# SLIDE 11: FIFA ONLINE 3 (피파온라인3) — 2 HORIZONTAL ROWS + FULL-HEIGHT CASH UI
# -------------------------------------------------------------
def make_slide_11_fifa3():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 11, "TITLE 08 · EA SPORTS FIFA ONLINE 3",
        "피파온라인3 | ", "스타디움 키비주얼 · GP 경품 · 점검 카운트다운 & 결제 UI",
        "실사 스포츠 게임 피파온라인3의 역동적인 스타디움 공간감과 메인 개편·서비스 점검·넥슨캐시 충전 UX 아카이브",
        right_badge=("REALISTIC SPORTS", "lime")
    )

    cy, ch = 215, 745
    # Left 2 Horizontal Rows with Descriptions (x=100..776, w=676)
    lx, lw = 100, 676
    rows = [
        (cy, 363, ("01. GP REWARD EVENT", "GP 경품 교환 스타디움 이벤트", "잔디 구장과 3D 스포트라이트 포디움 연출로 실제 경품의 가치를 높이고 직관적 교환 동선을 설계했습니다.", "ff_wide1_gp.png", "lime")),
        (cy + 383, 362, ("02. OFFICIAL PORTAL", "메시·박지성 키비주얼 공식 포털 개편", "깔끔한 화이트·블루 포털 그리드 위에 스타 선수 키비주얼과 경기·커뮤니티 퀵메뉴를 직관적으로 배치했습니다.", "ff_wide2_maint.png", "blue")),
    ]
    for ry, rh, (rtag, rtitle, rdesc, rfn, rth) in rows:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([lx, ry, lx + lw, ry + rh], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_ALL, rfn), lx + 18, ry + 16, lw - 36, 224, radius=10, shadow=True)
        draw = ImageDraw.Draw(base)
        bw = draw_pill(draw, left_x=lx + 20, cy=ry + 266, text=rtag, font=get_font(9.5, 'bold'), theme=rth, solid=True, pad_x=10, height=22)
        draw.text((lx + 20 + bw + 12, ry + 266), rtitle, font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
        lines = wrap_text(rdesc, get_font(11, 'regular'), lw - 40, draw)
        ly = ry + 292
        for l in lines[:2]:
            draw.text((lx + 20, ly), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
            ly += 20

    # Center 2 Horizontal Rows: Main Portal + 2 Vertical Events (x=796..1464, w=668)
    mx, mw = 796, 668
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([mx, cy, mx + mw, cy + 363], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    paste_framed(base, os.path.join(SLICED_ALL, "ff_portal_main.png"), mx + 18, cy + 16, mw - 36, 224, radius=10, shadow=True)
    draw = ImageDraw.Draw(base)
    bw_m = draw_pill(draw, left_x=mx + 20, cy=cy + 266, text="03. MAINTENANCE UX", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((mx + 20 + bw_m + 12, cy + 266), "서비스 점검 플립 카운트다운", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
    lines_m = wrap_text("플립 시계 모티브의 실시간 점검 카운트다운과 명료한 안내 카드로 유저의 대기 피로도를 낮췄습니다.", get_font(11, 'regular'), mw - 40, draw)
    ly = cy + 292
    for l in lines_m[:2]:
        draw.text((mx + 20, ly), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
        ly += 20

    # Center Row 2: 2 Side-by-Side Event Pages (y=598..960, h=362)
    r2y, r2h = cy + 383, 362
    cw_sub = (mw - 18) // 2
    for i, (etag, efn, eth) in enumerate([("열심히 일한 당신 51%", "ff_vert1_51.png", "orange"), ("주말 아이템예보", "ff_vert2_forecast.png", "lime")]):
        ex = mx + i * (cw_sub + 18)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([ex, r2y, ex + cw_sub, r2y + r2h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=ex + 16, cy=r2y + 26, text=etag, font=get_font(9, 'bold'), theme=eth, pad_x=9, height=20)
        paste_framed(base, os.path.join(SLICED_ALL, efn), ex + 14, r2y + 46, cw_sub - 28, r2h - 60, radius=8, shadow=True)

    # Right Full-Height Vertical Card: Nexon Cash System UI Popups (x=1484..1820, w=336, h=745)
    draw = ImageDraw.Draw(base)
    rx, rw = 1484, 336
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 18, cy=cy + 28, text="04. NEXON CASH PAYMENT UI", font=get_font(9, 'bold'), theme='dark', solid=True, pad_x=10, height=22)
    paste_framed(base, os.path.join(SLICED_ALL, "ff_cash_popups.png"), rx + 18, cy + 54, rw - 36, 534, radius=10, shadow=True)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([rx + 16, cy + ch - 142, rx + rw - 16, cy + ch - 18], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((rx + 28, cy + ch - 124), "충전 완료 & 조르기 팝업 UX", font=get_font(11, 'bold'), fill=TEXT_MAIN)
    lines_c = wrap_text("다크 신뢰감 톤의 결제 완료·조르기 확인 UI를 정교하게 설계해 결제 흐름의 명확성과 안심감을 높였습니다.", get_font(10.5, 'regular'), rw - 56, draw)
    ly = cy + ch - 96
    for l in lines_c[:3]:
        draw.text((rx + 28, ly), l, font=get_font(10.5, 'regular'), fill=(51, 65, 85))
        ly += 19

    draw_footer(draw, 11)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_11.png"), quality=95)
    print("Generated slide_11.png")

# -------------------------------------------------------------
# SLIDE 12: TITLE 09 — EVERPLANET (에버플래닛) (SLICED FROM PAGE 39)
# -------------------------------------------------------------
def make_slide_12():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 12, "TITLE 09 · EVERPLANET (에버플래닛)",
        "에버플래닛 | ", "4대 시즌 대형 이벤트 & 크로스 프로모션 배너",
        "아기자기한 행성 세계관과 캐릭터 매력을 살린 현상금 사냥·발렌타인·신규 캐릭터 타니·장미의 여왕 킴로즈 프로모션 아카이브",
        right_badge=("CASUAL MMORPG", "orange")
    )

    cy, ch = 215, 563
    # Left Showcase Card: 4 Vertical Promo Pages (x=100, w=1340)
    lx, lw = 100, 1340
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 24, cy=cy + 30, text="4 VERTICAL EVENT LANDING PAGES", font=get_font(9.5, 'bold'), theme='orange', solid=True, pad_x=10, height=22)
    draw.text((lx + 24 + bw_l + 12, cy + 30), "테마별 톤앤매너 변주 (현상수배 · 초콜릿 · 할로윈 · 로즈)", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    promos = [
        ("01. 몬스터! 넌 내꺼야!", "p39_ep_monster.png", "orange"),
        ("02. 발렌타인데이 이벤트", "p39_ep_valentine.png", "orange"),
        ("03. 타니 등장 기념", "p39_ep_tani.png", "blue"),
        ("04. 장미의 여왕 킴로즈", "p39_ep_kimrose.png", "lime"),
    ]
    col_gap = 20
    card_w = (lw - 48 - col_gap * 3) // 4
    for i, (ptitle, pfn, pth) in enumerate(promos):
        px = lx + 24 + i * (card_w + col_gap)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([px, cy + 54, px + card_w, cy + ch - 18], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, pfn), px + 10, cy + 64, card_w - 20, ch - 122, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((px + card_w // 2, cy + ch - 34), ptitle, font=get_font(10.5, 'bold'), fill=TEXT_MAIN, anchor='mm')

    # Right Card: 3 Stacked Season Banners (x=1464, w=356)
    draw = ImageDraw.Draw(base)
    rx, rw = 1464, 356
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 22, cy=cy + 30, text="SEASON BANNERS (3)", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)

    banners = [
        ("크리스마스 & 해피 뉴이어", "연말·새해 시즌 프로모션 배너", "p39_ep_bnr_xmas.png"),
        ("별주부전 랜덤게임!", "미니게임 참여 유도 이벤트 배너", "p39_ep_bnr_random.png"),
        ("무제한 투기장 등장이벤트", "신규 PVP 컨텐츠 오픈 배너", "p39_ep_bnr_arena.png"),
    ]
    for i, (bt, bd, bfn) in enumerate(banners):
        by_b = cy + 60 + i * 164
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([rx + 20, by_b, rx + rw - 20, by_b + 148], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, bfn), rx + 32, by_b + 12, rw - 64, 88, radius=8, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((rx + 32, by_b + 108), bt, font=get_font(11, 'bold'), fill=TEXT_MAIN)
        draw.text((rx + 32, by_b + 127), bd, font=get_font(9.5, 'regular'), fill=TEXT_SUB)

    draw = ImageDraw.Draw(base)
    draw_bottom_highlights(draw, [
        ("01. 세계관 특화 테마 일러스트", "현상수배 전단지(몬스터 사냥), 초콜릿 하트(발렌타인), 보랏빛 마법(타니), 로맨틱 플로럴(킴로즈) 등 이벤트별 고유 무드를 구축했습니다.", "orange"),
        ("02. 친근한 정보 위계 & 보상 UI", "저연령·캐주얼 유저층도 쉽게 이해할 수 있도록 01/02 단계 넘버링과 깔끔한 라운드 박스 안에 미션 및 아이템 보상을 구조화했습니다.", "blue"),
        ("03. 시즌·컨텐츠 연계 배너 세트", "크리스마스·랜덤게임·무제한 투기장 등 시의성 높은 3종 배너에 캐릭터 표정과 발랄한 타이틀 로고를 배치해 클릭률을 높였습니다.", "lime")
    ])

    draw_footer(draw, 12)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_12.png"), quality=95)
    print("Generated slide_12.png")

# -------------------------------------------------------------
# SLIDE 13: TITLE 10 — THREE KINGDOMS (삼국지를 품다) (SLICED FROM PAGE 40)
# -------------------------------------------------------------
def make_slide_13():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 13, "TITLE 10 · THREE KINGDOMS (삼국지를 품다)",
        "삼국지를 품다 | ", "멀티플랫폼 스크롤 웹 & 오프라인 랩핑 버스",
        "최초의 멀티플랫폼 3D MMORPG '삼국지를 품다'의 인터랙티브 스크롤 랜딩 웹과 실물 오프라인 랩핑 버스 4면 전개도 디자인",
        right_badge=("ONLINE + OFFLINE", "blue")
    )

    cy, ch = 215, 563
    # Left Card: Interactive Scroll Web (x=100, w=848)
    lx, lw = 100, 848
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 24, cy=cy + 30, text="ONLINE · INTERACTIVE SCROLL WEB", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((lx + 24 + bw_l + 12, cy + 30), "멀티플랫폼 3D MMORPG 공식 티저 & 스크롤 랜딩", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "p40_samgukji_web.png"), lx + 24, cy + 56, lw - 48, ch - 78, radius=10)

    # Right Card: Offline Wrapping Bus (x=972, w=848)
    draw = ImageDraw.Draw(base)
    rx, rw = 972, 848
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_r = draw_pill(draw, left_x=rx + 24, cy=cy + 30, text="OFFLINE · WRAPPING BUS GRAPHIC", font=get_font(9.5, 'bold'), theme='orange', solid=True, pad_x=10, height=22)
    draw.text((rx + 24 + bw_r + 12, cy + 30), "실물 옥외 광고 랩핑 버스 4면 전개도 (측면·전/후면·루프)", font=get_font(12, 'bold'), fill=TEXT_MAIN, anchor='lm')
    paste_framed(base, os.path.join(SLICED_DIR, "p40_samgukji_bus.png"), rx + 24, cy + 56, rw - 48, ch - 78, radius=10, border=(226, 232, 240))

    draw = ImageDraw.Draw(base)
    draw_bottom_highlights(draw, [
        ("01. 멀티플랫폼 비주얼 스토리텔링", "태블릿·스마트폰 위로 장수 일러스트가 입체적으로 돌출되는 구도와 스크롤 타임라인 UI로 크로스플랫폼 핵심 가치를 직관화했습니다.", "blue"),
        ("02. 동양 수묵 캘리그래피 브랜딩", "여백의 미를 살린 미색 배경과 수묵 브러시, 붉은 낙관 포인트를 조화시켜 기존 RPG 웹과 차별화된 품격 있는 비주얼을 완성했습니다.", "lime"),
        ("03. 오프라인 랩핑 버스 통합 확장", "웹 프로모션의 핵심 캐릭터와 BI를 실측 치수(2400·2900·4500mm) 기반 랩핑 버스 4면 전개도로 확장해 온·오프라인 통합 캠페인을 완수했습니다.", "orange")
    ])

    draw_footer(draw, 13)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_13.png"), quality=95)
    print("Generated slide_13.png")

# -------------------------------------------------------------
# SLIDE 14: TITLE 11 — GOONZU (군주) (SLICED FROM PAGE 41)
# -------------------------------------------------------------
def make_slide_14():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 14, "TITLE 11 · GOONZU (군주)",
        "군주 온라인 | ", "슈퍼스타 G · 소환영웅 파병 · 수호정령 & 고백대작전",
        "대한민국 대표 정치·경제 MMORPG '군주'의 유저 참여형 오디션, 신규 수호정령 론칭 및 시즌 프로모션 5종 아카이브",
        right_badge=("CLASSIC MMORPG", "lime")
    )

    cy, ch = 215, 563
    # Left Card: 3 Stacked Wide Campaigns (x=100, w=680)
    lx, lw = 100, 680
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 22, cy=cy + 28, text="3 MAJOR EVENT BANNERS", font=get_font(9.5, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((lx + 22 + bw_l + 10, cy + 28), "유저 참여 & 레벨업 캠페인", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    left_items = [
        ("슈퍼스타 G (멘토·멘티 오디션)", "p41_gz_superstar.png", cy + 52, 168),
        ("소환영웅 파병 (동양화 캘리그래피)", "p41_gz_dispatch.png", cy + 230, 160),
        ("무한레벨 UP (달성의증표)", "p41_gz_levelup.png", cy + 400, 146),
    ]
    for ltitle, lfn, ly, lh in left_items:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([lx + 20, ly, lx + lw - 20, ly + lh], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, lfn), lx + 30, ly + 8, lw - 60, lh - 34, radius=6, shadow=True)
        draw = ImageDraw.Draw(base)
        draw.text((lx + lw // 2, ly + lh - 13), ltitle, font=get_font(9.5, 'bold'), fill=TEXT_SUB, anchor='mm')

    # Center Card: Guardian Spirit Eagle (x=804, w=496)
    draw = ImageDraw.Draw(base)
    cx_m, cw_m = 804, 496
    draw.rounded_rectangle([cx_m, cy, cx_m + cw_m, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=cx_m + 22, cy=cy + 28, text="NEW GUARDIAN LAUNCH", font=get_font(9.5, 'bold'), theme='lime', solid=True, pad_x=10, height=22)
    draw.text((cx_m + 22, cy + 54), "수호정령 흰머리 독수리의 비상 (2012.05.17)", font=get_font(11.5, 'bold'), fill=TEXT_MAIN)
    paste_framed(base, os.path.join(SLICED_DIR, "p41_gz_eagle.png"), cx_m + 22, cy + 82, cw_m - 44, 456, radius=10)

    # Right Card: Valentine & White Day (x=1324, w=496)
    draw = ImageDraw.Draw(base)
    rx, rw = 1324, 496
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 22, cy=cy + 28, text="SEASONAL ROMANCE CAMPAIGN", font=get_font(9.5, 'bold'), theme='orange', solid=True, pad_x=10, height=22)
    draw.text((rx + 22, cy + 54), "발렌타인 & 화이트데이 고백대작전!", font=get_font(11.5, 'bold'), fill=TEXT_MAIN)
    paste_framed(base, os.path.join(SLICED_DIR, "p41_gz_confess.png"), rx + 22, cy + 82, rw - 44, 456, radius=10)

    draw = ImageDraw.Draw(base)
    draw_bottom_highlights(draw, [
        ("01. 트렌드 패러디 & 동양화 변주", "방송 오디션 포맷을 패러디한 '슈퍼스타 G', 전통 수묵·붉은 붓글씨의 '소환영웅 파병', 강렬한 골드 타이포의 '무한레벨 UP'으로 시선을 집중시켰습니다.", "blue"),
        ("02. 신규 수호정령 임팩트 키비주얼", "푸른 창공과 태양 역광 속에 날아오르는 흰머리 독수리 일러스트와 묵직한 블루 타이포그래피로 신규 수호정령 출시의 기대감을 극대화했습니다.", "lime"),
        ("03. 제휴·시즌 로맨틱 프로모션", "발렌타인·화이트데이 시즌에 맞춰 하트 초콜릿 박스 실사 그래픽과 2단계 고백 미션 카드를 조화시켜 높은 여성·커플 유저 참여를 이끌었습니다.", "orange")
    ])

    draw_footer(draw, 14)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_14.png"), quality=95)
    print("Generated slide_14.png")

# -------------------------------------------------------------
# SLIDE 15: OUTCOMES & STAR RETROSPECTIVE
# -------------------------------------------------------------
def make_slide_15():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 15, "OUTCOMES & RETROSPECTIVE",
        "Outcomes & STAR | ", "넥슨 11대 대표 IP 온·오프라인 프로모션 아카이브 성과 및 회고",
        "운영 웹·배너 프로세스부터 11개 핵심 게임 타이틀과 오프라인 랩핑 버스까지 아우른 프로모션 아트 디렉션 전략과 STAR 회고",
        right_badge=("ARCHIVE SUMMARY", "blue")
    )

    # TIER 1: 4-GENRE ART DIRECTION MATRIX (y=215..475)
    t1_y, t1_h = 215, 260
    gw = 412
    genres = [
        ("ACTION & MARTIAL RPG", "영웅시대 · 클로저스 · 엘소드", "blue",
         "패럴랙스 레이어 합성, 강렬한 화염·네온 이펙트, 5단 채널 배너 계층화로 신규 업데이트 몰입감과 전환율 극대화"),
        ("CASUAL & ARCADE", "크아 · 카트라이더 · 에버플래닛", "lime",
         "오락실 캐비닛·칠판 능력시험·퍼즐·현상수배 등 위트 있는 게이미피케이션 인터랙션으로 폭넓은 유저 참여 유도"),
        ("CLASSIC & CROSS-PLATFORM", "바람 · 테일즈위버 · 삼국지를 품다 · 군주", "orange",
         "챕터별 메인 교체 시스템, 수묵·서사적 일러스트, 오프라인 랩핑 버스까지 온·오프라인 통합 브랜딩 구현"),
        ("REALISTIC SPORTS", "EA SPORTS FIFA ONLINE 3", "dark",
         "스타디움 3D 공간감, 실시간 점검 카운트다운, 직관적 GP 경품·넥슨캐시 충전 UX로 신뢰감과 기대감 동시 확보")
    ]
    for idx, (gb, gt, gth, gd) in enumerate(genres):
        gx = 100 + idx * (gw + 24)
        draw.rounded_rectangle([gx, t1_y, gx + gw, t1_y + t1_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=gx + 24, cy=t1_y + 34, text=gb, font=get_font(9.5, 'bold'), theme=gth, solid=(idx == 0), pad_x=10, height=22)
        draw.text((gx + 24, t1_y + 66), gt, font=get_font(14, 'bold'), fill=TEXT_MAIN)
        draw.line([(gx + 24, t1_y + 100), (gx + gw - 24, t1_y + 100)], fill=BORDER_LIGHT, width=1)
        lines = wrap_text(gd, get_font(11.5, 'regular'), gw - 48, draw)
        dy = t1_y + 118
        for l in lines[:5]:
            draw.text((gx + 24, dy), l, font=get_font(11.5, 'regular'), fill=TEXT_SUB)
            dy += 22

    # TIER 2: 4 QUANTITATIVE KPI CARDS (y=495..620)
    t2_y, t2_h, mw = 495, 125, 412
    kpis = [
        ("FLAGSHIP IP", "11 Titles", "넥슨코리아 대표 11대 게임", "무협·이능·캐주얼·클래식 RPG·스포츠 전 장르", "blue"),
        ("DELIVERABLES", "50+ Live", "대형 업데이트 & 이벤트 완수", "운영 웹 · 랜딩 · 참여형 이벤트 · 배너 · 랩핑 버스", "lime"),
        ("CONTRIBUTION", "100%", "아트 디렉션 & 디자인 전담", "운영 프로세스 정립부터 키비주얼·UI 마무리 총괄", "blue"),
        ("OMNI-CHANNEL", "Web + OOH", "온·오프라인 통합 캠페인", "인게임/메인/컨텐츠 배너 · 랩핑 버스 4면 전개도", "orange")
    ]
    for idx, (kb, kv, kt, kd, kth) in enumerate(kpis):
        mx = 100 + idx * (mw + 24)
        draw.rounded_rectangle([mx, t2_y, mx + mw, t2_y + t2_h], radius=14, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=mx + 22, cy=t2_y + 24, text=kb, font=get_font(9, 'bold'), theme=kth, pad_x=8, height=18)
        vc = NX_BLUE if kth == 'blue' else (NX_LIME_DARK if kth == 'lime' else NX_ORANGE)
        draw.text((mx + 22, t2_y + 42), kv, font=get_font(26, 'black'), fill=vc)
        draw.text((mx + 22, t2_y + 82), kt, font=get_font(12, 'bold'), fill=TEXT_MAIN)
        draw.text((mx + 22, t2_y + 102), kd, font=get_font(10, 'regular'), fill=TEXT_SUB)

    # TIER 3: STAR RETROSPECTIVE (y=640..960)
    sy, sw, sh = 640, 1720, 320
    draw.rounded_rectangle([100, sy, 100 + sw, sy + sh], radius=16, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    bw_s = draw_pill(draw, left_x=126, cy=sy + 32, text="SENIOR ART DIRECTION RETROSPECTIVE (STAR)", font=get_font(10, 'bold'), theme='blue', solid=True, pad_x=12, height=24)
    draw.text((126 + bw_s + 16, sy + 32), "장르별 브랜드 톤앤매너와 온·오프라인 프로모션 시스템을 결합한 넥슨 아카이브 회고", font=get_font(15, 'bold'), fill=TEXT_MAIN, anchor='lm')

    stars = [
        ("S · Situation (상황)", "넥슨코리아의 다양한 라이브 게임(RPG·캐주얼·스포츠)들은 매 시즌 대규모 업데이트와 이벤트마다 유저의 시선을 즉각 사로잡고 실제 게임 접속과 참여로 이어지는 차별화된 비주얼이 필요했습니다."),
        ("T · Task (과제)", "빠른 라이브 서비스 일정 속에서도 각 게임 IP 고유의 세계관을 해치지 않으면서, 공식 웹사이트 챕터 교체부터 랜딩·배너·오프라인 매체까지 일관된 프로모션 UX/UI를 구축해야 했습니다."),
        ("A · Action (실행)", "챕터별 모듈형 메인 교체와 5단 채널 배너 계층을 정립하고, 장르별 키비주얼(레이어 합성·커스텀 타이포)과 게이미피케이션 UI, 오프라인 랩핑 버스까지 통합 아트 디렉션을 수행했습니다."),
        ("R · Result (성과)", "영웅시대·클로저스·피파3·에버플래닛·삼국지를 품다·군주 등 11대 핵심 타이틀의 50건 이상 대형 캠페인을 성공적으로 론칭하며 멀티 장르 프로모션 디자인 역량을 입증했습니다.")
    ]
    sc_w = (sw - 52 - 60) // 4
    for idx, (st, sdesc) in enumerate(stars):
        sx = 126 + idx * (sc_w + 20)
        draw.rounded_rectangle([sx, sy + 66, sx + sc_w, sy + sh - 22], radius=12, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=sx + 18, cy=sy + 92, text=st, font=get_font(10, 'bold'), theme='blue' if idx in [0, 3] else 'lime', pad_x=10, height=22)
        lines = wrap_text(sdesc, get_font(11, 'regular'), sc_w - 36, draw)
        ly = sy + 120
        for l in lines:
            draw.text((sx + 18, ly), l, font=get_font(11, 'regular'), fill=TEXT_SUB)
            ly += 21

    draw_footer(draw, 15)
    img.save(os.path.join(OUT_DIR, "slide_15.png"), quality=95)
    print("Generated slide_15.png")

if __name__ == '__main__':
    make_slide_01()
    make_slide_02()
    make_slide_03()
    make_slide_04()
    make_vertical_2row_slide(
        5, "TITLE 02 · CLOSERS (클로저스)", "클로저스 | ", "CBT 론칭 · 넥슨플레이 공식친구 · 신규 던전 프로모션",
        "이능 액션 RPG '클로저스'의 론칭 CBT 테스터 모집부터 라이브 업데이트 훈련 프로그램, 코믹스·설맞이 배너까지 통합 제작했습니다.",
        ("PSYCHIC ACTION", "orange"),
        ("01. NEXON PLAY", "선물이 땅땅땅 빵! 공식친구", "강렬한 화염과 캐릭터 일러스트, 4단계 참여 보드로 넥슨플레이 공식친구 전환율을 극대화했습니다.", "cl_wide1_gift.png", "orange"),
        ("02. CBT LAUNCH", "클로저스 CBT 테스터 모집", "육각형 헥사곤 UI와 역동적인 팀 키비주얼을 결합해 첫 비공개 테스트 신청 동선을 명료화했습니다.", "cl_wide2_cbt.png", "blue"),
        ("신규 던전 훈련 프로그램", "cl_vert1_train.png", "blue"),
        ("공식 코믹스 · 위상한 밥상", "cl_vert2_bapsang.png", "lime"),
        ["cl_bnr1.png", "cl_bnr2.png", "cl_bnr3.png", "cl_bnr4.png"],
        "설맞이 핫타임·아이디 철통보안 등 시의성 높은 크로스 배너 4종과 세로형 미션 테이블을 일관되게 구축했습니다."
    )
    make_slide_06_elsword()
    make_vertical_2row_slide(
        7, "TITLE 04 · CRAZY ARCADE (크레이지아케이드)", "크레이지아케이드 | ", "12주년 오락실 전야제 · 능력시험 & 주말할인 이벤트",
        "전 국민 캐주얼 게임 크레이지아케이드의 유쾌한 감성을 살린 오락실 캐비닛·칠판 퀴즈·할인 프로모션 아카이브",
        ("CASUAL ARCADE", "lime"),
        ("01. 12TH ARCADE", "크아 12주년 오락실 전야제", "레트로 아케이드 게임기 프레임 안에 이벤트 메뉴를 배치해 축제 분위기와 직관적 탐색을 구현했습니다.", "ca_wide1_12th_a.png", "blue"),
        ("02. MINI-GAME", "12주년 틀린그림찾기 체험", "단순 공지를 넘어 유저가 화면에서 직접 틀린그림을 찾으며 머무는 인터랙티브 체험형 UI를 완성했습니다.", "ca_wide2_12th_b.png", "orange"),
        ("완전 쉬운 크아 능력시험", "ca_vert1_exam.png", "lime"),
        ("모두의 주말할인 50%", "ca_vert2_sale.png", "orange"),
        ["ca_bnr1.png", "ca_bnr2.png", "ca_bnr3.png", "ca_bnr4.png"],
        "칠판·OMR 모티브 퀴즈와 50% 빅 타이포 세로 랜딩, CP캡틴배찌 등 캐릭터 중심 배너 4종으로 클릭률을 극대화했습니다."
    )
    make_vertical_2row_slide(
        8, "TITLE 05 · KARTRIDER (카트라이더)", "카트라이더 | ", "여름 퍼즐 · 팬더 레인저 · 티끌모아 카트라이더 캠페인",
        "스피드와 밝은 에너지가 돋보이는 카트라이더의 계절별 대형 이벤트(퀴즈·여름 퍼즐·팬더 레인저·GM 소통) 아카이브",
        ("RACING CASUAL", "blue"),
        ("01. SUMMER QUIZ", "QUIZ 풀고 아이스크림 받아가실게요", "청량한 비치·아이스크림 톤과 직관적인 퀴즈 보드로 여름 시즌 10~20대 유저의 즉각적 참여를 이끌었습니다.", "kt_wide1_quiz.png", "blue"),
        ("02. PUZZLE TRACKER", "2013 여름 퍼즐 완성 이벤트", "4단계 퍼즐 조각 트래커와 단계별 보상 안내를 결합해 일일 출석 및 연속 플레이 동기를 부여했습니다.", "kt_wide2_puzzle.png", "orange"),
        ("팬더 레인저 출동!", "kt_vert1_panda.png", "orange"),
        ("티끌모아 카트라이더", "kt_vert2_tikkeul.png", "lime"),
        ["kt_bnr1.png", "kt_bnr2.png", "kt_bnr3.png"],
        "히어로 네온 엠블럼과 다오·배찌 중심 세로 랜딩, 2014 최고의 리뷰·넥슨플레이 공식친구 배너 3종을 통합 제작했습니다."
    )
    make_vertical_2row_slide(
        9, "TITLE 06 · KINGDOM OF THE WINDS (바람의나라)", "바람의나라 | ", "서버통합 · 영웅의힘 업데이트 & 개천절 대격돌 이벤트",
        "대한민국 최장수 클래식 MMORPG 바람의나라의 전통적 정체성을 붓글씨 캘리그래피와 강렬한 대비로 재해석한 아카이브",
        ("CLASSIC MMORPG", "orange"),
        ("01. SERVER MERGE", "바람의나라 대규모 서버통합", "황금 용 일러스트와 전통 문양 패턴을 조화시켜 서버통합의 웅장함과 안정적인 안내 위계를 담아냈습니다.", "br_wide1_merge.png", "orange"),
        ("02. CHALLENGE", "도전한방 신규 이벤트 메인", "강렬한 붓글씨 타이틀과 명쾌한 단계별 혜택 카드로 복귀·신규 유저 모두의 참여 장벽을 낮췄습니다.", "br_wide2_onehit.png", "blue"),
        ("영웅의힘 대규모 업데이트", "br_vert1_hero.png", "orange"),
        ("개천절 대격돌 (호랑이 vs 곰)", "br_vert2_clash.png", "blue"),
        ["br_bnr1.png", "br_bnr2.png", "br_bnr3.png"],
        "바위 균열 텍스처와 양진영 대결 구도 세로 랜딩, 문파부문주·강시대소동·눈싸움 캘리그래피 배너 3종을 제작했습니다."
    )
    make_vertical_2row_slide(
        10, "TITLE 07 · TALESWEAVER (테일즈위버)", "테일즈위버 | ", "혹한 · Ep.3 Benya & 10주년 감성 프로모션",
        "서정적 일러스트와 깊은 스토리가 강점인 테일즈위버의 메인 개편, 에피소드 업데이트 및 10주년 감성 이벤트 아카이브",
        ("STORY RPG", "blue"),
        ("01. WINTER MAIN", "혹한 공식 포털 메인 개편", "겨울 빙결 이펙트와 선명한 캐릭터 키비주얼로 에피소드 몰입감을 높이면서 로그인·Game Start 동선을 유지했습니다.", "tw_wide1_hokan.png", "blue"),
        ("02. EP.3 BENYA", "Episode 3 공명 Benya 메인", "몽환적 퍼플 톤의 신규 챕터 히어로와 불법 프로그램 방지 클린 캠페인 배너를 조화롭게 배치했습니다.", "tw_wide2_benya.png", "lime"),
        ("앤의 화분 감성 이벤트", "tw_vert1_anne.png", "lime"),
        ("10주년 새로운 시작 event", "tw_vert2_10th.png", "orange"),
        ["tw_bnr1.png", "tw_bnr2.png", "tw_bnr3.png"],
        "파스텔 수채화 톤과 도트 아이콘·보상 테이블을 결합한 세로 랜딩 2종과 커뮤니티 소통 배너 3종을 일관되게 디자인했습니다."
    )
    make_slide_11_fifa3()
    make_slide_12()
    make_slide_13()
    make_slide_14()
    make_slide_15()

    pdf_path = os.path.join(BASE_DIR, "Nexon_Promotion_Design_Archive_Portfolio.pdf")
    slides = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert('RGB') for i in range(1, TOTAL_SLIDES + 1)]
    slides[0].save(pdf_path, save_all=True, append_images=slides[1:], resolution=100.0)
    print(f"Successfully compiled {len(slides)} slides -> {pdf_path}")
