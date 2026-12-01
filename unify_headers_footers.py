import os
import re
from PIL import Image, ImageDraw, ImageFont

BASE_DIR = r"d:\097.flutter_project\auto_portfolio"

def get_font(size, weight='regular'):
    mapping = {
        'regular': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Regular.otf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'medium': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Medium.otf",
            r"C:\Windows\Fonts\malgun.ttf",
        ],
        'semibold': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-SemiBold.otf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
        'bold': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-Bold.otf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
        'black': [
            r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts\Pretendard-ExtraBold.otf",
            r"C:\Windows\Fonts\malgunbd.ttf",
        ],
    }
    for p in mapping.get(weight, mapping['regular']):
        if os.path.exists(p):
            return ImageFont.truetype(p, int(round(size * 1.333)))
    return ImageFont.load_default()

DECKS = [
    {
        "dir": "ht_wallpad",
        "pdf": "HT_Android_Custom_Wallpad_Portfolio.pdf",
        "name": "현대HT 안드로이드 월패드",
        "sub": "차세대 스마트홈 커스텀 OS · 연동 앱 UX/UI",
        "accent": (244, 0, 68),
        "accent_light": (251, 113, 133),
        "pill_bg_light": (255, 241, 244),
        "skip_header": [1],
        "sections": {
            2: "경쟁사 분석",
            3: "사용자 리서치",
            4: "멀티 디바이스 시나리오",
            5: "정보 구조 및 플로우",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "런처 실행 플로우",
            9: "공통 시스템바 및 테마",
            10: "핵심 상용 UI · 소통/제어",
            11: "핵심 상용 UI · 냉난방/정보",
            12: "모바일 앱 연동",
            13: "차세대 런처 고도화",
            14: "성과 및 회고",
        },
    },
    {
        "dir": "aia_phase2",
        "pdf": "AIA_Plus_Phase2_Portfolio.pdf",
        "name": "AIA+ 페이즈 2",
        "sub": "시니어 맞춤 보험·금융 모바일 UX 고도화",
        "accent": (211, 17, 69),
        "accent_light": (251, 113, 133),
        "pill_bg_light": (255, 241, 244),
        "skip_header": [1, 12],
        "sections": {
            2: "문제 정의 및 리서치",
            3: "경쟁사 분석",
            4: "핵심 인사이트",
            5: "모드 전환 플로우",
            6: "화면 설계서",
            7: "디자인 시스템",
            8: "핵심 화면 비교 · 메인",
            9: "핵심 화면 비교 · 금융",
            10: "4대 핵심 업무 화면",
            11: "성과 및 회고",
            12: "인터랙티브 프로토타입",
        },
    },
    {
        "dir": "nexon_closers",
        "pdf": "Nexon_Closers_Responsive_Web_Portfolio.pdf",
        "name": "넥슨 클로저스",
        "sub": "6+1 타일 그리드 반응형 공식 웹사이트",
        "accent": (217, 119, 6),
        "accent_light": (251, 191, 36),
        "pill_bg_light": (255, 251, 235),
        "skip_header": [1],
        "sections": {
            2: "타이포 및 컬러 시스템",
            3: "반응형 그리드 설계",
            4: "6단계 브레이크포인트",
            5: "동적 GNB 인터랙션",
            6: "콘텐츠 및 호버 UX",
            7: "6대 핵심 서브 페이지",
            8: "성과 및 회고",
        },
    },
    {
        "dir": "nexon_promotion",
        "pdf": "Nexon_Promotion_Design_Archive_Portfolio.pdf",
        "name": "넥슨 프로모션 아카이브",
        "sub": "메이저 게임 라이브 이벤트 프로모션 디자인",
        "accent": (0, 153, 217),
        "accent_light": (56, 189, 248),
        "pill_bg_light": (240, 249, 255),
        "skip_header": [1],
        "sections": {
            2: "영웅시대 프로모션",
            3: "클로저스 프로모션",
            4: "엘소드 프로모션",
            5: "크레이지아케이드 프로모션",
            6: "카트라이더 프로모션",
            7: "바람의나라 프로모션",
            8: "테일즈위버 프로모션",
            9: "피파온라인3 프로모션",
            10: "성과 및 회고",
        },
    },
    {
        "dir": "land_platform",
        "pdf": "Land_Development_Platform_Portfolio.pdf",
        "name": "파밍시스 토지개발 플랫폼",
        "sub": "B2B 토지 사업성 분석 웹·모바일 솔루션",
        "accent": (5, 150, 105),
        "accent_light": (52, 211, 153),
        "pill_bg_light": (236, 253, 245),
        "skip_header": [1],
        "sections": {
            2: "문제 정의 및 리서치",
            3: "타깃 페르소나",
            4: "사용자 여정 및 인사이트",
            5: "정보 구조 설계",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "핵심 기능 · 토지 분석",
            9: "핵심 기능 · 시설 및 투자비",
            10: "핵심 기능 · 운영 및 수익성",
            11: "모바일 6대 핵심 화면",
            12: "성과 및 회고",
        },
    },
    {
        "dir": "ftmt",
        "pdf": "FortuneMatch_Portfolio.pdf",
        "name": "포춘매치",
        "sub": "사주·궁합 라이프스타일 모바일 앱",
        "accent": (124, 58, 237),
        "accent_light": (250, 204, 21),
        "pill_bg_light": (245, 243, 255),
        "skip_header": [1, 12],
        "sections": {
            2: "시장 분석 및 문제 정의",
            3: "페르소나 및 여정",
            4: "정보 구조 설계",
            5: "사용자 플로우",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "핵심 기능 · 오행 레이더",
            9: "핵심 기능 · 궁합 엔진",
            10: "모바일 상용 화면",
            11: "성과 및 회고",
            12: "라이브 프로토타입",
        },
    },
    {
        "dir": "korea_history_quiz",
        "pdf": "Korea_History_Quiz_Portfolio.pdf",
        "name": "대한국사",
        "sub": "한능검·공무원 한국사 학습 모바일 앱",
        "accent": (37, 99, 235),
        "accent_light": (96, 165, 250),
        "pill_bg_light": (239, 246, 255),
        "skip_header": [1, 12],
        "sections": {
            2: "시장 분석 및 문제 정의",
            3: "타깃 및 페르소나",
            4: "정보 구조 설계",
            5: "사용자 플로우",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "핵심 기능 · 실전 시험센터",
            9: "핵심 기능 · 스마트 학습",
            10: "6대 프로덕션 화면",
            11: "성과 및 회고",
            12: "라이브 프로토타입",
        },
    },
    {
        "dir": "zeropass",
        "pdf": "ZeroPass_Portfolio.pdf",
        "name": "체크앤페이",
        "sub": "간편 결제·정산 핀테크 모바일 앱",
        "accent": (13, 148, 136),
        "accent_light": (45, 212, 191),
        "pill_bg_light": (240, 253, 250),
        "skip_header": [1, 12],
        "sections": {
            2: "시장 분석 및 문제 정의",
            3: "타깃 및 페르소나",
            4: "정보 구조 설계",
            5: "사용자 플로우",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "핵심 기능 · 간편 결제",
            9: "핵심 기능 · 정산 원장",
            10: "모바일 상용 화면",
            11: "성과 및 회고",
            12: "라이브 프로토타입",
        },
    },
    {
        "dir": "mes_solution",
        "pdf": "MES_Solution_Portfolio.pdf",
        "name": "코드브릿지엑스 MES",
        "sub": "스마트 팩토리 생산관리 멀티 디바이스 솔루션",
        "accent": (0, 85, 255),
        "accent_light": (96, 165, 250),
        "pill_bg_light": (239, 246, 255),
        "skip_header": [1, 12],
        "sections": {
            2: "사용자 리서치",
            3: "역할별 사용자 정의",
            4: "정보 구조 설계",
            5: "제조 워크플로우",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "핵심 기능 · 공정 스케줄러",
            9: "핵심 기능 · LOT 품질 추적",
            10: "멀티 디바이스 상용 화면",
            11: "성과 및 회고",
            12: "라이브 프로토타입",
        },
    },
    {
        "dir": "smart_dca",
        "pdf": "Smart_DCA_Portfolio.pdf",
        "name": "스마트 물타기 계산기",
        "sub": "주식 평단가 역산·포트폴리오 모바일 앱",
        "accent": (0, 102, 255),
        "accent_light": (96, 165, 250),
        "pill_bg_light": (239, 246, 255),
        "skip_header": [1, 12],
        "sections": {
            2: "사용자 리서치",
            3: "페르소나 및 여정",
            4: "정보 구조 설계",
            5: "사용자 플로우",
            6: "와이어프레임 설계",
            7: "디자인 시스템",
            8: "핵심 기능 · AI 음성 입력",
            9: "핵심 기능 · 목표가 역산",
            10: "모바일 상용 화면",
            11: "성과 및 회고",
            12: "라이브 프로토타입",
        },
    },
]

def is_dark(rgb):
    r, g, b = rgb[:3]
    return (0.299 * r + 0.587 * g + 0.114 * b) < 128

def apply_unified_header_footer(deck):
    d_dir = os.path.join(BASE_DIR, deck["dir"])
    slides_dir = os.path.join(d_dir, "behance_slides")
    slide_files = sorted([f for f in os.listdir(slides_dir) if re.match(r"slide_\d+\.png$", f)])
    total = len(slide_files)
    compiled = []

    for idx, fn in enumerate(slide_files, start=1):
        p = os.path.join(slides_dir, fn)
        im = Image.open(p).convert("RGB")
        draw = ImageDraw.Draw(im)

        # 1) UNIFIED KOREAN HEADER STRIP (y=42..102) on ALL slides including Slide 01 (only skip dark full-bleed Outro slides)
        sec_name = "프로젝트 개요" if idx == 1 else deck["sections"].get(idx)
        if idx not in [s for s in deck["skip_header"] if s != 1] and sec_name:
            top_bg = im.getpixel((40, 20))
            dark_top = is_dark(top_bg)
            # Clear existing top hairline + pill + right badge cleanly
            draw.rectangle([80, 42, 1840, 102], fill=top_bg)

            line_col = (40, 50, 68) if dark_top else (226, 232, 240)
            draw.line([(100, 48), (1820, 48)], fill=line_col, width=1)

            # Left: Clean Korean Section Pill "{01} {한글 섹션명}"
            sec_txt = f"{idx:02d}  {sec_name}"
            f_pill = get_font(10.5, 'bold')
            tw = draw.textlength(sec_txt, font=f_pill)
            bw = tw + 26
            ac = deck["accent_light"] if dark_top else deck["accent"]
            pill_bg = (30, 38, 56) if dark_top else deck["pill_bg_light"]
            draw.rounded_rectangle([100, 65, 100 + bw, 91], radius=13, fill=pill_bg, outline=ac, width=1)
            draw.text((100 + bw / 2, 78), sec_txt, font=f_pill, fill=ac, anchor='mm')

            # Right: Minimal Korean Project Name (clean, calm, zero noisy badges)
            r_col = (148, 163, 184) if dark_top else (148, 163, 184)
            draw.text((1820, 78), deck["name"], font=get_font(10.5, 'semibold'), fill=r_col, anchor='rm')

        # 2) UNIFIED KOREAN FOOTER STRIP (y=990..1080) on ALL slides
        bot_bg = im.getpixel((40, 1045))
        dark_bot = is_dark(bot_bg)
        draw.rectangle([0, 990, 1920, 1080], fill=bot_bg)

        line_col_b = (40, 50, 68) if dark_bot else (226, 232, 240)
        draw.line([(100, 995), (1820, 995)], fill=line_col_b, width=1)

        brand_col = deck["accent_light"] if dark_bot else deck["accent"]
        sub_col = (148, 163, 184) if dark_bot else (148, 163, 184)
        page_col = (203, 213, 225) if dark_bot else (100, 116, 139)

        f_b = get_font(11.5, 'bold')
        draw.text((100, 1020), deck["name"], font=f_b, fill=brand_col, anchor='lm')
        wb = draw.textlength(deck["name"], font=f_b)
        draw.text((100 + wb + 14, 1020), f"·   {deck['sub']}", font=get_font(11, 'medium'), fill=sub_col, anchor='lm')

        draw.text((1820, 1020), f"{idx:02d} / {total:02d}", font=get_font(11.5, 'bold'), fill=page_col, anchor='rm')

        im.save(p, quality=95)
        compiled.append(im)

    # Recompile PDF
    pdf_path = os.path.join(d_dir, deck["pdf"])
    if compiled:
        compiled[0].save(pdf_path, save_all=True, append_images=compiled[1:], resolution=100.0)

    # Bump cache-busting query string in deck index.html
    idx_html = os.path.join(d_dir, "index.html")
    if os.path.exists(idx_html):
        s = open(idx_html, encoding="utf-8").read()
        s = re.sub(r'(behance_slides/slide_\d+\.png)(\?v=[^"\']*)?', r'\1?v=20261201_kr_hf2', s)
        open(idx_html, "w", encoding="utf-8").write(s)

    print(f"[OK] {deck['dir']} ({total} slides + PDF + index.html)")

if __name__ == "__main__":
    for dk in DECKS:
        apply_unified_header_footer(dk)
    print("All 10 portfolio decks unified successfully!")
