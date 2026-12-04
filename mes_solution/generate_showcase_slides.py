import os
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
BASE_DIR = r"d:\097.flutter_project\auto_portfolio\mes_solution"
SC_DIR = os.path.join(BASE_DIR, "assets", "showcase")
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")
os.makedirs(OUT_DIR, exist_ok=True)

SAM_BLUE = (0, 85, 255)
SAM_BLUE_DARK = (29, 78, 216)
SAM_TEAL = (13, 148, 136)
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


def draw_pill(draw, cx=None, cy=0, text="", font=None, theme='blue', pad_x=12, height=24, left_x=None, solid=False):
    themes = {
        'blue': {'bg': SAM_BLUE if solid else (239, 246, 255), 'border': SAM_BLUE if solid else (191, 219, 254), 'text': (255, 255, 255) if solid else SAM_BLUE},
        'teal': {'bg': SAM_TEAL if solid else (240, 253, 250), 'border': SAM_TEAL if solid else (153, 246, 228), 'text': (255, 255, 255) if solid else SAM_TEAL},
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


def paste_screen(base_img, draw, src_path, x, y, w, h, crop_bezel=False):
    im = Image.open(src_path).convert('RGB')
    if crop_bezel:
        im = im.crop((18, 18, im.width - 18, im.height - 18))
    pad = 7
    avail_w, avail_h = w - pad * 2, h - pad * 2
    sc = min(avail_w / im.width, avail_h / im.height)
    iw, ih = int(round(im.width * sc)), int(round(im.height * sc))
    fw, fh = iw + pad * 2, ih + pad * 2
    fx = x + (w - fw) // 2
    fy = y + (h - fh) // 2

    draw.rounded_rectangle([fx, fy, fx + fw, fy + fh], radius=13, fill=(15, 23, 42), outline=(51, 65, 85), width=1)
    res = im.resize((iw, ih), Image.Resampling.LANCZOS)
    mask = Image.new('L', (iw, ih), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=7, fill=255)
    base_img.paste(res, (fx + pad, fy + pad), mask)


def build_2x2_slide(out_name, page_label, pill_top, right_badge, title_l, title_r, subtitle, cards):
    img = Image.new('RGB', (W, H), BG_LIGHT)
    draw = ImageDraw.Draw(img)

    # AIA+ Gold Standard Header
    draw.line([(100, 48), (1820, 48)], fill=BORDER_LIGHT, width=1)
    draw_pill(draw, left_x=100, cy=78, text=pill_top, font=get_font(10.5, 'bold'), theme='blue', pad_x=12, height=26)
    bw_r = draw.textlength(right_badge, font=get_font(10.5, 'bold')) + 28
    draw_pill(draw, left_x=1820 - bw_r, cy=78, text=right_badge, font=get_font(10.5, 'bold'), theme='blue', solid=True, pad_x=14, height=28)

    f_t = get_font(33, 'bold')
    w_left = draw.textlength(title_l, font=f_t)
    draw.text((100, 118), title_l, font=f_t, fill=TEXT_MAIN)
    sep_x = int(round(100 + w_left + 16))
    draw.line([(sep_x, 124), (sep_x, 150)], fill=BORDER_MID, width=2)
    draw.text((sep_x + 16, 118), title_r, font=f_t, fill=SAM_BLUE)
    draw.text((100, 166), subtitle, font=get_font(14.5, 'regular'), fill=TEXT_SUB)

    # 2x2 Grid (x=100..1820, y=208..972)
    card_w, card_h = 846, 372
    gap_x, gap_y = 28, 20
    start_x, start_y = 100, 208

    for idx, (badge, title, desc, bullets, fn, crop_bz) in enumerate(cards):
        col = idx % 2
        row = idx // 2
        cx = start_x + col * (card_w + gap_x)
        cy = start_y + row * (card_h + gap_y)

        draw.rounded_rectangle([cx, cy, cx + card_w, cy + card_h], radius=16, fill=CARD_BG, outline=BORDER_LIGHT, width=1)

        # Left uncropped screen stage
        stage_x, stage_y, stage_w, stage_h = cx + 14, cy + 14, 566, card_h - 28
        draw.rounded_rectangle([stage_x, stage_y, stage_x + stage_w, stage_y + stage_h], radius=12, fill=(241, 245, 249), outline=BORDER_LIGHT, width=1)
        paste_screen(img, draw, os.path.join(SC_DIR, fn), stage_x + 8, stage_y + 8, stage_w - 16, stage_h - 16, crop_bezel=crop_bz)

        # Right UX Info Panel
        rx = cx + 596
        rw = card_w - 612
        draw_pill(draw, left_x=rx, cy=cy + 36, text=badge, font=get_font(9.2, 'bold'), theme='blue', solid=True, pad_x=10, height=22)
        draw.text((rx, cy + 62), title, font=get_font(14.5, 'bold'), fill=TEXT_MAIN)
        draw.line([(rx, cy + 94), (rx + rw, cy + 94)], fill=BORDER_LIGHT, width=1)

        lines = wrap_text(desc, get_font(10.6, 'regular'), rw, draw)
        dy = cy + 108
        for l in lines[:4]:
            draw.text((rx, dy), l, font=get_font(10.6, 'regular'), fill=TEXT_SUB)
            dy += 21

        bx1, by1, bx2, by2 = rx, cy + 216, rx + rw, cy + card_h - 16
        draw.rounded_rectangle([bx1, by1, bx2, by2], radius=10, fill=(248, 250, 252), outline=BORDER_LIGHT, width=1)
        draw.text((bx1 + 14, by1 + 14), "핵심 설계 포인트", font=get_font(9.6, 'bold'), fill=SAM_BLUE_DARK)
        py = by1 + 38
        for b in bullets:
            draw.text((bx1 + 14, py), f"•  {b}", font=get_font(9.6, 'medium'), fill=(51, 65, 85))
            py += 28

    # Footer
    draw.line([(100, 995), (1820, 995)], fill=BORDER_LIGHT, width=1)
    draw.text((100, 1018), "SAM MES & ERP", font=get_font(11.5, 'bold'), fill=SAM_BLUE)
    draw.text((238, 1018), "·   역할별 맞춤 화면 제공 MES · ERP 통합 생산관리 플랫폼", font=get_font(11, 'medium'), fill=(148, 163, 184))
    draw.text((1820, 1018), page_label, font=get_font(11.5, 'black'), fill=TEXT_SUB, anchor='rt')

    out_path = os.path.join(OUT_DIR, out_name)
    img.save(out_path, quality=95)
    print(f"Generated {out_path}")


if __name__ == "__main__":
    # SLIDE 13 (displayed right next to Slide 07 Design System in Web Viewer!)
    build_2x2_slide(
        "slide_13.png", "PAGE 08 / 15",
        "08 CODE-BASED DESIGN SYSTEM & WIDGET BUILDER", "IN-APP GOVERNANCE",
        "Code Design System", "내장형 디자인 시스템 거버넌스 & 커스텀 위젯 빌더",
        "4대 공통 템플릿 UX 정책과 실시간 컬러·컴포넌트 관리 도구를 시스템 내부에 직접 구축하고, 사용자 맞춤형 위젯 높이(1x~6x) 설정을 지원합니다.",
        [
            ("UX POLICY", "4대 공통 템플릿 UX 정책",
             "13개 모듈 전체에 목록·등록·수정·상세 4대 표준 템플릿을 일관 적용했습니다.",
             ["CommonList / Form / Edit / Detail", "견적관리 기준 UX 패턴 통일", "페이지 헤더·버튼 위치 고정"],
             "ds_policy.png", False),
            ("DESIGN SYSTEM", "앱 내장 디자인시스템 관리",
             "Foundation 컬러·타이포·컴포넌트 토큰을 시스템 내부에서 실시간 관리합니다.",
             ["Primary·Secondary·Semantic 관리", "컴포넌트 추출 도구 & 스타일 테스트", "개발·디자인 1:1 코드 동기화"],
             "ds_colors.png", False),
            ("WIDGET BUILDER", "맞춤형 대시보드 위젯 추가",
             "매출·생산·품질·인사·결재 카테고리별 위젯을 자유롭게 조합합니다.",
             ["직무별 필요 위젯 원클릭 추가", "위젯 순서 변경 및 너비(1/2·전체)", "현장·경영진 커스텀 보드 구성"],
             "widget_add.png", False),
            ("GRID SCALE", "위젯 높이 배수(1x~6x) 제어",
             "1x 기준 단위(20~200px) 슬라이더로 화면 해상도에 맞게 자동 배수 계산합니다.",
             ["1x=120px 기준 2x~6x 자동 산출", "모니터 해상도별 정보 밀도 최적화", "원클릭 초기화 및 즉시 반영"],
             "widget_height.png", False),
        ]
    )

    # SLIDE 14: Role-Based 4 Production Dashboards
    build_2x2_slide(
        "slide_14.png", "PAGE 12 / 15",
        "12 ROLE-BASED DASHBOARDS", "4 ROLES · LIVE UI",
        "Role-Based Dashboards", "직무 권한별 4대 맞춤 대시보드 실물 화면",
        "대표이사·판매·생산관리·품질 담당자 각 직무의 핵심 의사결정 지표와 우선 과업만 선별 노출해 업무 몰입도를 극대화했습니다.",
        [
            ("CEO VIEW", "대표이사 전사 대시보드",
             "당일 총매출·이익률·총 미수금과 6단계 전 프로세스 현황을 한눈에 관제합니다.",
             ["당일 매출·순손익·미수금 4대 KPI", "견적→수주→생산→검사→출고→완료", "거래처별 진행률 프로그레스 바"],
             "role_ceo.png", False),
            ("SALES VIEW", "판매 담당자 대시보드",
             "견적·수주 건수와 월간 매출 목표 달성률(85%)을 실시간 추적합니다.",
             ["월간 목표 대비 달성률 게이지", "승인대기 견적 요청 12건 즉시 확인", "판매·출고 관리 전용 간소화 메뉴"],
             "role_sales.png", False),
            ("PRODUCTION", "생산 관리자 현황판",
             "공장별(스크린·슬랫·필름) 탭 전환으로 긴급·지연 작업과 작업자를 배정합니다.",
             ["긴급(7건)·지연(5건) 경고 하이라이트", "작업자별 진행/완료 부하 분산", "작업지시 목록 원클릭 이동"],
             "role_prod.png", True),
            ("QC VIEW", "품질 담당자 대시보드",
             "수입(IQC)·공정(PQC)·최종(FQC) 검사 대기와 합격률(75%)을 집중 관리합니다.",
             ["오늘 검사·대기·진행·합격률 4대 KPI", "IQC·PQC·FQC 유형별 건수 분리", "검사 대기 품목 즉시 착수 리스트"],
             "role_qc.png", False),
        ]
    )

    # SLIDE 15: Quotation/BOM & Document Automation
    build_2x2_slide(
        "slide_15.png", "PAGE 13 / 15",
        "13 AUTOMATION & DOCUMENTS", "ERP + MES INTEGRATION",
        "Quotation & Documents", "견적·BOM 자동 산출 및 계약·발주·결재 자동화",
        "수작업 엑셀 견적과 문서 발행 공정을 시스템 내부로 통합해, 규격 입력만으로 BOM·단가 산출부터 PDF·팩스·카카오톡 발송까지 원스톱 처리합니다.",
        [
            ("SIMULATION", "실시간 견적 시뮬레이션",
             "모델·오픈사이즈·제작치수 입력 시 예상 단가·할인액·마진율을 실시간 계산합니다.",
             ["우측 실시간 견적 금액·마진율 패널", "견적 저장·PDF·발송 원클릭 액션", "빠른 템플릿 기반 반복 견적 단축"],
             "auto_quote.png", False),
            ("AUTO BOM", "부품구성표(BOM) 자동 산출",
             "제작폭·높이·면적 공식에 따라 원단·가이드레일·모터 등 자재 수량을 자동 계산합니다.",
             ["WD+140 / HO+350 제작 공식 자동화", "품목별 기준·산출수량·금액 즉시 연동", "수량·단가 수정 시 견적 자동 재산출"],
             "auto_bom.png", False),
            ("ONE-CLICK DOC", "계약서·발주서 원클릭 발행",
             "수주·견적 데이터를 바탕으로 결재란이 포함된 공식 문서를 즉시 생성·발송합니다.",
             ["PDF·이메일·팩스·카카오톡·인쇄 지원", "로트번호·결재라인·발주처 자동 매핑", "수기 문서 작성 오류 원천 차단"],
             "auto_doc.png", False),
            ("TEMPLATE", "수입검사 템플릿·결재라인 편집",
             "발주처 톤앤매너에 맞춰 성적서 양식과 작성·검토·승인 결재라인을 커스터마이징합니다.",
             ["문서 기본 정보 및 결재자 자유 추가", "실시간 미리보기 지원", "고객사별 맞춤 품질 성적서 대응"],
             "auto_tpl.png", False),
        ]
    )
