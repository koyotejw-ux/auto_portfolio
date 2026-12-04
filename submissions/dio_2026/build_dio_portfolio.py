import os
import sys
from PIL import Image, ImageDraw

ROOT = r"d:\097.flutter_project\auto_portfolio"
OUT_DIR = os.path.join(ROOT, "submissions", "dio_2026")
os.makedirs(OUT_DIR, exist_ok=True)

sys.path.insert(0, os.path.join(ROOT, "enterprise_portfolio"))
import build_enterprise_portfolio as ep

DIO_PROJECTS = [
    {
        "num": "01",
        "dir": "mes_solution",
        "name": "SAM MES & ERP",
        "domain": "B2B · 스마트 팩토리 SaaS",
        "role": "기획 · UX/UI 100%",
        "impact": "역할별(RBAC) 통합 IA · 코드 기반 디자인 시스템 · 반응형 웹",
        "accent": (0, 85, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            ("custom_mes_ux", "핵심 UX 기획 · 역할별 MES+ERP 통합"),
            (4, "IA & Workflow · 역할별 권한 & 수주~출하 플로우"),
            (6, "UI Wireframe · 4대 핵심 화면 검증"),
            (7, "B2B 멀티디바이스 디자인 시스템"),
            (13, "코드 기반 디자인 시스템 & 커스텀 위젯 빌더"),
            (14, "직무 권한별 4대 맞춤 대시보드"),
        ],
    },
    {
        "num": "02",
        "dir": "aia_phase2",
        "name": "AIA+ 페이즈 2",
        "domain": "금융 · 접근성 UX",
        "role": "기획 · 화면설계 총괄",
        "impact": "금융위 고령자 접근성·고대비 100% 준수 · Qi 디자인 시스템",
        "accent": (211, 17, 69),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "문제 정의 및 규제 리서치"),
            (5, "모드 전환 분기 플로우차트"),
            (8, "메인화면 일반 vs 고령자 비교"),
            (10, "보험료 납입 · 대출 상환 프로세스"),
        ],
    },
    {
        "num": "03",
        "dir": "land_platform",
        "name": "토지개발 분석 플랫폼",
        "domain": "B2B · 반응형 프롭테크",
        "role": "기획 · UX/UI 100%",
        "impact": "복잡한 토지 규제·사업성 분석을 원클릭 반응형 웹·모바일로 단순화",
        "accent": (5, 150, 105),
        "accent_light": (52, 211, 153),
        "pill_bg": (236, 253, 245),
        "slides": [
            (1, "프로젝트 개요"),
            (8, "핵심 기능 · GIS 토지 분석"),
            (11, "모바일 6대 핵심 화면"),
        ],
    },
    {
        "num": "04",
        "dir": "ht_wallpad",
        "name": "현대HT 안드로이드 월패드",
        "domain": "임베디드 OS · IoT",
        "role": "팀장(PL) · 단독구축→팀빌딩",
        "impact": "멀티 폼팩터(7~24\") 디자인 시스템 및 1군 건설사 B2B 확장",
        "accent": (244, 0, 68),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (5, "정보 구조 (IA) 및 방문자 플로우"),
            (7, "Adobe XD 디자인 시스템"),
            (10, "핵심 상용 UI · 소통/제어"),
            (12, "모바일 앱 연동 (imazu 2.0)"),
            (14, "건설사 B2B 확장 · 멀티 폼팩터 & UX개발팀 디렉팅"),
        ],
    },
    {
        "num": "05",
        "dir": "zeropass",
        "name": "체크앤페이",
        "domain": "핀테크 · B2B 앱",
        "role": "기획 · UX/UI · 1인 출시",
        "impact": "1초 출결 키오스크 및 수납 자동화 (Google Play 상용 출시)",
        "accent": (13, 148, 136),
        "accent_light": (45, 212, 191),
        "pill_bg": (240, 253, 250),
        "slides": [
            (1, "프로젝트 개요"),
            (4, "정보 구조 (IA)"),
            (10, "모바일 상용 화면"),
        ],
    },
    {
        "num": "06",
        "dir": "smart_dca",
        "name": "스마트 물타기 계산기",
        "domain": "금융 · AI 프로토타이핑",
        "role": "기획 · UX/UI · 1인 출시",
        "impact": "0.2초 AI 음성 입력 · 목표 평단가 역산 (Google Play 상용 출시)",
        "accent": (0, 102, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (8, "AI UX · 0.2초 음성 입력"),
            (10, "모바일 상용 화면"),
        ],
    },
]

# Override ep module globals cleanly to reuse exact cover/index/chrome master builders
ep.PROJECTS = DIO_PROJECTS
ep.TOTAL_PAGES = 2 + sum(len(p["slides"]) for p in DIO_PROJECTS)
ep.BASE_DIR = OUT_DIR
ep.OUT_DIR = os.path.join(OUT_DIR, "_tmp_slides")
os.makedirs(ep.OUT_DIR, exist_ok=True)
ep.PDF_PATH = os.path.join(OUT_DIR, "Jaewoong_Jung_Portfolio_DIO_2026.pdf")

if __name__ == "__main__":
    ep.build_all()
    import shutil
    gen_pdf = os.path.join(OUT_DIR, "Jaewoong_Jung_Enterprise_Portfolio_2026.pdf")
    if os.path.exists(gen_pdf):
        shutil.move(gen_pdf, ep.PDF_PATH)
    # Clean temporary slide PNGs so submissions/dio_2026 stays ultra-clean (3 final PDFs only!)
    shutil.rmtree(ep.OUT_DIR, ignore_errors=True)
    for extra in ["index.html"]:
        p = os.path.join(OUT_DIR, extra)
        if os.path.exists(p):
            os.remove(p)
    print(f"[DONE] DIO 29p PDF ready -> {ep.PDF_PATH}")
