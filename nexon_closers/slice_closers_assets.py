import os
from PIL import Image

ASSETS = r"d:\097.flutter_project\auto_portfolio\nexon_closers\assets"
OUT = os.path.join(ASSETS, "sliced")
os.makedirs(OUT, exist_ok=True)

SLICES = {
    "04_breakpoints_6step.png": [
        ("bp1_1920.png", (0, 0, 331, 211)),
        ("bp2_1660.png", (411, 0, 695, 211)),
        ("bp3_1360.png", (774, 0, 969, 210)),
        ("bp4_1088.png", (715, 297, 877, 510)),
        ("bp5_816.png", (408, 297, 539, 549)),
        ("bp6_543.png", (142, 297, 224, 549)),
    ],
    "05_gnb_interaction.jpg": [
        ("gnb_open.png", (59, 197, 495, 474)),
        ("gnb_closed.png", (529, 197, 964, 474)),
    ],
    "06_contents_hover.jpg": [
        ("hover_default.png", (59, 181, 494, 459)),
        ("hover_active.png", (529, 181, 964, 459)),
    ],
    "07_subpages_6screens.png": [
        ("sub1_login.png", (0, 0, 321, 205)),
        ("sub2_movie.png", (351, 0, 672, 205)),
        ("sub3_intro.png", (702, 0, 1023, 205)),
        ("sub4_gmnote.png", (0, 291, 321, 496)),
        ("sub5_board.png", (351, 291, 672, 496)),
        ("sub6_download.png", (702, 291, 1023, 496)),
    ],
}

def main():
    total = 0
    for fn, items in SLICES.items():
        im = Image.open(os.path.join(ASSETS, fn)).convert("RGBA")
        for out_fn, box in items:
            crop = im.crop(box)
            crop.save(os.path.join(OUT, out_fn), "PNG")
            total += 1
    print(f"Done! Sliced {total} clean Closers screens -> {OUT}")

if __name__ == "__main__":
    main()
