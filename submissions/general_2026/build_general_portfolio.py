import os
import sys
import shutil
from PIL import Image

ROOT = r"d:\097.flutter_project\auto_portfolio"
OUT_DIR = os.path.join(ROOT, "submissions", "general_2026")
os.makedirs(OUT_DIR, exist_ok=True)

sys.path.insert(0, os.path.join(ROOT, "enterprise_portfolio"))
import build_enterprise_portfolio as ep

# General-Purpose Executive Portfolio Curation (7 Flagship Projects · 34 Pages)
# Covers full 16y 10m senior spectrum: B2B SaaS, Smart Home OS, Fintech Accessibility,
# PropTech Web, AI/Flutter 0->1 Product, Full-Responsive Web, and Multi-Genre Promotion.
GENERAL_PROJECTS = [
    {
        "num": "01",
        "dir": "mes_solution",
        "name": "SAM MES & ERP",
        "toc_desc": "역할별 맞춤 화면 제공 MES · ERP 통합 생산관리 SaaS",
        "domain": "B2B · 스마트 팩토리 SaaS",
        "role": "기획 · UX/UI 100%",
        "impact": "역할별(RBAC) 통합 IA · 코드 기반 디자인 시스템 · 3-Device 멀티 테마",
        "accent": (0, 81, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (3, "핵심 UX 기획 · 역할별 MES+ERP 통합"),
            (4, "IA & Workflow · 역할별 권한 & 수주~출하 플로우"),
            (7, "B2B 멀티디바이스 디자인 시스템"),
            (10, "PC · 태블릿 · 모바일 상용 화면"),
            (11, "비즈니스 임팩트 & 회고"),
        ],
    },
    {
        "num": "02",
        "dir": "ht_wallpad",
        "name": "현대HT 안드로이드 월패드",
        "toc_desc": "1군 건설사 차세대 스마트홈 월패드 OS 및 연동 모바일 앱",
        "domain": "임베디드 OS · IoT",
        "role": "팀장(PL) · 단독구축→팀빌딩",
        "impact": "7~24인치 멀티 폼팩터 디자인 시스템 및 1군 건설사 B2B 확장",
        "accent": (244, 0, 68),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (3, "사용자 리서치 · 페르소나 & 여정"),
            (5, "정보 구조 (IA) 및 방문자 플로우"),
            (7, "Adobe XD 디자인 시스템"),
            (10, "핵심 상용 UI · 소통/제어 5종"),
            (11, "핵심 상용 UI · 냉난방/HEMS 6종"),
            (12, "모바일 앱 연동 (imazu 2.0)"),
            (14, "건설사 B2B 확장 · 멀티 폼팩터 & UX개발팀 디렉팅"),
            (15, "핵심 성과 지표 & STAR 회고"),
        ],
    },
    {
        "num": "03",
        "dir": "aia_phase2",
        "name": "AIA+ 페이즈 2",
        "toc_desc": "금융위 규제 대응 고령자 친화 간편모드 보험·금융 앱",
        "domain": "금융 · 접근성 UX",
        "role": "기획 · 화면설계 총괄",
        "impact": "금융위 고령자 접근성 100% 준수 · Qi 디자인 시스템 고도화",
        "accent": (211, 17, 69),
        "accent_light": (251, 113, 133),
        "pill_bg": (255, 241, 244),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "문제 정의 및 규제 리서치"),
            (5, "모드 전환 분기 플로우차트"),
            (8, "메인화면 일반 vs 고령자 비교"),
            (10, "보험료 납입 · 대출 상환 프로세스"),
            (11, "성과 지표 & 총괄 설계 회고"),
        ],
    },
    {
        "num": "04",
        "dir": "land_platform",
        "name": "토지개발 분석 플랫폼",
        "toc_desc": "지번 입력 원클릭 토지 규제·사업성 분석 반응형 웹·모바일",
        "domain": "B2B · 반응형 프롭테크",
        "role": "기획 · UX/UI 100%",
        "impact": "지번 입력 원클릭 토지 규제·사업성 분석 반응형 웹·모바일 단독 설계",
        "accent": (5, 150, 105),
        "accent_light": (52, 211, 153),
        "pill_bg": (236, 253, 245),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "문제 정의 및 리서치 분석"),
            (5, "정보 구조 (IA) 및 5대 핵심 모듈"),
            (8, "핵심 기능 · GIS 토지 규제 분석"),
            (9, "핵심 기능 · 시설 배치 & LH 표준 조성비"),
            (11, "모바일 6대 핵심 상용 화면"),
        ],
    },
    {
        "num": "05",
        "dir": "zeropass",
        "name": "체크앤페이",
        "toc_desc": "학원 원터치 출결 키오스크 및 수납 자동화 앱 (1인 출시)",
        "domain": "핀테크 · AI/Flutter 1인 출시",
        "role": "기획 · UX/UI · 개발 100%",
        "impact": "1초 출결 키오스크 및 수납 자동화 (Google Play 프로덕션 정식 출시)",
        "accent": (13, 148, 136),
        "accent_light": (45, 212, 191),
        "pill_bg": (240, 253, 250),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "시장 분석 · 문제 정의 및 3대 전략"),
            (4, "정보 구조 (IA)"),
            (8, "핵심 기능 · 0.8초 키오스크 출결 UI"),
            (9, "핵심 기능 · D-Day 수납 장부 & 청구 UI"),
            (10, "모바일 6대 상용 화면"),
        ],
    },
    {
        "num": "06",
        "dir": "smart_dca",
        "name": "스마트 물타기 계산기",
        "toc_desc": "0.2초 AI 음성 입력 · 목표 평단가 역산 금융 퀀트 앱 (1인 출시)",
        "domain": "금융 · AI 퀀트 앱",
        "role": "기획 · UX/UI · 개발 100%",
        "impact": "0.2초 AI 음성 입력 및 목표 평단가 역산 엔진 상용 출시",
        "accent": (0, 102, 255),
        "accent_light": (96, 165, 250),
        "pill_bg": (239, 246, 255),
        "slides": [
            (1, "프로젝트 개요"),
            (2, "시장 분석 · 문제 정의 및 3대 전략"),
            (5, "5단계 서비스 UX 플로우차트"),
            (8, "핵심 기능 · 0.2초 AI 음성 입력 UI"),
            (9, "핵심 기능 · 목표 평단가 역산 엔진 UI"),
            (10, "모바일 6대 상용 화면"),
        ],
    },
]

ep.PROJECTS = GENERAL_PROJECTS
ep.TOTAL_PAGES = 2 + sum(len(p["slides"]) for p in GENERAL_PROJECTS)
ep.PDF_QUALITY = 84
ep.OUT_BASE = OUT_DIR
ep.SLIDES_DIR = os.path.join(OUT_DIR, "_tmp_slides")
os.makedirs(ep.SLIDES_DIR, exist_ok=True)
PDF_OUT = os.path.join(OUT_DIR, "정재웅_포트폴리오_2026.pdf")

if __name__ == "__main__":
    ep.build_all()
    gen_pdf = os.path.join(OUT_DIR, "Jaewoong_Jung_Enterprise_Portfolio_2026.pdf")
    if os.path.exists(gen_pdf):
        shutil.move(gen_pdf, PDF_OUT)
    # Clean temporary artifacts so submissions/general_2026 stays crisp
    shutil.rmtree(ep.SLIDES_DIR, ignore_errors=True)
    for extra in ["index.html"]:
        p = os.path.join(OUT_DIR, extra)
        if os.path.exists(p):
            os.remove(p)
    print(f"[DONE] General-Purpose {ep.TOTAL_PAGES}p PDF ready -> {PDF_OUT} ({os.path.getsize(PDF_OUT):,} bytes)")
