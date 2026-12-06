import os
from PIL import Image

SRC_DIR = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\nexon_promotion\assets\sliced_additions"
os.makedirs(OUT_DIR, exist_ok=True)

SLICES = {
    # Page 24: 운영 웹사이트 디자인 정의 (테일즈위버)
    "media_1796597231269_c090cfdf.jpg": [
        ("p24_tw_hokan_full.png", (49, 144, 491, 506)),
        ("p24_tw_benya_hdr.png", (531, 166, 972, 272)),
        ("p24_tw_requiem_hdr.png", (531, 305, 971, 410)),
    ],
    # Page 25: 운영 프로모션 디자인 정의 (클로저스)
    "media_1796597231287_2e111c8f.jpg": [
        ("p25_cl_landing.png", (45, 149, 567, 441)),
        ("p25_cl_hottime.png", (599, 67, 767, 509)),
        ("p25_cl_ingame_banner.png", (807, 70, 974, 259)),
        ("p25_cl_main_banner.png", (806, 295, 974, 400)),
        ("p25_cl_content_banner.png", (822, 443, 959, 509)),
    ],
    # Page 39: 에버플래닛
    "media_1796597231305_34d8ca7b.jpg": [
        ("p39_ep_monster.png", (49, 98, 238, 519)),
        ("p39_ep_valentine.png", (249, 97, 441, 520)),
        ("p39_ep_tani.png", (452, 98, 642, 520)),
        ("p39_ep_kimrose.png", (653, 97, 845, 519)),
        ("p39_ep_bnr_xmas.png", (861, 97, 991, 139)),
        ("p39_ep_bnr_random.png", (862, 150, 990, 190)),
        ("p39_ep_bnr_arena.png", (861, 202, 991, 243)),
    ],
    # Page 40: 삼국지를 품다
    "media_1796597231264_e34d673b.jpg": [
        ("p40_samgukji_web.png", (49, 109, 497, 483)),
        ("p40_samgukji_bus.png", (531, 109, 927, 416)),
    ],
    # Page 41: 군주
    "media_1796597231269_5a945352.jpg": [
        ("p41_gz_superstar.png", (49, 109, 418, 248)),
        ("p41_gz_dispatch.png", (49, 263, 418, 383)),
        ("p41_gz_levelup.png", (49, 398, 419, 499)),
        ("p41_gz_eagle.png", (442, 108, 709, 366)),
        ("p41_gz_confess.png", (736, 109, 991, 367)),
    ],
}

def main():
    total = 0
    for src_fn, items in SLICES.items():
        im = Image.open(os.path.join(SRC_DIR, src_fn)).convert("RGB")
        for out_fn, box in items:
            crop = im.crop(box)
            out_path = os.path.join(OUT_DIR, out_fn)
            crop.save(out_path, "PNG")
            print(f"Saved {out_fn}: {crop.size}")
            total += 1
    print(f"Done! Sliced {total} clean artworks -> {OUT_DIR}")

if __name__ == "__main__":
    main()
