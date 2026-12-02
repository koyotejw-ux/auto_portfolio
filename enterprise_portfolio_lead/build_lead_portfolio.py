import os
import sys

ROOT_DIR = r"d:\097.flutter_project\auto_portfolio"
sys.path.insert(0, os.path.join(ROOT_DIR, "enterprise_portfolio"))

import build_enterprise_portfolio as base

# Reconfigure output paths to dedicated Senior Lead Edition folder
LEAD_BASE = os.path.join(ROOT_DIR, "enterprise_portfolio_lead")
LEAD_SLIDES = os.path.join(LEAD_BASE, "behance_slides")
os.makedirs(LEAD_SLIDES, exist_ok=True)

base.OUT_BASE = LEAD_BASE
base.SLIDES_DIR = LEAD_SLIDES

# Reorder Projects for Senior Lead / Enterprise / Finance / Manufacturing Submissions:
# 01 HT Wallpad -> 02 AIA+ -> 03 SAM MES & ERP -> 04 Land Platform -> 05 Check&Pay -> 06 Fortune Match -> 07 Smart DCA
LEAD_ORDER = [
    "ht_wallpad",
    "aia_phase2",
    "mes_solution",
    "land_platform",
    "zeropass",
    "ftmt",
    "smart_dca",
]

proj_map = {p["dir"]: dict(p) for p in base.PROJECTS}
reordered = []
for idx, key in enumerate(LEAD_ORDER, start=1):
    item = proj_map[key]
    item["num"] = f"{idx:02d}"
    reordered.append(item)
base.PROJECTS = reordered

# Matching unified product-only descriptions in exact Lead Order
LEAD_DESC = {
    "ht_wallpad": "1군 건설사 차세대 스마트홈 월패드 OS 및 연동 모바일 앱",
    "aia_phase2": "고령자 친화 간편모드 보험·금융 모바일 서비스",
    "mes_solution": "역할별 맞춤 화면 제공 MES·ERP 통합 생산관리 플랫폼",
    "land_platform": "지번 입력 원클릭 토지 규제·사업성 분석 웹·모바일",
    "zeropass": "학원 원터치 출결 키오스크 및 수납 자동화 앱",
    "ftmt": "오행 레이더 차트 기반 사주·궁합 라이프스타일 앱",
    "smart_dca": "AI 음성 입력 지원 주식 평단가·목표가 계산 앱",
}

def make_lead_page_02_index():
    im = base.make_cjw_dark_backdrop(mesh_intensity=0.20, right_shift=60)
    draw = base.ImageDraw.Draw(im)

    # Left Pure Typographic Anchor (Zero top header, zero bullets, zero underline bars)
    draw.text((110, 212), "Case Studies", font=base.get_font(36, 'bold'), fill=base.TXT_WHT)
    draw.text((110, 278), f"7 Projects  ·  {base.TOTAL_PAGES} Pages", font=base.get_font(12.5, 'regular'), fill=base.TXT_MUT)

    rx = 540
    cur_p = 3
    row_h = 98
    start_y = 200
    for proj in base.PROJECTS:
        ry = start_y + (int(proj["num"]) - 1) * row_h
        cy_r = ry + row_h // 2
        end_p = cur_p + len(proj["slides"]) - 1

        draw.line([(rx, ry), (1810, ry)], fill=base.LINE_DARK, width=1)
        draw.text((rx, cy_r), proj["num"], font=base.get_font(13.5, 'semibold'), fill=base.CYAN_BRT, anchor='lm')
        draw.text((rx + 60, cy_r), proj["name"], font=base.get_font(19, 'semibold'), fill=base.TXT_WHT, anchor='lm')
        draw.text((1040, cy_r), LEAD_DESC[proj["dir"]], font=base.get_font(12.8, 'light'), fill=base.TXT_SLV, anchor='lm')
        draw.text((1810, cy_r), f"{cur_p:02d} — {end_p:02d}", font=base.get_font(13, 'regular'), fill=base.TXT_MUT, anchor='rm')
        cur_p = end_p + 1

    draw.line([(rx, start_y + len(base.PROJECTS) * row_h), (1810, start_y + len(base.PROJECTS) * row_h)], fill=base.LINE_DARK, width=1)
    base.draw_master_footer(draw, 2, "정재웅 포트폴리오", f"7대 핵심 프로젝트 엄선본 ({base.TOTAL_PAGES}페이지)", base.CYAN_BRT, dark_mode=True)
    out_p = os.path.join(LEAD_SLIDES, "slide_02.png")
    im.save(out_p, quality=95)
    return im

base.make_page_02_index = make_lead_page_02_index

if __name__ == "__main__":
    base.build_all()
    # Rename PDF to distinguish Senior Lead Edition clearly
    src_pdf = os.path.join(LEAD_BASE, "Jaewoong_Jung_Enterprise_Portfolio_2026.pdf")
    dst_pdf = os.path.join(LEAD_BASE, "Jaewoong_Jung_Senior_Lead_Portfolio_2026.pdf")
    if os.path.exists(src_pdf):
        if os.path.exists(dst_pdf):
            os.remove(dst_pdf)
        os.rename(src_pdf, dst_pdf)
    # Update PDF download link & title inside enterprise_portfolio_lead/index.html
    html_p = os.path.join(LEAD_BASE, "index.html")
    with open(html_p, "r", encoding="utf-8") as f:
        html = f.read()
    html = html.replace("Jaewoong_Jung_Enterprise_Portfolio_2026.pdf", "Jaewoong_Jung_Senior_Lead_Portfolio_2026.pdf")
    html = html.replace("대기업 제출용 7대 핵심 프로젝트", "시니어 리드 · 엔터프라이즈 제출용 7대 핵심 프로젝트")
    with open(html_p, "w", encoding="utf-8") as f:
        f.write(html)
    print(f"[OK] Senior Lead Edition PDF -> {dst_pdf}")
