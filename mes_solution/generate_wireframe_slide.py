import os
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\mes_solution"
WF_DIR = os.path.join(BASE_DIR, "assets", "wireframes")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

SAM_BLUE = (0, 85, 255)
SAM_BLUE_DARK = (29, 78, 216)
BG_LIGHT = (248, 250, 252)
CARD_BG = (255, 255, 255)
BORDER_LIGHT = (226, 232, 240)
BORDER_MID = (203, 213, 225)
TEXT_MAIN = (15, 23, 42)
TEXT_SUB = (71, 85, 105)


def get_font(size, weight='bold'):
    candidates = {
        'black': ["Pretendard-Black.ttf", "Pretendard-ExtraBold.ttf", "malgunbd.ttf"],
        'bold': ["Pretendard-Bold.ttf", "malgunbd.ttf"],
        'semibold': ["Pretendard-SemiBold.ttf", "Pretendard-Bold.ttf", "malgunbd.ttf"],
        'medium': ["Pretendard-Medium.ttf", "malgun.ttf"],
        'regular': ["Pretendard-Regular.ttf", "malgun.ttf"],
    }
    font_paths = [
        r"C:\Windows\Fonts",
        r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts",
        r"d:\097.flutter_project\auto_portfolio\assets\fonts",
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


def draw_pill(draw, cx=None, cy=0, text="", font=None, theme='blue', pad_x=12, height=24, left_x=None, solid=False):
    themes = {
        'blue': {'bg': SAM_BLUE if solid else (239, 246, 255), 'border': SAM_BLUE if solid else (191, 219, 254), 'text': (255, 255, 255) if solid else SAM_BLUE},
        'dark': {'bg': TEXT_MAIN if solid else (241, 245, 249), 'border': TEXT_MAIN if solid else BORDER_MID, 'text': (255, 255, 255) if solid else TEXT_MAIN},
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


def wrap_text(text, font, max_width, draw):
    lines = []
    for para in text.split('\n'):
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


def paste_framed_screen(base_img, draw, src_path, x, y, w, h, crop_bezel=False):
    # Sleek uniform dark bezel frame preserving 100% full uncropped screen!
    im = Image.open(src_path).convert('RGB')
    if crop_bezel:
        im = im.crop((18, 18, im.width - 18, im.height - 18))

    pad = 8
    avail_w, avail_h = w - pad * 2, h - pad * 2
    sc = min(avail_w / im.width, avail_h / im.height)
    iw, ih = int(round(im.width * sc)), int(round(im.height * sc))
    fw, fh = iw + pad * 2, ih + pad * 2
    fx = x + (w - fw) // 2
    fy = y + (h - fh) // 2

    draw.rounded_rectangle([fx, fy, fx + fw, fy + fh], radius=14, fill=(15, 23, 42), outline=(51, 65, 85), width=1)
    res = im.resize((iw, ih), Image.Resampling.LANCZOS)
    mask = Image.new('L', (iw, ih), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=8, fill=255)
    base_img.paste(res, (fx + pad, fy + pad), mask)


def make_slide_06_wireframe():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)

    # 1. AIA+ Gold Standard Header
    draw.line([(100, 48), (1820, 48)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=78, text="06 UI WIREFRAME", font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=26)
    bw_r = draw.textlength("LO-FI TO HI-FI VALIDATION", font=get_font(10.5, 'bold')) + 28
    draw_pill(draw, left_x=1820 - bw_r, cy=78, text="LO-FI TO HI-FI VALIDATION", font=get_font(10.5, 'bold'), theme='blue', solid=True, pad_x=14, height=28)

    f_t = get_font(33, 'bold')
    left_t = "UI Wireframe"
    w_left = draw.textlength(left_t, font=f_t)
    draw.text((100, 118), left_t, font=f_t, fill=TEXT_MAIN)
    sep_x = int(round(100 + w_left + 16))
    draw.line([(sep_x, 124), (sep_x, 150)], fill=BORDER_MID, width=2)
    draw.text((sep_x + 16, 118), "제조 핵심 4대 화면 구조 및 사용성 사전 검증", font=f_t, fill=SAM_BLUE)
    draw.text((100, 166), "수주부터 생산·품질 검사·출하까지 이어지는 제조 비즈니스 로직을 바탕으로 데이터 테이블·입력 폼·현장 작업 뷰의 기본 구조를 사전 검증했습니다.", font=get_font(14.5, 'regular'), fill=TEXT_SUB)

    # 2x2 Clean Editorial Grid (x=100..1820, y=208..972)
    cards = [
        ("01", "수주/견적 관리 테이블",
         "대량 데이터 탐색을 위한 다중 필터링 조건 및 필수 KPI 상단 배치",
         ["상단 4대 핵심 KPI 요약", "상태 칩·통합 검색 필터", "로트·발주처·출고일 테이블"],
         "wf_01_order.png", False),
        ("02", "현장 맞춤형 간이 UI",
         "모바일/태블릿 터치 환경을 고려한 카드형 작업 지시 및 원터치 상태 변경 액션",
         ["할일·작업중·긴급 4단 현황", "우선순위·납기 대형 카드", "장갑 터치 대응 전량완료 CTA"],
         "wf_02_worker.png", False),
        ("03", "품질 검사 등록 폼",
         "휴먼 에러를 방지하는 단계별 입력 폼 구조화 및 유효성 검증 레이아웃",
         ["IQC·PQC·FQC 검사유형 선택", "LOT NO 연동 품목 자동입력", "검사 기준·규정 하단 테이블"],
         "wf_03_qc.png", True),
        ("04", "품질 검사 및 출하 판정",
         "상태값(합격/불합격/보류)에 따른 시각적 배지와 즉각적인 출하 승인 플로우",
         ["출고불가 경고 배너 선노출", "등급·출하가능·배차 배지", "출고대기~배송완료 원스톱"],
         "wf_04_ship.png", False),
    ]

    card_w, card_h = 846, 372
    gap_x, gap_y = 28, 20
    start_x, start_y = 100, 208

    for idx, (num, title, desc, bullets, fn, crop_bz) in enumerate(cards):
        col = idx % 2
        row = idx // 2
        cx = start_x + col * (card_w + gap_x)
        cy = start_y + row * (card_h + gap_y)

        # Card surface
        draw.rounded_rectangle([cx, cy, cx + card_w, cy + card_h], radius=16, fill=CARD_BG, outline=BORDER_LIGHT, width=1)

        # Left uncropped wireframe stage (x = cx+14..cx+580, w=566, h=344)
        stage_x, stage_y, stage_w, stage_h = cx + 14, cy + 14, 566, card_h - 28
        draw.rounded_rectangle([stage_x, stage_y, stage_x + stage_w, stage_y + stage_h], radius=12, fill=(241, 245, 249), outline=BORDER_LIGHT, width=1)
        paste_framed_screen(img, draw, os.path.join(WF_DIR, fn), stage_x + 8, stage_y + 8, stage_w - 16, stage_h - 16, crop_bezel=crop_bz)

        # Right UX Verification Panel (x = cx+596..cx+832, w=236)
        rx = cx + 596
        rw = card_w - 612
        draw_pill(draw, left_x=rx, cy=cy + 36, text=f"WIREFRAME {num}", font=get_font(9.2, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
        draw.text((rx, cy + 62), title, font=get_font(15, 'bold'), fill=TEXT_MAIN)
        draw.line([(rx, cy + 94), (rx + rw, cy + 94)], fill=BORDER_LIGHT, width=1)

        lines = wrap_text(desc, get_font(10.8, 'regular'), rw, draw)
        dy = cy + 108
        for l in lines[:4]:
            draw.text((rx, dy), l, font=get_font(10.8, 'regular'), fill=TEXT_SUB)
            dy += 21

        # Bottom compact checklist box
        bx1, by1, bx2, by2 = rx, cy + 216, rx + rw, cy + card_h - 16
        draw.rounded_rectangle([bx1, by1, bx2, by2], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw.text((bx1 + 14, by1 + 14), "핵심 검증 포인트", font=get_font(9.6, 'bold'), fill=SAM_BLUE_DARK)
        py = by1 + 38
        for b in bullets:
            draw.text((bx1 + 14, py), f"•  {b}", font=get_font(9.8, 'medium'), fill=(51, 65, 85))
            py += 28

    # Footer
    draw.line([(100, 995), (1820, 995)], fill=BORDER_LIGHT, width=1)
    draw.text((100, 1018), "SAM MES & ERP", font=get_font(11.5, 'bold'), fill=SAM_BLUE)
    draw.text((238, 1018), "·   역할별 맞춤 화면 제공 MES · ERP 통합 생산관리 플랫폼", font=get_font(11, 'medium'), fill=(148, 163, 184))
    draw.text((1820, 1018), "PAGE 06 / 12", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')

    out_path = os.path.join(OUT_DIR, "slide_06.png")
    img.save(out_path, quality=95)
    print(f"Generated {out_path}")


if __name__ == "__main__":
    make_slide_06_wireframe()
