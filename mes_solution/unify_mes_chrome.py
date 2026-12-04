import os
from PIL import Image, ImageDraw, ImageFont

BASE_DIR = r"d:\097.flutter_project\auto_portfolio\mes_solution"
OUT_DIR = os.path.join(BASE_DIR, "behance_slides")

SAM_BLUE = (0, 85, 255)
SAM_BLUE_LIGHT = (96, 165, 250)
BORDER_LIGHT = (226, 232, 240)
BORDER_DARK = (30, 41, 59)
TEXT_SUB = (71, 85, 105)
TEXT_MUTED_L = (148, 163, 184)
TEXT_MUTED_D = (100, 116, 139)

# Exact 15-page order in mes_solution/index.html
# (filename, page_num, updated_korean_pill_or_None, replace_top_right_header)
ORDER = [
    ("slide_01.png", 1, None, False),
    ("slide_02.png", 2, None, True),
    ("slide_03.png", 3, None, True),
    ("slide_04.png", 4, None, True),
    ("slide_05.png", 5, None, True),
    ("slide_06.png", 6, None, True),
    ("slide_07.png", 7, None, True),
    ("slide_13.png", 8, None, True),
    ("slide_08.png", 9, "09  핵심 기능 · 공정 스케줄러", True),
    ("slide_09.png", 10, "10  핵심 기능 · 품질 & LOT 추적", True),
    ("slide_10.png", 11, "11  프로덕션 화면", True),
    ("slide_14.png", 12, None, True),
    ("slide_15.png", 13, None, True),
    ("slide_11.png", 14, "14  비즈니스 임팩트", True),
    ("slide_12.png", 15, None, False),
]


def get_font(size, weight='bold'):
    candidates = {
        'black': ["Pretendard-Black.ttf", "Pretendard-ExtraBold.ttf", "malgunbd.ttf"],
        'bold': ["Pretendard-Bold.ttf", "malgunbd.ttf"],
        'medium': ["Pretendard-Medium.ttf", "malgun.ttf"],
    }
    font_paths = [r"C:\Windows\Fonts", r"C:\Users\coyot\AppData\Local\Microsoft\Windows\Fonts"]
    for fn in candidates.get(weight, candidates['bold']):
        for d in font_paths:
            fp = os.path.join(d, fn)
            if os.path.exists(fp):
                try:
                    return ImageFont.truetype(fp, int(round(size * 1.33)))
                except Exception:
                    pass
    return ImageFont.load_default()


def draw_pill(draw, left_x, cy, text, font, dark=False):
    tw = draw.textlength(text, font=font)
    bw = tw + 24
    h = 26
    x1, y1 = left_x, cy - h // 2
    x2, y2 = left_x + bw, cy + h // 2
    if dark:
        bg, bd, tc = (15, 35, 75), (59, 130, 246), (147, 197, 253)
    else:
        bg, bd, tc = (239, 246, 255), (59, 130, 246), SAM_BLUE
    draw.rounded_rectangle([x1, y1, x2, y2], radius=h // 2, fill=bg, outline=bd, width=1)
    draw.text(((x1 + x2) // 2, cy), text, font=font, fill=tc, anchor='mm')


def unify_all():
    total = len(ORDER)
    pdf_images = []

    for fn, pos, new_pill, fix_right_hdr in ORDER:
        p = os.path.join(OUT_DIR, fn)
        im = Image.open(p).convert('RGB')
        draw = ImageDraw.Draw(im)

        bg_bot = im.getpixel((50, 1045))
        bg_top = im.getpixel((50, 78))
        bg_tr = im.getpixel((1870, 78))
        is_dark_bot = (bg_bot[0] + bg_bot[1] + bg_bot[2]) / 3 < 90
        is_dark_top = (bg_top[0] + bg_top[1] + bg_top[2]) / 3 < 90

        # 1. Update top-left pill number cleanly on shifted slides (pos 09, 10, 11, 14)
        if new_pill:
            draw.rectangle([96, 58, 560, 98], fill=bg_top)
            draw_pill(draw, 100, 78, new_pill, get_font(10.5, 'bold'), dark=is_dark_top)

        # 2. Unify top-right header text across all content slides (remove company name 코드브릿지엑스)
        if fix_right_hdr:
            draw.rectangle([1560, 56, 1830, 98], fill=bg_tr)
            draw.text((1820, 78), "SAM MES & ERP", font=get_font(10.5, 'medium'), fill=(148, 163, 184), anchor='rm')

        # 3. Unify bottom footer (y = 990..1080) cleanly matching slide theme
        draw.rectangle([0, 990, 1920, 1080], fill=bg_bot)
        line_col = BORDER_DARK if is_dark_bot else BORDER_LIGHT
        draw.line([(100, 995), (1820, 995)], fill=line_col, width=1)

        brand_col = SAM_BLUE_LIGHT if is_dark_bot else SAM_BLUE
        sub_col = TEXT_MUTED_D if is_dark_bot else TEXT_MUTED_L
        page_col = TEXT_MUTED_L if is_dark_bot else TEXT_SUB

        draw.text((100, 1018), "SAM MES & ERP", font=get_font(11.5, 'bold'), fill=brand_col)
        draw.text((238, 1018), "·   역할별 맞춤 화면 제공 MES · ERP 통합 생산관리 플랫폼", font=get_font(11, 'medium'), fill=sub_col)
        draw.text((1820, 1018), f"PAGE {pos:02d} / {total:02d}", font=get_font(11.5, 'black'), fill=page_col, anchor='rt')

        im.save(p, quality=95)
        pdf_images.append(im)
        print(f"Unified {pos:02d}/{total:02d} ({fn}) dark_bot={is_dark_bot} pill_updated={bool(new_pill)}")

    # Recompile standalone 15p PDF
    pdf_path = os.path.join(BASE_DIR, "MES_Solution_Portfolio.pdf")
    pdf_images[0].save(pdf_path, save_all=True, append_images=pdf_images[1:], resolution=100.0)
    print(f"Compiled 15p standalone PDF -> {pdf_path}")


if __name__ == "__main__":
    unify_all()
