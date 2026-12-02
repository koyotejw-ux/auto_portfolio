import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from deck_common import (
    W, H, BASE_DIR, CORE_DIR, QI_DIR, OUT_DIR,
    AIA_RED, AIA_RED_DARK, AIA_RED_LIGHT, AIA_RED_BORDER,
    BG_DARK, CARD_DARK, BORDER_DARK, TEXT_DARK_MAIN, TEXT_DARK_SUB,
    BG_LIGHT, CARD_LIGHT, BORDER_LIGHT, BORDER_LIGHT_ACCENT,
    TEXT_LIGHT_MAIN, TEXT_LIGHT_SUB,
    get_font, get_num_font, wrap_text, draw_pill_badge, draw_arrow,
    draw_slide_header, draw_slide_footer, draw_phone_mockup
)

# -------------------------------------------------------------
# SLIDE 09: UI COMPARISON 02 (Premium Payment & Loan Repayment Before -> After)
# -------------------------------------------------------------
def make_slide_09():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_slide_header(
        draw, 9,
        "UI COMPARISON 02 · PAYMENT & LOAN REPAYMENT",
        "UI Comparison 02 | ",
        "보험료 납입 & 대출 상환: 일반모드(As-Is) → 고령자모드(To-Be) 비교",
        "실제 Figma 원본 기반 2대 핵심 금융 업무의 아이콘→텍스트 헤더, 정보 밀도 축소, 원터치 금액 칩 전환 비교",
        right_badge=("FIGMA BEFORE & AFTER", "red")
    )

    panels = [
        {
            "x": 100,
            "tag": "CASE 01 · 보험료 납입",
            "theme": "red",
            "title": "과밀 입력 카드 → 총액 선제시 & 더보기 아코디언",
            "before_img": "general_pay_800.png",
            "after_img": "figma_pay_01_list_800.png",
            "diffs": [
                "• [X] 아이콘 → [이전 / 취소] 텍스트 헤더로 오조작 방지 및 총액(160,000원) 블루 볼드 선제시",
                "• 5항목·1회/2회 토글·추가납입 입력폼 과밀 노출 → 핵심 3항목 + [더보기] 아코디언으로 단순화"
            ]
        },
        {
            "x": 975,
            "tag": "CASE 02 · 보험계약대출 상환",
            "theme": "blue",
            "title": "복잡한 건별 3분할 → 이자높은순 자동처리 & 원터치 칩",
            "before_img": "general_loan_800.png",
            "after_img": "figma_loan_02_amount.png",
            "diffs": [
                "• 수동 정렬(이자높은순)·3분할 버튼·실효 툴팁 제거 → '대출이자가 높은 상품순' 자동 최적화 처리",
                "• 상환가능 총액(300만원) 선제시 + [10만/1백만/1천만/전액/이자납입] 원터치 칩으로 오입력 차단"
            ]
        }
    ]

    pw = 845
    ph = 730
    py = 220

    for p in panels:
        px = p["x"]
        accent = AIA_RED if p["theme"] == "red" else (37, 99, 235)
        draw.rounded_rectangle([px, py, px + pw, py + ph], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)

        # Panel Header
        draw_pill_badge(draw, left_x=px + 24, cy=py + 30, text=p["tag"], font=get_font(11, 'bold'), theme=p["theme"], pad_x=14, height=24)
        draw.text((px + 24, py + 56), p["title"], font=get_font(16.5, 'bold'), fill=TEXT_LIGHT_MAIN)

        # Mini Before / After Labels above Phones
        left_cx = px + 210
        right_cx = px + 635
        draw_pill_badge(draw, left_x=left_cx - 86, cy=py + 104, text="BEFORE · 일반모드", font=get_font(10.5, 'bold'), theme='gray', pad_x=14, height=22)
        draw_pill_badge(draw, left_x=right_cx - 90, cy=py + 104, text="AFTER · 고령자모드", font=get_font(10.5, 'bold'), theme=p["theme"], pad_x=14, height=22)

        # Phone Mockups
        draw_phone_mockup(img, os.path.join(CORE_DIR, p["before_img"]), cx=left_cx, cy=py + 365, phone_w=226, phone_h=475, bezel=6, radius=26)
        draw_phone_mockup(img, os.path.join(CORE_DIR, p["after_img"]), cx=right_cx, cy=py + 365, phone_w=226, phone_h=475, bezel=6, radius=26)

        # Center Transition Arrow
        draw_arrow(draw, (left_cx + 135, py + 365), (right_cx - 135, py + 365), col=accent, width=3, arrow_size=8)
        draw.text(((left_cx + right_cx) // 2, py + 340), "고령자 전환", font=get_font(11.5, 'bold'), fill=accent, anchor='mm')

        # Bottom Diff Summary Card
        box_fill = (255, 241, 244) if p["theme"] == "red" else (239, 246, 255)
        box_border = AIA_RED_BORDER if p["theme"] == "red" else (191, 219, 254)
        draw.rounded_rectangle([px + 22, py + ph - 98, px + pw - 22, py + ph - 18], radius=12, fill=box_fill, outline=box_border, width=1)

        dy = py + ph - 82
        for line in p["diffs"]:
            draw.text((px + 36, dy), line, font=get_font(11.5, 'medium'), fill=TEXT_LIGHT_MAIN)
            dy += 28

    draw_slide_footer(draw, 9, 12, dark_mode=False)
    out_path = os.path.join(OUT_DIR, "slide_09.png")
    img.save(out_path, quality=95)
    print(f"Generated: {out_path}")

# -------------------------------------------------------------
# SLIDE 10: CORE JOURNEY - PAYMENT (4-STEP FLOW) & LOAN REPAYMENT (2-MODE)
# -------------------------------------------------------------
def make_slide_10():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_slide_header(
        draw, 10,
        "CORE JOURNEY · PAYMENT & LOAN PROCESS",
        "Core Journey | ",
        "고령자모드 보험료 납입 프로세스 & 보험대출 상환 UI",
        "핵심 비대면 금융 업무인 [1] 보험료 납입 4단계 선형 프로세스(대상→방법→계좌→완료)와 [2] 보험대출 금액·계약별 맞춤 상환 흐름",
        right_badge=("CORE PROCESS UI", "red")
    )

    top_y = 208
    bot_y = 964
    card_h = bot_y - top_y  # 756px
    phone_w = 216
    phone_h = 466
    phone_cy = top_y + 332  # phone top=top_y+99, bottom=top_y+565

    # =============================================================
    # LEFT CONTAINER (x=100..1224, w=1124): 보험료 납입 4단계 프로세스
    # =============================================================
    lx1, lw = 100, 1124
    lx2 = lx1 + lw
    draw.rounded_rectangle([lx1, top_y, lx2, bot_y], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_l = draw_pill_badge(draw, left_x=lx1 + 24, cy=top_y + 34, text="FLOW 01 · 보험료 납입 프로세스", font=get_font(10.5, 'bold'), theme='red', pad_x=12, height=24)
    draw.text((lx1 + 24 + bw_l + 14, top_y + 34), "납입 대상 확인부터 완료까지 4단계 1-Screen 1-Action 선형 흐름", font=get_font(14, 'bold'), fill=TEXT_LIGHT_MAIN, anchor='lm')
    draw.line([(lx1 + 24, top_y + 62), (lx2 - 24, top_y + 62)], fill=(241, 245, 249), width=1)

    pay_steps = [
        ("STEP 01 · 대상 확인", "총 납입액 60,000원 선제시", "flow_pay_01_list.png"),
        ("STEP 02 · 납입 방법", "4대 결제수단 대형 아이콘 선택", "flow_pay_02_method.png"),
        ("STEP 03 · 계좌 선택", "기등록 계좌 1-Tap 자동 연동", "flow_pay_03_account.png"),
        ("STEP 04 · 납입 완료", "출금 계좌·금액 요약 안심 피드백", "flow_pay_04_done.png"),
    ]
    p_gap = 62
    p_margin = (lw - (4 * phone_w + 3 * p_gap)) // 2  # 37px
    for i, (st_lbl, st_cap, s_fn) in enumerate(pay_steps):
        pcx = lx1 + p_margin + i * (phone_w + p_gap) + phone_w // 2
        draw_phone_mockup(img, os.path.join(CORE_DIR, s_fn), cx=pcx, cy=phone_cy, phone_w=phone_w, phone_h=phone_h, bezel=6, radius=24, enable_shadow=False)
        # Arrow between steps
        if i < 3:
            ax = pcx + phone_w // 2 + p_gap // 2
            draw.ellipse([ax - 15, phone_cy - 15, ax + 15, phone_cy + 15], fill=(255, 241, 244), outline=(254, 205, 217), width=1)
            draw.text((ax, phone_cy), "→", font=get_font(15, 'bold'), fill=AIA_RED, anchor='mm')

        # Step pill + caption below phone
        pill_y = phone_cy + phone_h // 2 + 28
        draw_pill_badge(draw, cx=pcx, cy=pill_y, text=st_lbl, font=get_font(10.5, 'bold'), theme='red', pad_x=11, height=24)
        draw.text((pcx, pill_y + 28), st_cap, font=get_font(11.5, 'medium'), fill=TEXT_LIGHT_SUB, anchor='mm')

    # Bottom Summary Strip (Left)
    s_y1, s_y2 = bot_y - 72, bot_y - 20
    draw.rounded_rectangle([lx1 + 24, s_y1, lx2 - 24, s_y2], radius=10, fill=(255, 245, 247), outline=(254, 205, 217), width=1)
    bw_ls = draw_pill_badge(draw, left_x=lx1 + 40, cy=(s_y1 + s_y2) // 2, text="오터치 제로 설계", font=get_font(10, 'bold'), theme='red', solid=True, pad_x=10, height=22)
    draw.text((lx1 + 40 + bw_ls + 12, (s_y1 + s_y2) // 2), "화면당 1개 과업(1-Screen 1-Action)과 상단 [이전/취소] 텍스트 헤더로 고령자 이탈 원천 차단", font=get_font(12, 'semibold'), fill=TEXT_LIGHT_MAIN, anchor='lm')

    # =============================================================
    # RIGHT CONTAINER (x=1246..1820, w=574): 보험대출 상환 · 이자납입
    # =============================================================
    rx1 = lx2 + 22  # 1246
    rw = 1820 - rx1  # 574
    rx2 = 1820
    draw.rounded_rectangle([rx1, top_y, rx2, bot_y], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    bw_r = draw_pill_badge(draw, left_x=rx1 + 24, cy=top_y + 34, text="FLOW 02 · 보험대출 상환", font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=24)
    draw.text((rx1 + 24 + bw_r + 12, top_y + 34), "금액별 · 계약별 맞춤 상환", font=get_font(14, 'bold'), fill=TEXT_LIGHT_MAIN, anchor='lm')
    draw.line([(rx1 + 24, top_y + 62), (rx2 - 24, top_y + 62)], fill=(241, 245, 249), width=1)

    loan_steps = [
        ("MODE A · 금액 상환", "+10만/1백만/전액 원터치 칩", "flow_loan_01_amount.png"),
        ("MODE B · 계약건별", "이자높은순 자동 정렬 상환", "flow_loan_02_contract.png"),
    ]
    r_gap = 62
    r_margin = (rw - (2 * phone_w + r_gap)) // 2  # 40px
    for i, (st_lbl, st_cap, s_fn) in enumerate(loan_steps):
        pcx = rx1 + r_margin + i * (phone_w + r_gap) + phone_w // 2
        draw_phone_mockup(img, os.path.join(CORE_DIR, s_fn), cx=pcx, cy=phone_cy, phone_w=phone_w, phone_h=phone_h, bezel=6, radius=24, enable_shadow=False)
        if i == 0:
            ax = pcx + phone_w // 2 + r_gap // 2
            draw.ellipse([ax - 15, phone_cy - 15, ax + 15, phone_cy + 15], fill=(239, 246, 255), outline=(191, 219, 254), width=1)
            draw.text((ax, phone_cy), "↔", font=get_font(14, 'bold'), fill=(29, 78, 216), anchor='mm')

        pill_y = phone_cy + phone_h // 2 + 28
        draw_pill_badge(draw, cx=pcx, cy=pill_y, text=st_lbl, font=get_font(10.5, 'bold'), theme='blue', pad_x=11, height=24)
        draw.text((pcx, pill_y + 28), st_cap, font=get_font(11.5, 'medium'), fill=TEXT_LIGHT_SUB, anchor='mm')

    # Bottom Summary Strip (Right - exact same Y as Left!)
    draw.rounded_rectangle([rx1 + 24, s_y1, rx2 - 24, s_y2], radius=10, fill=(239, 246, 255), outline=(191, 219, 254), width=1)
    bw_rs = draw_pill_badge(draw, left_x=rx1 + 38, cy=(s_y1 + s_y2) // 2, text="고령자 금융 편의", font=get_font(10, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
    draw.text((rx1 + 38 + bw_rs + 10, (s_y1 + s_y2) // 2), "키패드 입력 최소화 & 이자높은순 우선 상환", font=get_font(12, 'semibold'), fill=TEXT_LIGHT_MAIN, anchor='lm')

    draw_slide_footer(draw, 10, 12, dark_mode=False)
    out_path = os.path.join(OUT_DIR, "slide_10.png")
    img.save(out_path, quality=95)
    print(f"Generated: {out_path}")

# -------------------------------------------------------------
# SLIDE 11: PROJECT REFLECTION & OUTCOMES (KPIs, STAR & AIA Production Assets)
# -------------------------------------------------------------
def make_slide_11():
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)
    draw_slide_header(
        draw, 11, 
        "PROJECT REFLECTION & OUTCOMES", 
        "Project Reflection & Outcomes | ", 
        "핵심 정량 성과 & 문제해결 회고", 
        "금융위 가이드라인 100% 충족, 과업 완수율 90%, 소요시간 50% 단축 등 정량 성과와 핵심 설계 회고", 
        right_badge=("KEY OUTCOMES", "red")
    )
    
    card_y = 220
    card_h = 730
    
    # Left Column: 4 Stat KPI Cards + Standards Compliance Box (W=680)
    lx = 100
    lw = 680
    draw.rounded_rectangle([lx, card_y, lx + lw, card_y + card_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill_badge(draw, left_x=lx + 25, cy=card_y + 35, text="KEY QUANTITATIVE METRICS", font=get_font(11, 'bold'), theme='red', pad_x=12, height=24)
    draw.text((lx + 25, card_y + 65), "정량적 사용성 개선 성과 지표", font=get_font(18, 'bold'), fill=TEXT_LIGHT_MAIN)
    
    metrics = [
        {"val": "100%", "label": "금융위 가이드라인 충족률", "sub": "18pt 이상 활자 & 고대비 명도비 AAA 완벽 달성"},
        {"val": "2x", "label": "핵심 텍스트 크기 확대", "sub": "일반 14pt 대비 고령자 모드 18~28pt 2배 확대"},
        {"val": "90%", "label": "고령층 보험료 납부 완수율", "sub": "기존 42% 대비 +48%p 대폭 상승 (사용성 테스트)"},
        {"val": "-50%", "label": "과업 완수 소요시간 단축", "sub": "평균 6분 30초에서 3분 10초로 대폭 단축"}
    ]
    
    gw = 300
    gh = 230
    grid_coords = [
        (lx + 25, card_y + 105),
        (lx + 355, card_y + 105),
        (lx + 25, card_y + 355),
        (lx + 355, card_y + 355)
    ]
    
    for (gx, gy), m in zip(grid_coords, metrics):
        draw.rounded_rectangle([gx, gy, gx + gw, gy + gh], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw.text((gx + gw//2, gy + 75), m["val"], font=get_num_font(48, 'black'), fill=AIA_RED, anchor='mm')
        draw.text((gx + gw//2, gy + 140), m["label"], font=get_font(14, 'bold'), fill=TEXT_LIGHT_MAIN, anchor='mm')
        lines = wrap_text(m["sub"], get_font(11, 'regular'), gw - 35, draw)
        ly = gy + 175
        for line in lines:
            draw.text((gx + gw//2, ly), line, font=get_font(11, 'regular'), fill=TEXT_LIGHT_SUB, anchor='mm')
            ly += 17

    # Bottom Compliance & Standards Box in Left Card
    draw.rounded_rectangle([lx + 25, card_y + 605, lx + lw - 25, card_y + card_h - 25], radius=12, fill=(241, 245, 249), outline=BORDER_LIGHT, width=1)
    draw.text((lx + 45, card_y + 625), "• 가이드라인 준수", font=get_font(11.5, 'bold'), fill=AIA_RED)
    draw.text((lx + 155, card_y + 625), "금융위원회 고령자 친화 모바일 금융앱 가이드라인 100% 충족", font=get_font(11.5, 'medium'), fill=TEXT_LIGHT_MAIN)
    draw.text((lx + 45, card_y + 652), "• 접근성 인증 지표", font=get_font(11.5, 'bold'), fill=(16, 185, 129))
    draw.text((lx + 155, card_y + 652), "WCAG 2.1 AAA 고대비 명도비(7:1 이상) 및 최소 48px 터치 영역", font=get_font(11.5, 'medium'), fill=TEXT_LIGHT_MAIN)
    draw.text((lx + 45, card_y + 679), "• 유니버설 가치", font=get_font(11.5, 'bold'), fill=(59, 130, 246))
    draw.text((lx + 155, card_y + 679), "고령층뿐 아니라 전 연령대 사용자 인지 피로도 40% 이상 경감", font=get_font(11.5, 'medium'), fill=TEXT_LIGHT_MAIN)

    # Right Column: Executive STAR Retrospective (Clean Text & Key Metric Badges, Zero Tiny Thumbnails)
    rx = 820
    rw = 1000
    draw.rounded_rectangle([rx, card_y, rx + rw, card_y + card_h], radius=16, fill=CARD_LIGHT, outline=BORDER_LIGHT, width=1)
    draw_pill_badge(draw, left_x=rx + 30, cy=card_y + 35, text="EXECUTIVE STAR RETROSPECTIVE", font=get_font(11, 'bold'), theme='green', pad_x=14, height=24)
    draw.text((rx + 30, card_y + 65), "문제 해결 중심 STAR 회고 & 핵심 설계 의사결정", font=get_font(18, 'bold'), fill=TEXT_LIGHT_MAIN)

    star_items = [
        {
            "step": "S",
            "theme": "red",
            "title": "Situation · 고령 고객의 비대면 이탈률 58% 및 콜센터 과부하",
            "kpi": "고령층 이탈률 58%",
            "text": "보험사 디지털 전환으로 모바일 이용률이 급증했으나, 기존 일반모드는 작은 폰트(12~14pt), 과밀한 계약 정보, 다단계 서브메뉴로 인해 65세 이상 고객의 비대면 완수율이 42%에 머물며 심각한 디지털 소외와 콜센터 상담 폭증이 발생했습니다."
        },
        {
            "step": "T",
            "theme": "blue",
            "title": "Task · 금융위 가이드라인 100% 충족 & Qi v3.3 기반 간편모드 확립",
            "kpi": "가이드라인 100% · Qi v3.3",
            "text": "금융위원회 고령자 친화 모바일 금융앱 가이드라인을 100% 충족하면서 AIA 글로벌 디자인 시스템(Qi v3.3) 거버넌스를 준수하는 독립적 '고령자 간편홈'과 제로-뎁스 5대 핵심 비대면 과업 구조를 확립하는 것을 최우선 과제로 설정했습니다."
        },
        {
            "step": "A",
            "theme": "blue",
            "title": "Action · 1-Screen 1-Action 전환 및 원터치 금융 입력 혁신",
            "kpi": "폰트 2x · 56dp 고정 CTA",
            "text": "아이콘 헤더를 [이전/취소] 텍스트로 교체하고 총 납입·상환 금액을 최상단에 선제시했습니다. 과밀한 계약 카드는 [더보기] 아코디언과 이자높은순 자동처리·원터치 금액 칩(10만/1백만/전액)으로 단순화하고, 기등록 계좌 연동 및 가상계좌 대체 경로를 구축했습니다."
        },
        {
            "step": "R",
            "theme": "red",
            "title": "Result · 과업 완수율 90%(+48%p) 달성 및 유니버설 가치 실증",
            "kpi": "완수율 90% · 시간 -50%",
            "text": "고령층 사용성 테스트에서 보험료 납부·대출 상환 완수율 90%(+48%p), 소요시간 50% 단축(6분 30초 → 3분 10초)을 달성했습니다. 배리어프리 설계가 특정 연령대를 넘어 전 연령대 인지 피로도를 40% 이상 줄이는 핵심 플랫폼 경쟁력임을 실증했습니다."
        }
    ]

    sy = card_y + 108
    for s in star_items:
        card_h_item = 138
        accent = AIA_RED if s["theme"] == "red" else (37, 99, 235)
        draw.rounded_rectangle([rx + 28, sy, rx + rw - 28, sy + card_h_item], radius=14, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)

        # Step Badge
        draw.rounded_rectangle([rx + 46, sy + 18, rx + 82, sy + 54], radius=9, fill=accent)
        draw.text((rx + 64, sy + 36), s["step"], font=get_font(18, 'bold'), fill=(255, 255, 255), anchor='mm')

        # Headline Title
        draw.text((rx + 98, sy + 24), s["title"], font=get_font(15.5, 'bold'), fill=TEXT_LIGHT_MAIN)

        # Right-aligned KPI Pill Badge
        kpi_font = get_font(11, 'bold')
        kpi_w = int(draw.textlength(s["kpi"], font=kpi_font)) + 26
        draw_pill_badge(draw, left_x=rx + rw - 44 - kpi_w, cy=sy + 35, text=s["kpi"], font=kpi_font, theme=s["theme"], pad_x=13, height=24)

        # Full-width readable narrative text
        lines = wrap_text(s["text"], get_font(13, 'regular'), rw - 155, draw)
        ly = sy + 64
        for line in lines:
            draw.text((rx + 98, ly), line, font=get_font(13, 'regular'), fill=TEXT_LIGHT_SUB)
            ly += 21

        sy += 150

    draw_slide_footer(draw, 11, 12, dark_mode=False)
    out_path = os.path.join(OUT_DIR, "slide_11.png")
    img.save(out_path, quality=95)
    print(f"Generated: {out_path}")

# SLIDE 12: OUTRO & LIVE INTERACTIVE PROTOTYPE (Clean Minimal Editorial)
# -------------------------------------------------------------
def make_slide_12():
    img = Image.new('RGB', (W, H), BG_DARK)

    # Subtle crimson ambient glow behind right hero phones
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([1040, 180, 1780, 920], fill=(211, 17, 69, 44))
    glow = glow.filter(ImageFilter.GaussianBlur(110))
    img = Image.alpha_composite(img.convert('RGBA'), glow).convert('RGB')

    draw = ImageDraw.Draw(img)
    draw_slide_header(
        draw, 12,
        "INTERACTIVE PROTOTYPE & OUTRO",
        "Interactive Prototype | ",
        "AIA+ 고령자모드 라이브 프로토타입 체험",
        "간편홈 메인에서 4대 핵심 비대면 금융 여정을 직접 조작해 볼 수 있는 웹 인터랙티브 프로토타입",
        right_badge=("LIVE PROTOTYPE", "red"),
        dark_mode=True
    )

    # LEFT HALF: Clean Minimal Editorial Narrative + 4 Simple Rows + Single CTA
    lx = 100
    draw_pill_badge(draw, left_x=lx, cy=285, text="AIA+ SENIOR MODE · LIVE SIMULATOR", font=get_font(11.5, 'bold'), theme='red', pad_x=14, height=26)

    draw.text((lx, 326), "더 건강하게, 더 오랫동안,", font=get_font(38, 'black'), fill=TEXT_DARK_MAIN)
    t_prefix = "누구나 쉬운 "
    draw.text((lx, 380), t_prefix, font=get_font(38, 'black'), fill=TEXT_DARK_MAIN)
    pw_pre = draw.textlength(t_prefix, font=get_font(38, 'black'))
    draw.text((lx + pw_pre, 380), "시니어 금융 경험.", font=get_font(38, 'black'), fill=(255, 77, 121))

    draw.text((lx, 446), "간편홈 메인의 핫스팟을 클릭하면 4대 핵심 비대면 업무 화면으로 즉시 전환됩니다.", font=get_font(15, 'regular'), fill=TEXT_DARK_SUB)

    # 4 Clean Minimal Rows (No heavy boxes, no tiny thumbnails)
    flows = [
        ("01", "보험료 즉시 납입", "미납 알림 배너 → 기등록 계좌 2-Step 즉시 납부"),
        ("02", "보험계약대출 상환", "원터치 금액 칩 → 바텀시트 최종 확인"),
        ("03", "자동송금 계좌 신청", "대상 계약 선택 → 신청 완료 피드백"),
        ("04", "자동부활 & 바이탈리티", "실효 계약 원클릭 부활 → 약관 동의")
    ]
    fy = 516
    for fnum, ftitle, fdesc in flows:
        draw.text((lx, fy + 4), fnum, font=get_num_font(15, 'black'), fill=(255, 77, 121))
        draw.text((lx + 42, fy + 3), ftitle, font=get_font(16, 'bold'), fill=TEXT_DARK_MAIN)
        draw.text((lx + 245, fy + 5), fdesc, font=get_font(13.5, 'regular'), fill=TEXT_DARK_SUB)
        draw.line([(lx, fy + 44), (lx + 790, fy + 44)], fill=(38, 48, 66), width=1)
        fy += 62

    # Single Primary CTA Button
    cta_y = 795
    draw.rounded_rectangle([lx, cta_y, lx + 410, cta_y + 60], radius=14, fill=AIA_RED)
    draw.text((lx + 205, cta_y + 30), "웹 프로토타입 바로 체험하기  →", font=get_font(16, 'bold'), fill=(255, 255, 255), anchor='mm')

    # Minimal 1-line Meta Credit
    draw.text((lx, 892), "Lead UI/UX Product Designer  ·  FSC Guidelines 100%  ·  Qi Design System v3.3  ·  aia_phase2/prototype.html", font=get_font(12, 'medium'), fill=(100, 116, 139))

    # RIGHT HALF: Clean Layered Dual Phone Centerpiece (Large & Crisp)
    back_screen = os.path.join(CORE_DIR, "figma_loan_02_amount.png")
    front_screen = os.path.join(CORE_DIR, "figma_main_sec1_gnb.png")

    draw_phone_mockup(img, back_screen, cx=1575, cy=585, phone_w=268, phone_h=565, bezel=7, radius=32, dark_body=True)
    draw_phone_mockup(img, front_screen, cx=1295, cy=565, phone_w=292, phone_h=615, bezel=8, radius=34, dark_body=True)

    draw_slide_footer(draw, 12, 12, dark_mode=True)
    out_path = os.path.join(OUT_DIR, "slide_12.png")
    img.save(out_path, quality=95)
    print(f"Generated: {out_path}")

if __name__ == '__main__':
    make_slide_09()
    make_slide_10()
    make_slide_11()
    make_slide_12()
