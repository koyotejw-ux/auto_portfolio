import os
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\mes_solution"
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

# SAM MES & ERP Signature Palette (matches AIA+ Gold Standard & HT Wallpad Slide 05)
SAM_BLUE = (0, 85, 255)          # #0055FF
SAM_BLUE_DARK = (29, 78, 216)    # #1D4ED8
SAM_TEAL = (13, 148, 136)        # #0D9488
SAM_AMBER = (217, 119, 6)        # #D97706
SAM_CRIMSON = (225, 29, 72)      # #E11D48
BG_LIGHT = (248, 250, 252)       # #F8FAFC
CARD_BG = (255, 255, 255)
STAGE_BG = (248, 250, 252)
BORDER_LIGHT = (226, 232, 240)
BORDER_MID = (203, 213, 225)
TEXT_MAIN = (15, 23, 42)
TEXT_SUB = (71, 85, 105)
TEXT_MUTED = (100, 116, 139)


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
        'teal': {'bg': SAM_TEAL if solid else (240, 253, 250), 'border': SAM_TEAL if solid else (153, 246, 228), 'text': (255, 255, 255) if solid else SAM_TEAL},
        'amber': {'bg': SAM_AMBER if solid else (255, 251, 235), 'border': SAM_AMBER if solid else (253, 230, 138), 'text': (255, 255, 255) if solid else (180, 83, 9)},
        'red': {'bg': SAM_CRIMSON if solid else (255, 241, 242), 'border': SAM_CRIMSON if solid else (254, 205, 211), 'text': (255, 255, 255) if solid else SAM_CRIMSON},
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


def draw_arrow_head(draw, x, y, direction, col, size=6):
    if direction == 'right':
        draw.polygon([(x, y), (x - size * 1.4, y - size), (x - size * 1.4, y + size)], fill=col)
    elif direction == 'left':
        draw.polygon([(x, y), (x + size * 1.4, y - size), (x + size * 1.4, y + size)], fill=col)
    elif direction == 'down':
        draw.polygon([(x, y), (x - size, y - size * 1.4), (x + size, y - size * 1.4)], fill=col)
    elif direction == 'up':
        draw.polygon([(x, y), (x - size, y + size * 1.4), (x + size, y + size * 1.4)], fill=col)


def draw_flow_box(draw, cx, cy, w, h, lines, fill=(255, 255, 255), outline=(148, 163, 184), text_col=TEXT_MAIN, sub_col=TEXT_SUB, radius=12, width=2, bold_first=True, pill=False):
    x1, y1 = cx - w // 2, cy - h // 2
    x2, y2 = cx + w // 2, cy + h // 2
    r = h // 2 if pill else radius
    draw.rounded_rectangle([x1, y1, x2, y2], radius=r, fill=fill, outline=outline, width=width)
    if len(lines) == 1:
        draw.text((cx, cy), lines[0], font=get_font(12, 'bold' if bold_first else 'semibold'), fill=text_col, anchor='mm')
    elif len(lines) == 2:
        draw.text((cx, cy - 11), lines[0], font=get_font(11.8, 'bold'), fill=text_col, anchor='mm')
        draw.text((cx, cy + 12), lines[1], font=get_font(10.2, 'medium'), fill=sub_col, anchor='mm')
    elif len(lines) == 3:
        draw.text((cx, cy - 22), lines[0], font=get_font(11.8, 'bold'), fill=text_col, anchor='mm')
        draw.text((cx, cy + 1), lines[1], font=get_font(10.0, 'semibold'), fill=sub_col, anchor='mm')
        draw.text((cx, cy + 22), lines[2], font=get_font(9.2, 'regular'), fill=TEXT_MUTED, anchor='mm')


def make_slide_04_ia_workflow():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)

    # 1. AIA+ Gold Standard Header
    draw.line([(100, 48), (1820, 48)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=78, text="04 IA & WORKFLOW", font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=26)
    bw_r = draw.textlength("ARCHITECTURE & FLOW", font=get_font(10.5, 'bold')) + 28
    draw_pill(draw, left_x=1820 - bw_r, cy=78, text="ARCHITECTURE & FLOW", font=get_font(10.5, 'bold'), theme='blue', solid=True, pad_x=14, height=28)

    f_t = get_font(33, 'bold')
    left_t = "Information Architecture & Workflow"
    w_left = draw.textlength(left_t, font=f_t)
    draw.text((100, 118), left_t, font=f_t, fill=TEXT_MAIN)
    sep_x = int(round(100 + w_left + 16))
    draw.line([(sep_x, 124), (sep_x, 150)], fill=BORDER_MID, width=2)
    draw.text((sep_x + 16, 118), "역할별 접근 권한 IA 및 수주~출하 엔드투엔드 플로우", font=f_t, fill=SAM_BLUE)
    draw.text((100, 166), "역할(CEO·담당자·작업자)별 접근 권한 정보 구조와 수주·생산·품질 분기·출하·매출 확인까지 이어지는 전체 업무 플로우를 설계했습니다.", font=get_font(14.5, 'regular'), fill=TEXT_SUB)

    # =========================================================
    # LEFT CARD: IA & ACCESS STRUCTURE (x=100, w=744, y=212..962)
    # =========================================================
    lx, ly, lw, lh = 100, 212, 744, 750
    draw.rounded_rectangle([lx, ly, lx + lw, ly + lh], radius=18, fill=CARD_BG, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill(draw, left_x=lx + 26, cy=ly + 34, text="IA & ACCESS STRUCTURE", font=get_font(10, 'bold'), theme='blue', pad_x=11, height=24)
    draw.text((lx + 26 + bw_l + 12, ly + 34), "역할별 접근 권한 (RBAC) 및 모듈 계층 구조", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Inner diagram canvas
    lsx1, lsy1, lsx2, lsy2 = lx + 24, ly + 64, lx + lw - 24, ly + lh - 78
    draw.rounded_rectangle([lsx1, lsy1, lsx2, lsy2], radius=14, fill=STAGE_BG, outline=BORDER_LIGHT, width=1)

    # Root Node: SAM MES & ERP 시스템
    root_cx = (lsx1 + lsx2) // 2
    root_cy = lsy1 + 64
    draw_flow_box(draw, root_cx, root_cy, 250, 56, ["SAM MES & ERP 시스템"], fill=TEXT_MAIN, outline=TEXT_MAIN, text_col=(255, 255, 255), pill=True)

    # 3 Role Columns
    col_w = 208
    col_gap = 18
    total_cols_w = col_w * 3 + col_gap * 2
    c_start_x = root_cx - total_cols_w // 2
    col_cxs = [c_start_x + col_w // 2 + i * (col_w + col_gap) for i in range(3)]

    branch_y = root_cy + 58
    line_col = (148, 163, 184)
    draw.line([(root_cx, root_cy + 28), (root_cx, branch_y)], fill=line_col, width=2)
    draw.line([(col_cxs[0], branch_y), (col_cxs[2], branch_y)], fill=line_col, width=2)

    roles_data = [
        {
            "theme_col": SAM_BLUE,
            "fill": (239, 246, 255),
            "border": (147, 197, 253),
            "tier1": ["CEO", "전체 권한", "경영 총괄 · 전사 승인"],
            "tier2": ["CEO 대시보드", "경영 현황 · KPI · 결재"],
            "tier3": ["전체 모듈 접근", "모든 메뉴 · 전체 데이터"],
        },
        {
            "theme_col": SAM_TEAL,
            "fill": (240, 253, 250),
            "border": (94, 234, 212),
            "tier1": ["담당자", "역할별 권한", "영업·생산·품질·자재·회계"],
            "tier2": ["담당자 대시보드", "담당 업무 현황 중심"],
            "tier3": ["담당 모듈 접근", "판매·생산·품질·자재·회계"],
        },
        {
            "theme_col": SAM_AMBER,
            "fill": (255, 251, 235),
            "border": (252, 211, 77),
            "tier1": ["작업자 / 생산자", "제한 권한", "현장 태블릿·모바일 최적화"],
            "tier2": ["작업자 전용 화면", "내 작업 지시 중심"],
            "tier3": ["작업 기능 접근", "작업 시작 · 완료 · 불량 보고"],
        },
    ]

    t1_cy = branch_y + 72
    t2_cy = t1_cy + 150
    t3_cy = t2_cy + 148

    for idx, rd in enumerate(roles_data):
        cx = col_cxs[idx]
        # Vertical connector from branch bar to tier 1
        draw.line([(cx, branch_y), (cx, t1_cy - 44)], fill=line_col, width=2)
        draw_arrow_head(draw, cx, t1_cy - 44, 'down', line_col, size=5)

        # Tier 1: Role card (colored tint)
        draw_flow_box(draw, cx, t1_cy, col_w, 86, rd["tier1"], fill=rd["fill"], outline=rd["theme_col"], text_col=rd["theme_col"], sub_col=TEXT_MAIN, radius=13, width=2)

        # Connector Tier 1 -> Tier 2
        draw.line([(cx, t1_cy + 43), (cx, t2_cy - 40)], fill=line_col, width=2)
        draw_arrow_head(draw, cx, t2_cy - 40, 'down', line_col, size=5)

        # Tier 2: Dashboard card
        draw_flow_box(draw, cx, t2_cy, col_w, 78, rd["tier2"], fill=CARD_BG, outline=rd["border"], text_col=TEXT_MAIN, sub_col=TEXT_SUB, radius=12, width=2)

        # Connector Tier 2 -> Tier 3
        draw.line([(cx, t2_cy + 39), (cx, t3_cy - 40)], fill=line_col, width=2)
        draw_arrow_head(draw, cx, t3_cy - 40, 'down', line_col, size=5)

        # Tier 3: Module Access card
        draw_flow_box(draw, cx, t3_cy, col_w, 78, rd["tier3"], fill=CARD_BG, outline=BORDER_MID, text_col=TEXT_MAIN, sub_col=TEXT_SUB, radius=12, width=2)

    # Bottom insight strip inside Left Card
    draw.rounded_rectangle([lx + 24, ly + lh - 64, lx + lw - 24, ly + lh - 18], radius=10, fill=(239, 246, 255), outline=(191, 219, 254), width=1)
    draw.text((lx + lw // 2, ly + lh - 41), "역할(RBAC)에 따라 노출 메뉴와 대시보드를 자동 분리해 현장 인지 부하 및 오조작 리스크를 차단", font=get_font(11.2, 'bold'), fill=SAM_BLUE_DARK, anchor='mm')

    # =========================================================
    # RIGHT CARD: ORDER-TO-SHIP WORKFLOW (x=868, w=952, y=212..962)
    # =========================================================
    rx, ry, rw, rh = 868, 212, 952, 750
    draw.rounded_rectangle([rx, ry, rx + rw, ry + rh], radius=18, fill=CARD_BG, outline=BORDER_LIGHT, width=1)
    bw_rc = draw_pill(draw, left_x=rx + 26, cy=ry + 34, text="ORDER-TO-SHIP WORKFLOW", font=get_font(10, 'bold'), theme='teal', pad_x=11, height=24)
    draw.text((rx + 26 + bw_rc + 12, ry + 34), "수주 기반 생산·품질·출하 End-to-End 비즈니스 플로우", font=get_font(13, 'bold'), fill=TEXT_MAIN, anchor='lm')

    # Inner workflow canvas
    rsx1, rsy1, rsx2, rsy2 = rx + 24, ry + 64, rx + rw - 24, ry + rh - 78
    draw.rounded_rectangle([rsx1, rsy1, rsx2, rsy2], radius=14, fill=STAGE_BG, outline=BORDER_LIGHT, width=1)

    # 5 clean columns inside right stage (width = 904px)
    # Col 0: 로그인 (top-left) -> Col 1 (x1): 대시보드/견적/수주/작업지시 -> Col 2 (x2): 검사요청/생산실적/작업시작
    # -> Col 3 (x3): 품질검사/검사결과/합격판단(Diamond) -> Col 4/5 (x4, x5): Y 출하지시->출하완료->매출/수금 | N 부적합->재작업->재검사
    bw_n, bh_n = 128, 60
    c0x = rsx1 + 78       # 로그인
    c1x = rsx1 + 226      # 대시보드 -> 견적 -> 수주 -> 작업지시
    c2x = rsx1 + 382      # 검사요청 <- 생산실적 <- 작업시작
    c3x = rsx1 + 542      # 품질검사 -> 검사결과 -> [합격여부?]
    c4x = rsx1 + 706      # 출하지시 / 부적합등록
    c5x = rsx1 + 836      # 출하완료·매출 / 재작업·재검사 (wait: let's fit 3 nodes cleanly on right!)

    # Better spacing: make boxes slightly more compact (w=118) so all 6 columns fit with generous crisp arrows!
    bw_n, bh_n = 114, 58
    xs = [
        rsx1 + 62,   # 0: 로그인 (w=92 pill)
        rsx1 + 190,  # 1: 역할별 대시보드 / 견적 / 수주 / 작업지시
        rsx1 + 332,  # 2: 검사 요청 / 생산 실적 / 작업 시작
        rsx1 + 474,  # 3: 품질검사 / 검사결과 / 합격판단(Diamond)
        rsx1 + 628,  # 4: 출하지시 / 부적합등록
        rsx1 + 754,  # 5: 출하완료 / 재작업지시
        rsx1 + 858,  # 6: 매출/수금 / 재검사 (wait: 754+57=811, 858-57=801 overlaps!)
    ]
    # Let's compute exact non-overlapping 6-column x coordinates across 904px (rsx1..rsx2):
    # Col 1 (로그인 above 대시보드, or 6 columns total!):
    # Placing `로그인` at TOP of Col 1 and 4 steps below, OR 6 columns with w=116, gap=26:
    # 6 * 116 + 5 * 26 = 696 + 130 = 826px -> fits inside 904px with 39px margin on each side!!
    # Let's check:
    # Col 1: 로그인 (row 0) -> 역할별 대시보드 (row 1) -> 견적 확인 (row 2) -> 수주 확정 (row 3) -> 작업지시 생성 (row 4)
    # Col 2: 검사 요청 (row 1) <- 생산 실적 등록 (row 2) <- 작업자 작업 시작 (row 3) [arrow from 작업지시 생성 row 4 up to Col 2 row 3!]
    # Col 3: 품질검사 진행 (row 1) -> 검사 결과 등록 (row 2) -> ◇ 합격 여부 판단? (row 3)
    # Col 4: 출하 지시 (row 1, Y)  |  부적합 등록 (row 4, N)
    # Col 5: 출하 완료 (row 1, Y)  |  재작업 지시 (row 4, N)
    # Col 6: 매출/수금 확인 (row 1, Y) | 재검사 (row 4, N)
    # OH!! THAT 6-COLUMN GRID IS MATHEMATICALLY PERFECT!! Zero overlaps, huge readable text, ultra-clean routing!

    nw, nh = 122, 56
    gap_c = 24
    grid_w = nw * 6 + gap_c * 5  # 732 + 120 = 852px (fits inside 904px with 26px margin each side!)
    x0 = rsx1 + (rsx2 - rsx1 - grid_w) // 2 + nw // 2
    col_x = [x0 + i * (nw + gap_c) for i in range(6)]

    row_y = [
        rsy1 + 52,   # Row 0: 로그인
        rsy1 + 148,  # Row 1: 대시보드 / 검사요청 / 품질검사 / 출하지시 / 출하완료 / 매출·수금
        rsy1 + 258,  # Row 2: 견적확인 / 생산실적 / 검사결과
        rsy1 + 368,  # Row 3: 수주확정 / 작업시작 / ◇ 합격여부판단?
        rsy1 + 498,  # Row 4: 작업지시생성 / (N) 부적합등록 / 재작업지시 / 재검사
    ]

    arw = (148, 163, 184)
    blue_arw = SAM_BLUE
    red_arw = SAM_CRIMSON

    # --- ARROWS FIRST (behind boxes) ---
    # Col 0 vertical down: Row 0 -> 1 -> 2 -> 3 -> 4
    for r in range(4):
        draw.line([(col_x[0], row_y[r] + nh // 2), (col_x[0], row_y[r + 1] - nh // 2 - 2)], fill=arw, width=2)
        draw_arrow_head(draw, col_x[0], row_y[r + 1] - nh // 2 - 2, 'down', arw, size=5)

    # Col 0 Row 4 (작업지시 생성) -> right & up -> Col 1 Row 3 (작업자 작업 시작)
    draw.line([(col_x[0] + nw // 2, row_y[4]), (col_x[1], row_y[4]), (col_x[1], row_y[3] + nh // 2 + 2)], fill=arw, width=2)
    draw_arrow_head(draw, col_x[1], row_y[3] + nh // 2 + 2, 'up', arw, size=5)

    # Col 1 vertical up: Row 3 -> 2 -> 1
    for r in [3, 2]:
        draw.line([(col_x[1], row_y[r] - nh // 2), (col_x[1], row_y[r - 1] + nh // 2 + 2)], fill=arw, width=2)
        draw_arrow_head(draw, col_x[1], row_y[r - 1] + nh // 2 + 2, 'up', arw, size=5)

    # Col 1 Row 1 (검사 요청) -> right -> Col 2 Row 1 (품질검사 진행)
    draw.line([(col_x[1] + nw // 2, row_y[1]), (col_x[2] - nw // 2 - 2, row_y[1])], fill=arw, width=2)
    draw_arrow_head(draw, col_x[2] - nw // 2 - 2, row_y[1], 'right', arw, size=5)

    # Col 2 vertical down: Row 1 -> 2 -> 3 (Diamond top at row_y[3] - 46)
    draw.line([(col_x[2], row_y[1] + nh // 2), (col_x[2], row_y[2] - nh // 2 - 2)], fill=arw, width=2)
    draw_arrow_head(draw, col_x[2], row_y[2] - nh // 2 - 2, 'down', arw, size=5)
    draw.line([(col_x[2], row_y[2] + nh // 2), (col_x[2], row_y[3] - 48)], fill=arw, width=2)
    draw_arrow_head(draw, col_x[2], row_y[3] - 48, 'down', arw, size=5)

    # Y Branch (Blue): Diamond right tip (col_x[2]+68, row_y[3]) -> right -> up -> Col 3 Row 1 (출하 지시)
    mid_y_x = col_x[2] + 74
    draw.line([(col_x[2] + 68, row_y[3]), (mid_y_x, row_y[3]), (mid_y_x, row_y[1]), (col_x[3] - nw // 2 - 2, row_y[1])], fill=blue_arw, width=2)
    draw_arrow_head(draw, col_x[3] - nw // 2 - 2, row_y[1], 'right', blue_arw, size=5)
    draw_pill(draw, cx=mid_y_x, cy=row_y[2] + 34, text="Y · 합격", font=get_font(8.8, 'bold'), theme='blue', solid=True, pad_x=7, height=20)

    # Y Horizontal chain: Col 3 -> Col 4 -> Col 5 (Row 1)
    for c in [3, 4]:
        draw.line([(col_x[c] + nw // 2, row_y[1]), (col_x[c + 1] - nw // 2 - 2, row_y[1])], fill=blue_arw, width=2)
        draw_arrow_head(draw, col_x[c + 1] - nw // 2 - 2, row_y[1], 'right', blue_arw, size=5)

    # N Branch (Crimson): Diamond bottom tip (col_x[2], row_y[3]+46) -> down to Row 4 -> right -> Col 3 Row 4 (부적합 등록)
    draw.line([(col_x[2], row_y[3] + 46), (col_x[2], row_y[4]), (col_x[3] - nw // 2 - 2, row_y[4])], fill=red_arw, width=2)
    draw_arrow_head(draw, col_x[3] - nw // 2 - 2, row_y[4], 'right', red_arw, size=5)
    draw_pill(draw, cx=col_x[2] + 38, cy=row_y[3] + 66, text="N · 불합격", font=get_font(8.8, 'bold'), theme='red', solid=True, pad_x=7, height=18)

    # N Horizontal chain: Col 3 -> Col 4 -> Col 5 (Row 4)
    for c in [3, 4]:
        draw.line([(col_x[c] + nw // 2, row_y[4]), (col_x[c + 1] - nw // 2 - 2, row_y[4])], fill=red_arw, width=2)
        draw_arrow_head(draw, col_x[c + 1] - nw // 2 - 2, row_y[4], 'right', red_arw, size=5)

    # --- NODES ---
    # Start pill: 로그인
    draw_flow_box(draw, col_x[0], row_y[0], 112, 46, ["로그인"], fill=TEXT_MAIN, outline=TEXT_MAIN, text_col=(255, 255, 255), pill=True)

    # Col 0 steps
    draw_flow_box(draw, col_x[0], row_y[1], nw, nh, ["역할별 대시보드", "진입"], fill=(239, 246, 255), outline=SAM_BLUE, text_col=SAM_BLUE_DARK, sub_col=SAM_BLUE_DARK)
    draw_flow_box(draw, col_x[0], row_y[2], nw, nh, ["견적 확인"], outline=BORDER_MID)
    draw_flow_box(draw, col_x[0], row_y[3], nw, nh, ["수주 확정"], outline=BORDER_MID)
    draw_flow_box(draw, col_x[0], row_y[4], nw, nh, ["작업지시 생성"], outline=SAM_BLUE, text_col=TEXT_MAIN)

    # Col 1 steps (Production)
    draw_flow_box(draw, col_x[1], row_y[3], nw, nh, ["작업자", "작업 시작"], outline=SAM_TEAL, fill=(240, 253, 250), text_col=SAM_TEAL, sub_col=TEXT_MAIN)
    draw_flow_box(draw, col_x[1], row_y[2], nw, nh, ["생산 실적 등록"], outline=BORDER_MID)
    draw_flow_box(draw, col_x[1], row_y[1], nw, nh, ["검사 요청"], outline=BORDER_MID)

    # Col 2 steps (QC)
    draw_flow_box(draw, col_x[2], row_y[1], nw, nh, ["품질검사 진행"], outline=BORDER_MID)
    draw_flow_box(draw, col_x[2], row_y[2], nw, nh, ["검사 결과 등록"], outline=BORDER_MID)

    # Diamond decision node: 합격 여부 판단?
    dx, dy = col_x[2], row_y[3]
    dw_d, dh_d = 68, 46
    draw.polygon([(dx, dy - dh_d), (dx + dw_d, dy), (dx, dy + dh_d), (dx - dw_d, dy)], fill=(255, 255, 255), outline=SAM_CRIMSON, width=2)
    draw.text((dx, dy - 10), "합격 여부", font=get_font(10.8, 'bold'), fill=SAM_CRIMSON, anchor='mm')
    draw.text((dx, dy + 10), "판단?", font=get_font(10.8, 'bold'), fill=SAM_CRIMSON, anchor='mm')

    # Y Branch nodes (Shipment -> Revenue)
    draw_flow_box(draw, col_x[3], row_y[1], nw, nh, ["출하 지시"], fill=(239, 246, 255), outline=SAM_BLUE, text_col=SAM_BLUE_DARK)
    draw_flow_box(draw, col_x[4], row_y[1], nw, nh, ["출하 완료"], fill=(239, 246, 255), outline=SAM_BLUE, text_col=SAM_BLUE_DARK)
    draw_flow_box(draw, col_x[5], row_y[1], nw, nh, ["매출/수금 확인"], fill=TEXT_MAIN, outline=TEXT_MAIN, text_col=(255, 255, 255), pill=True)

    # N Branch nodes (Non-conformance -> Rework -> Re-inspection)
    draw_flow_box(draw, col_x[3], row_y[4], nw, nh, ["부적합 등록"], fill=(255, 241, 242), outline=SAM_CRIMSON, text_col=SAM_CRIMSON)
    draw_flow_box(draw, col_x[4], row_y[4], nw, nh, ["재작업 지시"], fill=(255, 241, 242), outline=SAM_CRIMSON, text_col=SAM_CRIMSON)
    draw_flow_box(draw, col_x[5], row_y[4], nw, nh, ["재검사"], fill=(255, 241, 242), outline=SAM_CRIMSON, text_col=SAM_CRIMSON)

    # Clean floating UX Philosophy callout inside the open middle-right area (Col 3..5, Row 2..3)
    note_x1, note_y1 = col_x[3] - nw // 2 + 24, row_y[2] - 16
    note_x2, note_y2 = col_x[5] + nw // 2, row_y[3] + 44
    draw.rounded_rectangle([note_x1, note_y1, note_x2, note_y2], radius=14, fill=(255, 255, 255), outline=(191, 219, 254), width=1)
    draw_pill(draw, left_x=note_x1 + 18, cy=note_y1 + 26, text="END-TO-END UX DESIGN", font=get_font(9.2, 'bold'), theme='blue', pad_x=9, height=20)
    note_lines = [
        "단순 생산 실적 등록 화면이 아니라,",
        "수주 이후 생산 실행 · 품질 판정(합격/부적합 분기) ·",
        "출하 · 매출/수금 확인까지 이어지는 전체 업무 맥락을",
        "기준으로 엔드투엔드 비즈니스 프로세스를 설계했습니다."
    ]
    ny = note_y1 + 50
    for nl in note_lines:
        draw.text((note_x1 + 18, ny), nl, font=get_font(10.8, 'medium'), fill=(51, 65, 85))
        ny += 23

    # Bottom insight strip inside Right Card
    draw.rounded_rectangle([rx + 24, ry + rh - 64, rx + rw - 24, ry + rh - 18], radius=10, fill=(240, 253, 250), outline=(153, 246, 228), width=1)
    draw.text((rx + rw // 2, ry + rh - 41), "품질 판정(Y/N) 예외 분기까지 단일 프로세스로 통합해 생산·품질·출하·회계 간 데이터 단절을 해소", font=get_font(11.2, 'bold'), fill=SAM_TEAL, anchor='mm')

    # Footer
    draw.line([(100, 995), (1820, 995)], fill=BORDER_LIGHT, width=1)
    draw.text((100, 1018), "SAM MES & ERP", font=get_font(11.5, 'bold'), fill=SAM_BLUE)
    draw.text((238, 1018), "·   역할별 맞춤 화면 제공 MES · ERP 통합 생산관리 플랫폼", font=get_font(11, 'medium'), fill=(148, 163, 184))
    draw.text((1820, 1018), "PAGE 04 / 12", font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')

    out_path = os.path.join(OUT_DIR, "slide_04.png")
    img.save(out_path, quality=95)
    print(f"Generated {out_path}")


if __name__ == "__main__":
    make_slide_04_ia_workflow()
