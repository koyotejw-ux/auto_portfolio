import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\nexon_closers"
ASSETS_DIR = os.path.join(BASE_DIR, "assets")
SLICED_DIR = os.path.join(ASSETS_DIR, "sliced")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# NEXON CLOSERS Brand Palette (Cyber Gold + Cyan + Blaze Orange + Obsidian)
CL_GOLD = (245, 158, 11)       # #F59E0B Accessible Gold Accent
CL_GOLD_BRIGHT = (255, 196, 0) # #FFC400 Signature Closers Yellow
CL_GOLD_DARK = (180, 83, 9)    # #B45309 Deep Amber
CL_CYAN = (0, 174, 239)        # #00AEEF Cyber Cyan
CL_ORANGE = (255, 85, 0)       # #FF5500 Blaze Orange
BG_LIGHT = (250, 248, 243)     # #FAF8F3 Warm Cyber Ivory-Gold Theme BG
BG_HERO = (252, 249, 242)      # #FCF9F2 Warm Hero Studio BG
CARD_LIGHT = (255, 255, 255)
BORDER_LIGHT = (232, 224, 210) # Warm Studio Border
TEXT_MAIN = (15, 23, 42)
TEXT_SUB = (100, 116, 139)

TOTAL_SLIDES = 8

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

def draw_pill(draw, cx=None, cy=0, text="", font=None, theme='gold', pad_x=12, height=24, left_x=None, solid=False):
    themes = {
        'gold': {
            'bg': CL_GOLD if solid else (255, 251, 235),
            'border': CL_GOLD,
            'text': (255, 255, 255) if solid else CL_GOLD_DARK
        },
        'cyan': {
            'bg': CL_CYAN if solid else (240, 249, 255),
            'border': CL_CYAN,
            'text': (255, 255, 255) if solid else (2, 132, 199)
        },
        'orange': {
            'bg': CL_ORANGE if solid else (255, 247, 237),
            'border': CL_ORANGE,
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
    th = themes.get(theme, themes['gold'])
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
    draw_pill(draw, left_x=100, cy=78, text=f"{slide_num:02d} {cat}", font=get_font(10.5, 'bold'), theme='gold', pad_x=12, height=26)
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
        draw.text((sep_x + 16, 118), title_accent, font=f_t, fill=CL_GOLD_DARK)
    else:
        w_d = draw.textlength(title_dark, font=f_t)
        draw.text((100, 118), title_dark, font=f_t, fill=TEXT_MAIN)
        draw.text((100 + w_d, 118), title_accent, font=f_t, fill=CL_GOLD_DARK)
    draw.text((100, 166), subtitle, font=get_font(14.5, 'regular'), fill=TEXT_SUB)

def draw_footer(draw, slide_num):
    draw.line([(100, 995), (1820, 995)], fill=BORDER_LIGHT, width=1)
    f_b = get_font(11.5, 'bold')
    brand = "NEXON · CLOSERS OFFICIAL WEB"
    draw.text((100, 1018), brand, font=f_b, fill=CL_GOLD_DARK)
    wb = draw.textlength(brand, font=f_b)
    draw.text((100 + wb + 16, 1018), "·   넥슨코리아 클로저스 6+1 타일 그리드 반응형 공식 웹사이트", font=get_font(11, 'medium'), fill=(148, 163, 184))
    draw.text((1060, 1018), "PC / Mobile Full-Responsive Web · 6-Stage Breakpoint Engine", font=get_font(10.5, 'medium'), fill=(148, 163, 184), anchor='mt')
    draw.text((1820, 1018), f"PAGE {slide_num:02d} / {TOTAL_SLIDES:02d}", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')

# -------------------------------------------------------------
# SLIDE 01: HERO COVER
# -------------------------------------------------------------
def make_slide_01():
    base = Image.new('RGBA', (W, H), (*BG_HERO, 255))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([860, 80, 1880, 820], fill=(255, 196, 0, 26))
    gd.ellipse([1040, 220, 1780, 780], fill=(0, 198, 255, 18))
    glow = glow.filter(ImageFilter.GaussianBlur(130))
    base = Image.alpha_composite(base, glow)
    draw = ImageDraw.Draw(base)

    draw.line([(100, 52), (1820, 52)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=76, text="NEXON KOREA · RESPONSIVE WEB CASE STUDY", font=get_font(11, 'bold'), theme='gold', pad_x=12, height=28)
    meta = "PC / Mobile WEB  ·  2014.08 - 2015.02  ·  참여율 100% (Main/Sub)  ·  UX/UI Design (PL)"
    draw.text((1820, 76), meta, font=get_font(12.5, 'medium'), fill=TEXT_SUB, anchor='rm')

    draw.text((100, 132), "NEXON WEBSITE · PSYCHIC ACTION RPG", font=get_font(12.5, 'bold'), fill=CL_GOLD_DARK)
    draw.text((100, 162), "미래적 이능 액션의 첫 관문,", font=get_font(30, 'bold'), fill=TEXT_MAIN)
    draw.text((100, 214), "NEXON CLOSERS WEB", font=get_font(42, 'black'), fill=CL_GOLD_DARK)

    sub1 = "넥슨코리아 대표 이능 액션 RPG '클로저스'의 세계관을 PC부터 모바일까지 완벽하게 담아내기 위해,"
    sub2 = "정사각형 타일 블록 기반 6+1 컬럼 반응형 그리드와 역동적 GNB·아티클 인터랙션을 구축했습니다."
    draw.text((100, 294), sub1, font=get_font(13, 'regular'), fill=(71, 85, 105))
    draw.text((100, 320), sub2, font=get_font(13, 'semibold'), fill=(30, 41, 59))

    strengths = [
        ("01", "그리드 엔진", "6+1 Columns · Gutter 0 타일 그리드", "Horizontal & Vertical Resizing",
         "정사각형 블록 형태로 컨텐츠를 정의해 가로뿐만 아니라 세로 해상도 변화에도 비율을 유지하며 동적 리사이징됩니다."),
        ("02", "6단계 반응형", "1920px ~ 543px 6단계 브레이크포인트", "Fluid Multi-Device Flow",
         "대화면 3층 계단식 구조부터 태블릿 4·3컬럼, 모바일 2컬럼까지 블록이 하단 행으로 자연스럽게 애니메이션 정렬됩니다."),
        ("03", "인터랙션", "동적 GNB 리플로우 & 아티클 롤오버", "Engagement-First Motion",
         "GNB 개폐 시 블록 자동 재배치와 아티클 카드 호버 시 최신 소식·바로가기 설명 노출로 유저 참여율을 극대화했습니다."),
        ("04", "통합 브랜드", "세계관 몰입형 6대 서브 페이지 완성", "Cohesive Game Portal UX",
         "넥슨 로그인 연동·무비 플레이어·세계관 소개·GM노트·자유게시판·다운로드까지 일관된 다크·골드 비주얼로 설계했습니다.")
    ]
    max_bw = max(draw.textlength(t, font=get_font(10, 'bold')) + 16 for _, t, _, _, _ in strengths)
    title_x = int(round(144 + max_bw + 18))

    ky = 388
    for idx, (num, tag, tko, ten, desc) in enumerate(strengths):
        rcy = ky + 14
        draw.rounded_rectangle([100, ky + 1, 134, ky + 27], radius=6, fill=(241, 245, 249), outline=(203, 213, 225), width=1)
        draw.text((117, rcy), num, font=get_font(11, 'bold'), fill=CL_GOLD_DARK, anchor='mm')
        draw_pill(draw, left_x=144, cy=rcy, text=tag, font=get_font(10, 'bold'), theme='gold', pad_x=8, height=24)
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

    # Right Side: Real CLOSERS Hero Device
    dev_path = os.path.join(ASSETS_DIR, "closers_hero_device.png")
    if os.path.exists(dev_path):
        dev = Image.open(dev_path).convert('RGBA')
        tw = 840
        th = int(dev.height * (tw / dev.width))
        dev_res = dev.resize((tw, th), Image.Resampling.LANCZOS)
        px, py = 975, 186
        sh = Image.new('RGBA', (tw + 80, th + 80), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([40, 48, tw + 40, th + 48], radius=28, fill=(15, 23, 42, 85))
        sh = sh.filter(ImageFilter.GaussianBlur(28))
        base.paste(sh, (px - 40, py - 32), sh)
        base.paste(dev_res, (px, py), dev_res)

        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([px + 20, py + th + 24, px + tw - 20, py + th + 78], radius=12, fill=(255, 255, 255, 240), outline=BORDER_LIGHT, width=1)
        bw_d = draw_pill(draw, left_x=px + 38, cy=py + th + 51, text="OFFICIAL PORTAL", font=get_font(9.5, 'bold'), theme='gold', solid=True, pad_x=10, height=22)
        draw.text((px + 38 + bw_d + 14, py + th + 51), "6+1 타일 그리드 · GAME START 시그니처 CTA · 실시간 아티클 메인 포털", font=get_font(11.5, 'bold'), fill=TEXT_MAIN, anchor='lm')

    draw = ImageDraw.Draw(base)
    bar_y, bar_h = 836, 118
    draw.rounded_rectangle([100, bar_y, 1820, bar_y + bar_h], radius=16, fill=(255, 255, 255), outline=BORDER_LIGHT, width=1)
    col_w = 1720 // 4
    specs = [
        ("CLIENT", "넥슨코리아 (Nexon Korea)", "이능 액션 MORPG '클로저스' 공식 웹사이트 구축"),
        ("PERIOD & CONTRIBUTION", "2014.08 - 2015.02 (100% Main/Sub)", "메인·서브 반응형 포털 기획 및 디자인 전담 총괄"),
        ("PROJECT ROLE", "UX/UI Design (PL)", "반응형 그리드 설계 · 인터랙션 정의 · GUI 디자인 리드"),
        ("PLATFORM", "PC / Mobile Responsive WEB", "1920px 데스크톱~543px 모바일 6단계 풀 반응형 웹")
    ]
    for i, (cat, vb, vd) in enumerate(specs):
        cx = 100 + i * col_w
        if i > 0:
            draw.line([(cx, bar_y + 20), (cx, bar_y + bar_h - 20)], fill=BORDER_LIGHT, width=1)
        draw.text((cx + 28, bar_y + 20), cat, font=get_font(10.5, 'bold'), fill=CL_GOLD_DARK)
        draw.text((cx + 28, bar_y + 45), vb, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        draw.text((cx + 28, bar_y + 76), vd, font=get_font(10.5, 'regular'), fill=TEXT_SUB)

    draw_footer(draw, 1)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_01.png"), quality=95)
    print("Generated slide_01.png")

# -------------------------------------------------------------
# SLIDE 02: TYPOGRAPHY & COLORS (WORLDVIEW DESIGN SYSTEM)
# -------------------------------------------------------------
def make_slide_02():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 2, "DESIGN SYSTEM · VISUAL IDENTITY",
        "Design System | ", "미래적 이능 액션 세계관을 반영한 컬러 · 타이포 · 컴포넌트 시스템",
        "다크 캔버스 위 Cyber Gold(#FFC400)·Cyan(#00C6FF) 고대비 배색, 윤고딕·돋움체 이원화 타이포, 6+1 타일 UI 컴포넌트를 표준화했습니다.",
        right_badge=("PORTAL COMPONENT KIT", "gold")
    )

    # --- TOP ROW: 3 Equal Foundation Cards (Wallpad Slide 07 Exact Rhythm: y=212..536) ---
    # 01 TYPOGRAPHY
    draw.rounded_rectangle([100, 212, 650, 536], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw1 = draw_pill(draw, left_x=126, cy=246, text="01 · TYPOGRAPHY", font=get_font(10, 'bold'), theme='dark', pad_x=11, height=24)
    draw.text((126 + bw1 + 12, 246), "윤고딕 · 돋움체 이원화", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    draw.text((128, 274), "Role", font=get_font(9.5, 'bold'), fill=(148, 163, 184))
    draw.text((254, 274), "Font / Size", font=get_font(9.5, 'bold'), fill=(148, 163, 184))
    draw.text((394, 274), "Usage", font=get_font(9.5, 'bold'), fill=(148, 163, 184))
    draw.line([(126, 294), (624, 294)], fill=BORDER_LIGHT, width=1)

    typo_rows = [
        ("Hero Display", "윤고딕 36px", "메인 프로모션 카피 · 챕터 타이틀", 14.5, 'black'),
        ("CTA / Action", "윤고딕 24px", "GAME START · 핵심 진입 버튼", 13, 'bold'),
        ("Article Head", "윤고딕 18px", "1:1 아티클 롤오버 헤드라인", 12, 'bold'),
        ("Section Title", "윤고딕 16px", "서브 페이지 헤더 · GM노트 제목", 11.5, 'semibold'),
        ("Community UI", "돋움체 13px", "자유게시판 · 공지사항 고밀도 본문", 10.8, 'medium'),
        ("Meta / Spec", "돋움체 11px", "권장사양 테이블 · 작성일 · 조회수", 10, 'regular'),
    ]
    ty = 304
    for tok, sz, use, fsz, fw in typo_rows:
        draw.text((128, ty + 14), tok, font=get_font(fsz, fw), fill=TEXT_MAIN, anchor='lm')
        draw.text((254, ty + 14), sz, font=get_font(10.5, 'semibold'), fill=CL_GOLD_DARK, anchor='lm')
        draw.text((394, ty + 14), use, font=get_font(10.2, 'regular'), fill=TEXT_SUB, anchor='lm')
        if ty < 480:
            draw.line([(126, ty + 34), (624, ty + 34)], fill=(241, 245, 249), width=1)
        ty += 37

    # 02 COLOR PALETTE
    draw.rounded_rectangle([676, 212, 1244, 536], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw2 = draw_pill(draw, left_x=702, cy=246, text="02 · SEMANTIC COLORS", font=get_font(10, 'bold'), theme='dark', pad_x=11, height=24)
    draw.text((702 + bw2 + 12, 246), "이능 액션 고대비 6색 체계", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    swatches = [
        ("Cyber Gold", "#FFC400", "GAME START CTA", (255, 196, 0)),
        ("Cyber Cyan", "#00C6FF", "SNS · 보조 액센트", (0, 198, 255)),
        ("Blaze Orange", "#FF5500", "이벤트 강조", (255, 85, 0)),
        ("Pitch Black", "#000000", "포털 다크 캔버스", (15, 23, 42)),
        ("Steel Gray", "#999999", "메타 · 비활성", (148, 163, 184)),
        ("Pure White", "#FFFFFF", "다크 위 본문", (255, 255, 255)),
    ]
    for i, (nm, hx, role, col) in enumerate(swatches):
        r, c = divmod(i, 3)
        sx = 702 + c * 174
        sy = 278 + r * 74
        draw.rounded_rectangle([sx, sy, sx + 160, sy + 32], radius=8, fill=col, outline=BORDER_LIGHT if hx == "#FFFFFF" else None, width=1)
        draw.text((sx, sy + 37), f"{nm}  {hx}", font=get_font(9.2, 'bold'), fill=TEXT_MAIN)
        draw.text((sx, sy + 52), role, font=get_font(8.8, 'regular'), fill=TEXT_SUB)

    draw.rounded_rectangle([702, 434, 1218, 514], radius=12, fill=(15, 23, 42))
    draw.rounded_rectangle([720, 448, 790, 500], radius=10, fill=(255, 196, 0))
    draw.text((755, 474), "CTA", font=get_font(14, 'black'), fill=(15, 23, 42), anchor='mm')
    draw.text((808, 452), "Single-Focus Conversion Contrast", font=get_font(11.5, 'bold'), fill=(255, 255, 255))
    draw.text((808, 476), "다크 캔버스 위 Cyber Gold(#FFC400) 단일 강조로 전환율 극대화", font=get_font(9.6, 'regular'), fill=(203, 213, 225))

    # 03 6+1 TILE GRID & TOKENS
    draw.rounded_rectangle([1270, 212, 1820, 536], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw3 = draw_pill(draw, left_x=1296, cy=246, text="03 · 6+1 TILE GRID", font=get_font(10, 'bold'), theme='dark', pad_x=11, height=24)
    draw.text((1296 + bw3 + 12, 246), "Gutter 0 · 6단계 브레이크포인트", font=get_font(11.5, 'medium'), fill=TEXT_SUB, anchor='lm')

    draw.text((1296, 276), "GRID ARCHITECTURE", font=get_font(9.5, 'bold'), fill=(148, 163, 184))
    g_pills = [("6+1 Columns", "gold"), ("Gutter 0px", "dark"), ("1:1 Square Tile", "cyan"), ("H+V Fluid", "orange")]
    gx = 1296
    for gt, gth in g_pills:
        gw = draw_pill(draw, left_x=gx, cy=312, text=gt, font=get_font(9.5, 'bold'), theme=gth, pad_x=10, height=24)
        gx += gw + 8

    draw.text((1296, 348), "6-STAGE BREAKPOINT SCALE", font=get_font(9.5, 'bold'), fill=(148, 163, 184))
    bp_bars = [("1920px+ (6+1)", 1.0, CL_GOLD_DARK), ("1360px (5-Col)", 0.80, CL_CYAN), ("1088px (4-Col)", 0.64, CL_CYAN), ("816px (3-Col)", 0.48, CL_ORANGE), ("543px (2-Col)", 0.34, CL_GOLD_DARK)]
    by_b = 374
    for blbl, ratio, bcol in bp_bars:
        draw.text((1296, by_b + 8), blbl, font=get_font(9.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
        bx1, bx2 = 1434, 1794
        draw.rounded_rectangle([bx1, by_b + 1, bx2, by_b + 15], radius=6, fill=(241, 245, 249))
        draw.rounded_rectangle([bx1, by_b + 1, bx1 + int((bx2 - bx1) * ratio), by_b + 15], radius=6, fill=bcol)
        by_b += 28

    # --- BOTTOM ROW: 04 CLOSERS PORTAL COMPONENT LIBRARY (4 Sub-panels incl. Dark Portal) ---
    draw.rounded_rectangle([100, 560, 1820, 962], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw4 = draw_pill(draw, left_x=126, cy=594, text="04 · CLOSERS PORTAL COMPONENT KIT", font=get_font(10.5, 'bold'), theme='gold', solid=True, pad_x=12, height=25)
    draw.text((126 + bw4 + 14, 594), "공식 포털 전 화면에 일관 적용된 4대 핵심 컴포넌트 (GAME START CTA · 롤오버 카드 · 접이식 GNB · 다크 상태 배지)", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Panel A: Primary CTAs
    draw.rounded_rectangle([126, 624, 530, 938], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((146, 642), "A. Signature GAME START & CTAs", font=get_font(12, 'bold'), fill=TEXT_MAIN)
    draw.rounded_rectangle([146, 678, 326, 774], radius=12, fill=(255, 196, 0))
    draw.text((236, 714), "GAME", font=get_font(17, 'black'), fill=(15, 23, 42), anchor='mm')
    draw.text((236, 742), "START", font=get_font(17, 'black'), fill=(15, 23, 42), anchor='mm')
    draw.rounded_rectangle([338, 678, 510, 722], radius=10, fill=(15, 23, 42))
    draw.text((424, 700), "클라이언트 다운로드", font=get_font(10.5, 'bold'), fill=(255, 255, 255), anchor='mm')
    draw.rounded_rectangle([338, 730, 510, 774], radius=10, fill=(0, 198, 255))
    draw.text((424, 752), "공식 SNS 바로가기", font=get_font(10.5, 'bold'), fill=(15, 23, 42), anchor='mm')

    draw.text((146, 796), "Caution Stripe Header Accent", font=get_font(10, 'medium'), fill=TEXT_SUB)
    draw.rounded_rectangle([146, 822, 510, 864], radius=8, fill=(15, 23, 42))
    for sx in range(154, 496, 26):
        draw.polygon([(sx, 822), (sx + 12, 822), (sx + 4, 864), (sx - 8, 864)], fill=(255, 196, 0))
    draw.text((146, 882), "•  이능 액션 세계관 상징 블랙·골드 주의선 모티브", font=get_font(10, 'regular'), fill=TEXT_SUB)
    draw.text((146, 904), "•  GNB 접힘 시 상단 헤더 바에 일관 적용", font=get_font(10, 'regular'), fill=TEXT_SUB)

    # Panel B: 1:1 Article Rollover States
    draw.rounded_rectangle([548, 624, 952, 938], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((568, 642), "B. 1:1 Article Card (Default → Hover)", font=get_font(12, 'bold'), fill=TEXT_MAIN)
    draw.rounded_rectangle([568, 678, 742, 852], radius=12, fill=(30, 41, 59))
    draw.text((655, 740), "DEFAULT", font=get_font(11, 'bold'), fill=(148, 163, 184), anchor='mm')
    draw.text((655, 768), "캐릭터 일러스트", font=get_font(11.5, 'bold'), fill=(255, 255, 255), anchor='mm')
    draw.text((655, 792), "시각적 몰입 우선", font=get_font(9.5, 'regular'), fill=(148, 163, 184), anchor='mm')

    draw.rounded_rectangle([760, 678, 934, 852], radius=12, fill=(255, 196, 0))
    draw.text((847, 728), "HOVER ACTIVE", font=get_font(10, 'black'), fill=(15, 23, 42), anchor='mm')
    draw.text((847, 758), "최신 GM노트", font=get_font(12.5, 'black'), fill=(15, 23, 42), anchor='mm')
    draw.text((847, 786), "업데이트 요약 +", font=get_font(10, 'semibold'), fill=(51, 65, 85), anchor='mm')
    draw.text((847, 806), "바로가기 CTA 노출", font=get_font(10, 'semibold'), fill=(51, 65, 85), anchor='mm')

    draw.text((568, 876), "•  평소엔 일러스트 중심, 호버 시 최신 데이터 확장", font=get_font(10, 'regular'), fill=TEXT_SUB)
    draw.text((568, 898), "•  기능별 골드(핵심)·시안(SNS) 컬러 코딩 분리", font=get_font(10, 'regular'), fill=TEXT_SUB)

    # Panel C: Collapsible Left GNB & N-1 Reflow
    draw.rounded_rectangle([970, 624, 1374, 938], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
    draw.text((990, 642), "C. Collapsible GNB · N-1 Reflow", font=get_font(12, 'bold'), fill=TEXT_MAIN)
    draw.rounded_rectangle([990, 678, 1110, 916], radius=10, fill=(15, 23, 42))
    draw.text((1050, 704), "CLOSERS", font=get_font(11, 'black'), fill=(255, 196, 0), anchor='mm')
    for idx_m, m_lbl in enumerate(["게임소개", "GM노트", "자유게시판", "자료실", "다운로드"]):
        my = 738 + idx_m * 32
        draw.text((1050, my), m_lbl, font=get_font(10, 'bold' if idx_m == 1 else 'regular'),
                  fill=(255, 196, 0) if idx_m == 1 else (203, 213, 225), anchor='mm')
    # Right mini grid showing N-1 tiles
    for r in range(3):
        for c in range(3):
            tx = 1126 + c * 78
            ty_g = 678 + r * 78
            draw.rounded_rectangle([tx, ty_g, tx + 70, ty_g + 70], radius=8,
                                   fill=(255, 196, 0) if (r == 0 and c == 2) else (226, 232, 240))
            if r == 0 and c == 2:
                draw.text((tx + 35, ty_g + 35), "START", font=get_font(9, 'black'), fill=(15, 23, 42), anchor='mm')

    # Panel D: Dark Portal Overlay & Status Badges (Wallpad Slide 07 Dark Panel!)
    draw.rounded_rectangle([1392, 624, 1794, 938], radius=14, fill=(15, 23, 42))
    draw.text((1412, 642), "D. Dark Portal Overlays & Badges", font=get_font(12, 'bold'), fill=(248, 250, 252))
    draw.text((1412, 672), "In-Page Nexon Account Login Modal", font=get_font(9.8, 'medium'), fill=(148, 163, 184))
    draw.rounded_rectangle([1412, 696, 1774, 774], radius=12, fill=(30, 41, 59), outline=(71, 85, 105), width=1)
    draw.text((1432, 714), "NEXON ID 로그인  ·  페이지 이탈 0%", font=get_font(11, 'bold'), fill=(255, 255, 255))
    draw.text((1432, 740), "배경 세계관을 유지한 채 즉시 인증·무비 재생", font=get_font(9.8, 'regular'), fill=(148, 163, 184))
    draw_pill(draw, left_x=1698, cy=735, text="LOGIN", font=get_font(9.5, 'bold'), theme='gold', solid=True, pad_x=11, height=24)

    draw.text((1412, 794), "Portal Functional Status Badges", font=get_font(9.8, 'medium'), fill=(148, 163, 184))
    px = 1412
    for bt, bth in [("CBT OPEN", "gold"), ("NEW MOVIE", "cyan"), ("HOT EVENT", "orange")]:
        pw = draw_pill(draw, left_x=px, cy=834, text=bt, font=get_font(9.5, 'bold'), theme=bth, solid=True, pad_x=11, height=26)
        px += pw + 10
    draw.rounded_rectangle([1412, 868, 1774, 916], radius=10, fill=(30, 41, 59), outline=(255, 196, 0), width=1)
    draw.text((1593, 892), "PC · 태블릿 · 모바일 6단계 단일 코드베이스 완결", font=get_font(10.5, 'bold'), fill=(255, 196, 0), anchor='mm')

    draw_footer(draw, 2)
    img.save(os.path.join(OUT_DIR, "slide_02.png"), quality=95)
    print("Generated slide_02.png")

# -------------------------------------------------------------
# SLIDE 03: RESPONSIVE GRID ARCHITECTURE (6+1 COLUMNS, GUTTER 0)
# -------------------------------------------------------------
def make_slide_03():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 3, "RESPONSIVE GRID SYSTEM",
        "Responsive Design | ", "6+1 컬럼(Gutter 0) 정사각형 블록 가로·세로 동적 리사이징 그리드",
        "기본 6 Columns + 좌측 GNB 1 Column(총 7 Columns, Gutter 0)으로 구성하여 가로뿐만 아니라 세로 뷰포트 변화에도 자동 대응합니다.",
        right_badge=("7-COL TILE GRID", "gold")
    )

    cy, ch = 215, 745
    # LEFT MAIN SHOWCASE: Real 7-Col Grid Overlay (x=100, w=1120)
    lx, lw = 100, 1120
    draw.rounded_rectangle([lx, cy, lx + lw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_g = draw_pill(draw, left_x=lx + 26, cy=cy + 34, text="BASIC : 6 COLUMNS + 1 COLUMN (GNB), GUTTER 0", font=get_font(10, 'bold'), theme='gold', solid=True, pad_x=12, height=24)
    draw.text((lx + 26 + bw_g + 14, cy + 34), "실물 7컬럼 정사각형 타일 그리드 오버레이", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    g_src = Image.open(os.path.join(ASSETS_DIR, "03_responsive_grid.jpg")).convert('RGB')
    # Crop just the tablet + pink column overlay area (y=195..565, x=220..804)
    g_crop = g_src.crop((215, 195, 810, 565))
    inner_w, inner_h = lw - 52, ch - 176
    sc = min(inner_w / g_crop.width, inner_h / g_crop.height)
    tw, th = int(g_crop.width * sc), int(g_crop.height * sc)
    px = lx + (lw - tw) // 2
    py = cy + 68 + (inner_h - th) // 2
    img.paste(g_crop.resize((tw, th), Image.Resampling.LANCZOS), (px, py))

    # Bottom Dark Grid Formula Strip inside Left Card
    draw.rounded_rectangle([lx + 26, cy + ch - 84, lx + lw - 26, cy + ch - 22], radius=12, fill=(15, 23, 42))
    formulas = [("COLUMNS", "6 Content + 1 GNB"), ("GUTTER", "0px Edge-to-Edge"), ("TILE RATIO", "1 : 1 Square Module"), ("RESIZING", "Horizontal + Vertical")]
    fw_f = (lw - 52) // 4
    for i_f, (fk, fv) in enumerate(formulas):
        fx = lx + 26 + i_f * fw_f
        if i_f > 0:
            draw.line([(fx, cy + ch - 70), (fx, cy + ch - 36)], fill=(51, 65, 85), width=1)
        draw.text((fx + fw_f // 2, cy + ch - 66), fk, font=get_font(9, 'bold'), fill=(148, 163, 184), anchor='mm')
        draw.text((fx + fw_f // 2, cy + ch - 42), fv, font=get_font(11.5, 'bold'), fill=CL_GOLD_BRIGHT if i_f in (0, 3) else CL_CYAN, anchor='mm')

    # RIGHT COLUMN: 3 Grid Architecture Specs (x=1245, w=575)
    rx, rw = 1245, 575
    draw.rounded_rectangle([rx, cy, rx + rw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=rx + 26, cy=cy + 34, text="GRID ENGINEERING", font=get_font(10, 'bold'), theme='dark', pad_x=10, height=24)
    draw.text((rx + 26, cy + 68), "가로·세로 양방향 반응형 설계 원칙", font=get_font(18, 'bold'), fill=TEXT_MAIN)

    grid_specs = [
        ("01. 6+1 컬럼 & Gutter 0 밀착 구조", "gold", CL_GOLD_DARK, "FULL-BLEED VISUAL IMMERSION",
         "좌측 1컬럼은 접이식 GNB 영역으로 고정하고 우측 6컬럼을 컨텐츠 아티클 영역으로 배정했습니다. 여백(Gutter)을 0으로 설계해 일러스트·캐릭터 비주얼이 화면을 가득 채우는 몰입감을 구현했습니다."),
        ("02. 정사각형(1:1) 타일 모듈화", "cyan", CL_CYAN, "ZERO-DISTORTION REFLOW",
         "모든 아티클(다운로드·영상·공지·자유게시판·캐릭터)과 GAME START CTA를 1:1 정사각형 블록 단위로 표준화해 해상도가 달라져도 시각적 왜곡 없이 매끄럽게 재배열됩니다."),
        ("03. 세로 뷰포트 대응 동적 Resizing", "orange", CL_ORANGE, "ABOVE-THE-FOLD GUARANTEE",
         "기존 가로 중심 반응형을 넘어 브라우저의 세로 높이 변화까지 감지해 블록 크기를 비율에 맞게 자동 리사이징함으로써 첫 화면(Above the Fold)에 핵심 CTA와 아티클이 항상 완벽하게 노출됩니다.")
    ]
    sy = cy + 114
    for title, th, bar_col, foot_tag, desc in grid_specs:
        draw.rounded_rectangle([rx + 26, sy, rx + rw - 26, sy + 192], radius=12, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw.rounded_rectangle([rx + 26, sy + 18, rx + 32, sy + 174], radius=3, fill=bar_col)
        draw_pill(draw, left_x=rx + 46, cy=sy + 30, text=title, font=get_font(11, 'bold'), theme=th, pad_x=10, height=24)
        lines = wrap_text(desc, get_font(11, 'regular'), rw - 92, draw)
        dy = sy + 56
        for l in lines[:4]:
            draw.text((rx + 46, dy), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
            dy += 21
        draw.text((rx + 46, sy + 166), f"•  {foot_tag}", font=get_font(9.5, 'bold'), fill=bar_col)
        sy += 206

    draw_footer(draw, 3)
    img.save(os.path.join(OUT_DIR, "slide_03.png"), quality=95)
    print("Generated slide_03.png")

def paste_framed(base_rgba, img_path, x, y, max_w, max_h, radius=10, shadow=True, border=(215, 206, 192)):
    im = Image.open(img_path).convert('RGBA')
    sc = min(max_w / im.width, max_h / im.height)
    tw, th = max(1, int(round(im.width * sc))), max(1, int(round(im.height * sc)))
    res = im.resize((tw, th), Image.Resampling.LANCZOS)
    px = x + (max_w - tw) // 2
    py = y + (max_h - th) // 2
    if shadow:
        pad = 22
        sh = Image.new('RGBA', (tw + pad * 2, th + pad * 2), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([pad, pad + 5, pad + tw, pad + th + 5], radius=radius, fill=(15, 23, 42, 46))
        sh = sh.filter(ImageFilter.GaussianBlur(10))
        base_rgba.alpha_composite(sh, (px - pad, py - pad))
    mask = Image.new('L', (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw, th], radius=radius, fill=255)
    base_rgba.paste(res, (px, py), mask)
    if border is not None:
        ImageDraw.Draw(base_rgba).rounded_rectangle([px, py, px + tw, py + th], radius=radius, outline=border, width=1)
    return px, py, tw, th

# -------------------------------------------------------------
# SLIDE 04: 6-STAGE BREAKPOINT SYSTEM (1920px -> 543px) — SLICED 6 CARDS
# -------------------------------------------------------------
def make_slide_04():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 4, "6-STAGE BREAKPOINT FLOW",
        "Fluid Breakpoints | ", "1920px 데스크톱부터 543px 모바일까지 6단계 반응형 전환",
        "해상도 구간마다 6→5→4→3→2컬럼으로 블록이 하단 행으로 부드럽게 애니메이션 이동하며 최적의 게임 포털 경험을 유지합니다.",
        right_badge=("6 BREAKPOINTS", "gold")
    )

    # 3x2 Individually Sliced Responsive Breakpoint Grid (y=215..855, h=640)
    bps = [
        ("@1661–1920px+", "3층 계단식 · 좌측 GNB", "좌측 메뉴를 접었다 펼 수 있는 풀 데스크톱 3층 계단식 블록 UI", "bp1_1920.png", "gold"),
        ("@1361–1660px", "상단 헤더 · 가로 6-Col", "상단으로 헤더가 이동하며 메뉴와 START 버튼이 6컬럼으로 정렬", "bp2_1660.png", "cyan"),
        ("@1089–1360px", "가로 5-Col 애니메이션", "우측 1개 블록이 하단 Row로 매끄럽게 애니메이션 이동", "bp3_1360.png", "cyan"),
        ("@817–1088px", "가로 4-Col 태블릿 가로", "태블릿 가로 뷰포트에 맞춰 4컬럼 정사각형 타일로 재배치", "bp4_1088.png", "orange"),
        ("@544–816px", "가로 3-Col 태블릿 세로", "태블릿 세로 환경에서 3컬럼 구조로 가독성과 터치 영역 최적화", "bp5_816.png", "orange"),
        ("@543px 이하", "가로 2-Col · 모바일", "모바일 2컬럼 전환 및 프로모션 Key Image 숨김으로 로딩 경량화", "bp6_543.png", "gold"),
    ]
    cw = (1720 - 48) // 3
    ch = (640 - 20) // 2
    for idx, (bp_tag, bp_sub, bp_desc, fn, th) in enumerate(bps):
        col, row = idx % 3, idx // 3
        cx = 100 + col * (cw + 24)
        cy_c = 215 + row * (ch + 20)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([cx, cy_c, cx + cw, cy_c + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        # Left: Sliced Device Screen (w=250, h=ch-28)
        paste_framed(base, os.path.join(SLICED_DIR, fn), cx + 18, cy_c + 16, 250, ch - 32, radius=10, shadow=True, border=None)
        # Right: Clean Vector Metadata
        draw = ImageDraw.Draw(base)
        tx = cx + 286
        draw_pill(draw, left_x=tx, cy=cy_c + 44, text=f"0{idx+1}  {bp_tag}", font=get_font(9.5, 'bold'), theme=th, solid=(idx in [0, 5]), pad_x=10, height=22)
        draw.text((tx, cy_c + 72), bp_sub, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        draw.line([(tx, cy_c + 104), (cx + cw - 24, cy_c + 104)], fill=BORDER_LIGHT, width=1)
        lines = wrap_text(bp_desc, get_font(11, 'regular'), cx + cw - 24 - tx, draw)
        ly = cy_c + 120
        for l in lines[:4]:
            draw.text((tx, ly), l, font=get_font(11, 'regular'), fill=TEXT_SUB)
            ly += 21

    # Bottom 6-Stage Summary Strip (y=874..960, h=86)
    draw = ImageDraw.Draw(base)
    by, bh = 874, 86
    draw.rounded_rectangle([100, by, 1820, by + bh], radius=14, fill=(15, 23, 42))
    sw = 1720 // 6
    for idx, (bp_tag, bp_sub, _, _, _) in enumerate(bps):
        sx = 100 + idx * sw
        if idx > 0:
            draw.line([(sx, by + 18), (sx, by + bh - 18)], fill=(51, 65, 85), width=1)
        draw.text((sx + sw // 2, by + 28), bp_tag, font=get_font(12, 'black'), fill=CL_GOLD_BRIGHT if idx in [0, 5] else CL_CYAN, anchor='mm')
        draw.text((sx + sw // 2, by + 56), bp_sub, font=get_font(10.5, 'medium'), fill=(226, 232, 240), anchor='mm')

    draw_footer(draw, 4)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_04.png"), quality=95)
    print("Generated slide_04.png")

# -------------------------------------------------------------
# SLIDE 05: DYNAMIC GNB REFLOW INTERACTION — SLICED 2-CARD COMPARISON
# -------------------------------------------------------------
def make_slide_05():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 5, "INTERACTION 01 · DYNAMIC GNB",
        "GNB Reflow Interaction | ", "GNB 개폐에 연동되는 블록 자동 감산 및 하단 Row 애니메이션",
        "GNB가 표시될 때는 현재 블록 개수에서 1개 블록이 빠진 Row로 자동 정렬되며, 빠진 블록은 하단 Row로 매끄럽게 이동합니다.",
        right_badge=("LIVE GNB MOTION", "gold")
    )

    cy, ch = 212, 594
    # 2 Separate Clean Cards with Flow Arrow between them
    cw = 836
    cards = [
        (100, "STATE A · 좌측 GNB 펼침 (메뉴 1-Col + 아티클 5-Col)", "gnb_open.png", "gold"),
        (984, "STATE B · 상단 GNB 접힘 (전체 6-Col 풀와이드 확장)", "gnb_closed.png", "cyan"),
    ]
    for cx, ctag, cfn, cth in cards:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=cx + 24, cy=cy + 30, text=ctag, font=get_font(10.5, 'bold'), theme=cth, solid=True, pad_x=12, height=26)
        paste_framed(base, os.path.join(SLICED_DIR, cfn), cx + 22, cy + 56, cw - 44, ch - 74, radius=10, shadow=True, border=None)

    # Center Toggle Arrow
    draw = ImageDraw.Draw(base)
    ay = cy + ch // 2
    draw.polygon([(944, ay - 12), (964, ay), (944, ay + 12)], fill=CL_GOLD)
    draw.polygon([(976, ay - 12), (956, ay), (976, ay + 12)], fill=CL_CYAN)

    # Bottom 3 Interaction Spec Cards (y=824..962, h=138 — zero dead whitespace!)
    by, bh = 824, 138
    sw = (1720 - 48) // 3
    specs = [
        ("01. N-1 컬럼 자동 계산", "좌측 GNB가 열리면 가용 가로폭에 맞춰 아티클 열을 자동으로 1열 축소해 레이아웃 깨짐을 원천 방지합니다.", "gold", CL_GOLD_DARK),
        ("02. 하단 Row 애니메이션 재배치", "밀려난 우측 끝 블록은 즉시 사라지지 않고 부드러운 트랜지션으로 하단 Row에 재배치되어 시각적 연속성을 유지합니다.", "cyan", CL_CYAN),
        ("03. 게임 포털 특화 시선 유지", "GNB를 접었을 때 상단 블랙/옐로우 주의선 헤더가 나타나며 캐릭터 프로모션 배너가 최대 크기로 확장됩니다.", "orange", CL_ORANGE)
    ]
    for idx, (st, sd, th_c, bar_c) in enumerate(specs):
        sx = 100 + idx * (sw + 24)
        draw.rounded_rectangle([sx, by, sx + sw, by + bh], radius=14, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.rounded_rectangle([sx + 22, by + 16, sx + 56, by + 21], radius=2, fill=bar_c)
        draw_pill(draw, left_x=sx + 22, cy=by + 42, text=st, font=get_font(10.5, 'bold'), theme=th_c, pad_x=10, height=22)
        lines = wrap_text(sd, get_font(11, 'regular'), sw - 44, draw)
        dy = by + 64
        for l in lines[:3]:
            draw.text((sx + 22, dy), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
            dy += 20

    draw_footer(draw, 5)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_05.png"), quality=95)
    print("Generated slide_05.png")

# -------------------------------------------------------------
# SLIDE 06: CONTENTS ARTICLE & HOVER INTERACTION — SLICED 2-CARD COMPARISON
# -------------------------------------------------------------
def make_slide_06():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 6, "INTERACTION 02 · CONTENTS ARTICLE",
        "Contents & Hover UX | ", "유저 참여를 유도하는 아티클 카드 기본 vs 롤오버 인터랙션",
        "평소에는 게임 일러스트와 대표 이미지로 시각적 매력을 극대화하고, 마우스 롤오버 시 최신 데이터와 바로가기 설명을 즉시 제공합니다.",
        right_badge=("HOVER ENGAGEMENT", "gold")
    )

    cy, ch = 212, 594
    cw = 836
    cards = [
        (100, "DEFAULT · 메인 아티클 기본 상태 (대표 이미지 & 바로가기 제목)", "hover_default.png", "dark"),
        (984, "HOVER · 아티클 롤오버 상태 (최신 데이터 & 골드/시안 피드백)", "hover_active.png", "gold"),
    ]
    for cx, ctag, cfn, cth in cards:
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw_pill(draw, left_x=cx + 24, cy=cy + 30, text=ctag, font=get_font(10.5, 'bold'), theme=cth, solid=True, pad_x=12, height=26)
        paste_framed(base, os.path.join(SLICED_DIR, cfn), cx + 22, cy + 56, cw - 44, ch - 74, radius=10, shadow=True, border=None)

    draw = ImageDraw.Draw(base)
    ay = cy + ch // 2
    for off, col in [(-8, BORDER_LIGHT), (0, CL_GOLD), (8, CL_GOLD_DARK)]:
        draw.polygon([(958 + off - 6, ay - 11), (958 + off + 6, ay), (958 + off - 6, ay + 11)], fill=col)

    by, bh = 824, 138
    sw = (1720 - 48) // 3
    specs = [
        ("01. 시각적 몰입 우선 (Default)", "복잡한 텍스트 리스트를 숨기고 고품질 캐릭터·영상 썸네일 중심으로 배치해 게임 포털 특유의 매력을 극대화했습니다.", "dark", TEXT_MAIN),
        ("02. 즉각적 정보 확장 (Rollover)", "마우스 오버 시 해당 아티클의 최신 공지·게시글 요약이나 다운로드·SNS 바로가기 설명이 선명한 컬러 카드로 전환됩니다.", "gold", CL_GOLD_DARK),
        ("03. 컬러 기반 기능 식별", "핵심 액션(다운로드·공지)은 Cyber Gold(#FFC400), 소셜(페이스북)은 Cyber Cyan(#00C6FF)으로 직관적 구분이 가능합니다.", "cyan", CL_CYAN)
    ]
    for idx, (st, sd, th_c, bar_c) in enumerate(specs):
        sx = 100 + idx * (sw + 24)
        draw.rounded_rectangle([sx, by, sx + sw, by + bh], radius=14, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.rounded_rectangle([sx + 22, by + 16, sx + 56, by + 21], radius=2, fill=bar_c)
        draw_pill(draw, left_x=sx + 22, cy=by + 42, text=st, font=get_font(10.5, 'bold'), theme=th_c, pad_x=10, height=22)
        lines = wrap_text(sd, get_font(11, 'regular'), sw - 44, draw)
        dy = by + 64
        for l in lines[:3]:
            draw.text((sx + 22, dy), l, font=get_font(11, 'regular'), fill=(51, 65, 85))
            dy += 20

    draw_footer(draw, 6)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_06.png"), quality=95)
    print("Generated slide_06.png")

# -------------------------------------------------------------
# SLIDE 07: 6 CORE SUB-PAGES MULTI-SCREEN GALLERY — SLICED 3x2 CARDS
# -------------------------------------------------------------
def make_slide_07():
    base = Image.new('RGBA', (W, H), (*BG_LIGHT, 255))
    draw = ImageDraw.Draw(base)
    draw_header(
        draw, 7, "PRODUCTION SUB-PAGES GALLERY",
        "6 Core Sub-Pages | ", "로그인부터 다운로드까지 일관된 게임 세계관 6대 상용 화면",
        "넥슨 로그인 연동·무비 플레이어·세계관 게임소개·GM노트·자유게시판·클라이언트 다운로드까지 6개 핵심 서브 페이지를 완성했습니다.",
        right_badge=("6-SCREEN GALLERY", "gold")
    )

    subs = [
        ("01. 로그인", "넥슨 계정 연동 오버레이 로그인 팝업으로 페이지 이탈 없이 즉시 인증", "sub1_login.png", "dark"),
        ("02. 무비 플레이어", "영상 아티클 클릭 시 배경을 유지한 채 즉시 재생되는 인페이지 플레이어", "sub2_movie.png", "gold"),
        ("03. 게임소개", "클로저스 세계관과 캐릭터 프로필을 일러스트 중심으로 전달하는 스토리 뷰", "sub3_intro.png", "cyan"),
        ("04. GM노트", "운영진이 유저에게 개발 소식과 이벤트를 전하는 매거진형 커뮤니케이션 보드", "sub4_gmnote.png", "orange"),
        ("05. 자유게시판", "고밀도 커뮤니티 리스트와 우측 캐릭터 비주얼을 조화시킨 게시판 UI", "sub5_board.png", "cyan"),
        ("06. 다운로드", "클라이언트 설치 버튼·권장사양·그래픽 드라이버를 한눈에 정리한 설치 페이지", "sub6_download.png", "gold"),
    ]
    cw = (1720 - 48) // 3
    ch = (745 - 24) // 2
    for idx, (stitle, sdesc, sfn, sth) in enumerate(subs):
        col, row = idx % 3, idx // 3
        cx = 100 + col * (cw + 24)
        cy_c = 215 + row * (ch + 24)
        draw = ImageDraw.Draw(base)
        draw.rounded_rectangle([cx, cy_c, cx + cw, cy_c + ch], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        paste_framed(base, os.path.join(SLICED_DIR, sfn), cx + 18, cy_c + 16, cw - 36, 252, radius=10, shadow=True, border=None)
        draw = ImageDraw.Draw(base)
        bw = draw_pill(draw, left_x=cx + 22, cy=cy_c + 294, text=stitle, font=get_font(10, 'bold'), theme=sth, solid=True, pad_x=10, height=22)
        lines = wrap_text(sdesc, get_font(10.5, 'regular'), cw - 44, draw)
        ly = cy_c + 314
        for l in lines[:2]:
            draw.text((cx + 22, ly), l, font=get_font(10.5, 'regular'), fill=TEXT_SUB)
            ly += 19

    draw_footer(draw, 7)
    base.convert('RGB').save(os.path.join(OUT_DIR, "slide_07.png"), quality=95)
    print("Generated slide_07.png")

# -------------------------------------------------------------
# SLIDE 08: OUTCOMES & STAR RETROSPECTIVE
# -------------------------------------------------------------
def make_slide_08():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_header(
        draw, 8, "OUTCOMES & RETROSPECTIVE",
        "Outcomes & STAR | ", "게임 포털 반응형 UX 혁신 성과 및 시니어 PL 회고",
        "기존 고정폭 게임 웹사이트의 한계를 극복한 6+1 반응형 타일 그리드 아키텍처의 성과와 STAR 기법 기반 회고입니다.",
        right_badge=("PROJECT OUTCOMES", "gold")
    )

    # TIER 1: 4 CRISP KPI CARDS (Wallpad Slide 15 Gold Standard: y=212..348)
    kw = 412
    kpis = [
        ("RESPONSIVE ENGINE", CL_GOLD_DARK, "6-Stage", "1920px ~ 543px 가로·세로 풀 반응형"),
        ("OWNERSHIP", CL_GOLD_DARK, "100%", "Main / Sub 단독 PL 총괄 · 사내 최초"),
        ("TILE ARCHITECTURE", CL_CYAN, "6+1 Col", "Gutter 0 정사각형 타일 · N-1 리플로우"),
        ("PORTAL SCOPE", CL_ORANGE, "6-Core", "로그인·무비·세계관·GM노트·게시판·다운로드"),
    ]
    for idx, (kb, col, kv, kd) in enumerate(kpis):
        mx = 100 + idx * (kw + 24)
        draw.rounded_rectangle([mx, 212, mx + kw, 348], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
        draw.rounded_rectangle([mx + 26, 238, mx + 54, 244], radius=3, fill=col)
        draw.text((mx + 64, 241), kb, font=get_font(10.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((mx + 26, 260), kv, font=get_font(30, 'black'), fill=TEXT_MAIN)
        draw.text((mx + 26, 314), kd, font=get_font(10.8, 'medium'), fill=TEXT_SUB)

    # TIER 2: BEFORE (White) -> AFTER (Dramatic Obsidian Dark #0F172A!)
    draw.rounded_rectangle([100, 372, 932, 628], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_b = draw_pill(draw, left_x=128, cy=408, text="BEFORE · 기존 고정폭 게임 웹", font=get_font(10, 'bold'), theme='gray', pad_x=11, height=24)
    draw.text((128 + bw_b + 12, 408), "PC 고정폭 · 단절된 모바일 · 텍스트 과밀", font=get_font(14.5, 'bold'), fill=TEXT_MAIN, anchor='lm')
    for idx, (k, v) in enumerate([
        ("디바이스 대응", "PC 고정 해상도 기준으로 모바일·태블릿 별도 사이트 운영 비효율"),
        ("정보 노출", "텍스트 공지·배너 나열로 신작 게임 세계관 몰입감 및 클릭률 저하"),
        ("네비게이션", "고정 상단 메뉴로 화면 공간 제약 및 해상도별 콘텐츠 잘림 발생")
    ]):
        ry = 446 + idx * 54
        draw.line([(128, ry), (904, ry)], fill=(241, 245, 249), width=1)
        draw.text((128, ry + 26), k, font=get_font(11.5, 'bold'), fill=TEXT_SUB, anchor='lm')
        draw.text((246, ry + 26), v, font=get_font(11.5, 'regular'), fill=(51, 65, 85), anchor='lm')

    draw.ellipse([936, 478, 984, 526], fill=CL_GOLD_DARK)
    draw.text((960, 502), "→", font=get_font(18, 'black'), fill=(255, 255, 255), anchor='mm')

    draw.rounded_rectangle([988, 372, 1820, 628], radius=18, fill=(15, 23, 42), outline=(51, 65, 85), width=1)
    bw_a = draw_pill(draw, left_x=1016, cy=408, text="AFTER · CLOSERS RESPONSIVE WEB", font=get_font(10, 'bold'), theme='gold', solid=True, pad_x=11, height=24)
    draw.text((1016 + bw_a + 12, 408), "가로·세로 6+1 반응형 타일 그리드 포털 표준", font=get_font(14.5, 'bold'), fill=(255, 255, 255), anchor='lm')
    for idx, (k, v) in enumerate([
        ("디바이스 대응", "1920px~543px 6단계 브레이크포인트로 PC·모바일 단일 코드 완결"),
        ("정보 노출", "1:1 아티클 카드 기본 비주얼 + 롤오버 최신 데이터 확장으로 참여 극대화"),
        ("네비게이션", "접이식 좌측 GNB 및 N-1 블록 자동 리플로우 애니메이션으로 쾌적한 탐색")
    ]):
        ry = 446 + idx * 54
        draw.line([(1016, ry), (1792, ry)], fill=(30, 41, 59), width=1)
        draw.text((1016, ry + 26), k, font=get_font(11.5, 'bold'), fill=(251, 191, 36), anchor='lm')
        draw.text((1134, ry + 26), v, font=get_font(11.5, 'semibold'), fill=(241, 245, 249), anchor='lm')

    # TIER 3: UNIFIED 4-COLUMN STAR RETROSPECTIVE (y=652..962)
    draw.rounded_rectangle([100, 652, 1820, 962], radius=18, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_s = draw_pill(draw, left_x=128, cy=688, text="STAR RETROSPECTIVE", font=get_font(10, 'bold'), theme='dark', solid=True, pad_x=12, height=24)
    draw.text((128 + bw_s + 14, 688), "이능 액션 게임 세계관과 고난도 6+1 반응형 타일 그리드를 결합한 포털 설계 회고", font=get_font(14, 'bold'), fill=TEXT_MAIN, anchor='lm')
    draw.line([(128, 718), (1792, 718)], fill=(241, 245, 249), width=1)

    stars = [
        ("01 · SITUATION", CL_GOLD_DARK, "차세대 공식 반응형 포털 필요",
         "넥슨코리아 신작 이능 액션 RPG '클로저스' 론칭을 앞두고, PC와 모바일 모든 환경에서 강렬한 세계관 몰입감과 높은 커뮤니티 참여를 이끌 차세대 웹사이트가 필요했습니다."),
        ("02 · TASK", CL_CYAN, "가로·세로 동시 반응형 그리드",
         "가로 해상도뿐 아니라 세로 비율 변화에도 GAME START CTA와 핵심 아티클이 잘리지 않고, GNB 개폐 시 자연스럽게 재정렬되는 고도화된 반응형 시스템이 과제였습니다."),
        ("03 · ACTION", CL_ORANGE, "6+1 타일 · 6단계 브레이크포인트",
         "6+1 컬럼(Gutter 0) 정사각형 타일 구조와 1920px~543px 6단계 브레이크포인트를 정의하고, GNB 연동 N-1 리플로우·롤오버 확장·6대 서브 페이지를 구현했습니다."),
        ("04 · RESULT", (13, 148, 136), "사내 최초 반응형 웹 표준 확립",
         "단일 반응형 아키텍처로 PC·태블릿·모바일 전 기기에서 일관된 클로저스 브랜드 경험을 성공적으로 론칭하며, 게임 포털 반응형 UX의 선도적 레퍼런스를 확립했습니다.")
    ]
    sw = 398
    for idx, (st, col, shead, sdesc) in enumerate(stars):
        sx = 128 + idx * (sw + 24)
        draw.text((sx, 738), st, font=get_font(10.5, 'bold'), fill=col)
        draw.text((sx, 764), shead, font=get_font(13, 'bold'), fill=TEXT_MAIN)
        ly = 798
        for l in wrap_text(sdesc, get_font(10.8, 'regular'), sw - 8, draw)[:5]:
            draw.text((sx, ly), l, font=get_font(10.8, 'regular'), fill=(51, 65, 85))
            ly += 22

    draw_footer(draw, 8)
    img.save(os.path.join(OUT_DIR, "slide_08.png"), quality=95)
    print("Generated slide_08.png")

if __name__ == '__main__':
    for fn in [make_slide_01, make_slide_02, make_slide_03, make_slide_04, make_slide_05, make_slide_06, make_slide_07, make_slide_08]:
        fn()
    pdf_path = os.path.join(BASE_DIR, "Nexon_Closers_Responsive_Web_Portfolio.pdf")
    slides = [Image.open(os.path.join(OUT_DIR, f"slide_{i:02d}.png")).convert('RGB') for i in range(1, TOTAL_SLIDES + 1)]
    slides[0].save(pdf_path, save_all=True, append_images=slides[1:], resolution=100.0)
    print(f"Successfully compiled {len(slides)} slides -> {pdf_path}")
