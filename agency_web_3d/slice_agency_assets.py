import os
from PIL import Image

SRC_DIR = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\agency_web_3d\assets\sliced"
os.makedirs(OUT_DIR, exist_ok=True)

# 3x2 grid inner screen bounds (trimming outer dark bezel ~8px)
COLS = [(48, 327), (365, 644), (681, 960)]
ROWS = [(103, 265), (333, 495)]

SLICES = {
    # Page 78: BM소프트 & CND 6 screens
    "media_1796597560366_ae291203.jpg": [
        ("bm_wapl_main.png", (COLS[0][0], ROWS[0][0], COLS[0][1], ROWS[0][1])),
        ("cnd_interior_main.png", (COLS[1][0], ROWS[0][0], COLS[1][1], ROWS[0][1])),
        ("cnd_sports_main.png", (COLS[2][0], ROWS[0][0], COLS[2][1], ROWS[0][1])),
        ("bm_wapl_bracket.png", (COLS[0][0], ROWS[1][0], COLS[0][1], ROWS[1][1])),
        ("cnd_interior_biz.png", (COLS[1][0], ROWS[1][0], COLS[1][1], ROWS[1][1])),
        ("cnd_sports_intro.png", (COLS[2][0], ROWS[1][0], COLS[2][1], ROWS[1][1])),
    ],
    # Page 79: CND 6 corporate/brand websites
    "media_1796597560365_daafc0aa.jpg": [
        ("cnd_vitzro_main.png", (COLS[0][0], ROWS[0][0], COLS[0][1], ROWS[0][1])),
        ("cnd_csd.png", (COLS[1][0], ROWS[0][0], COLS[1][1], ROWS[0][1])),
        ("cnd_fisheye.png", (COLS[2][0], ROWS[0][0], COLS[2][1], ROWS[0][1])),
        ("cnd_vitzro_about.png", (COLS[0][0], ROWS[1][0], COLS[0][1], ROWS[1][1])),
        ("cnd_coop_webzine.png", (COLS[1][0], ROWS[1][0], COLS[1][1], ROWS[1][1])),
        ("cnd_daehyun.png", (COLS[2][0], ROWS[1][0], COLS[2][1], ROWS[1][1])),
    ],
    # Page 80: 3D & Offline Branding (6 artworks)
    "media_1796597560222_0b6282a6.jpg": [
        ("sign_hwaroga.png", (49, 115, 580, 217)),
        ("wall_odeng.png", (610, 84, 961, 247)),
        ("int3d_1_lounge.png", (48, 299, 266, 465)),
        ("int3d_2_exterior.png", (281, 302, 497, 465)),
        ("int3d_3_big6.png", (514, 302, 730, 465)),
        ("int3d_4_retail.png", (747, 301, 961, 464)),
    ],
}

def main():
    total = 0
    for src_fn, items in SLICES.items():
        im = Image.open(os.path.join(SRC_DIR, src_fn)).convert("RGB")
        for out_fn, box in items:
            crop = im.crop(box)
            crop.save(os.path.join(OUT_DIR, out_fn), "PNG")
            print(f"Saved {out_fn}: {crop.size}")
            total += 1
    print(f"Done! Sliced {total} BM소프트/CND artworks -> {OUT_DIR}")

if __name__ == "__main__":
    main()
