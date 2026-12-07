import os
from PIL import Image

UPL = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded"
OUT = r"d:\097.flutter_project\auto_portfolio\nexon_promotion\assets\sliced_all"
os.makedirs(OUT, exist_ok=True)

SLICES = {
    # 1. 영웅시대30 (p38)
    "media_1796597231281_1d489f55.jpg": [
        ("hero_ep1_yongho.png", (49, 113, 461, 508)),
        ("hero_levelwarp.png", (493, 114, 881, 297)),
        ("hero_spring_roulette.png", (491, 319, 882, 509)),
    ],
    # 2. 클로저스 (p31)
    "media_1796597231288_dc767ffd.jpg": [
        ("cl_wide1_gift.png", (49, 98, 462, 303)),
        ("cl_wide2_cbt.png", (49, 314, 461, 520)),
        ("cl_vert1_train.png", (475, 97, 666, 484)),
        ("cl_vert2_bapsang.png", (677, 97, 869, 484)),
        ("cl_bnr1.png", (884, 98, 990, 149)),
        ("cl_bnr2.png", (882, 166, 991, 206)),
        ("cl_bnr3.png", (881, 222, 991, 276)),
        ("cl_bnr4.png", (881, 289, 990, 341)),
    ],
    # 3. 엘소드 (p32)
    "media_1796597231287_94bd36bc.jpg": [
        ("el_wide1_job.png", (48, 108, 462, 314)),
        ("el_wide2_pvp.png", (48, 324, 462, 531)),
        ("el_vert_pvp.png", (490, 109, 699, 529)),
        ("el_av1.png", (724, 110, 849, 209)),
        ("el_av2.png", (724, 225, 850, 333)),
        ("el_av3.png", (725, 350, 850, 459)),
        ("el_bnr1.png", (884, 108, 991, 159)),
        ("el_bnr2.png", (883, 176, 991, 216)),
        ("el_bnr3.png", (882, 232, 991, 285)),
        ("el_bnr4.png", (882, 301, 990, 354)),
    ],
    # 4. 크레이지아케이드 (p33)
    "media_1796597231291_a070978e.jpg": [
        ("ca_wide1_12th_a.png", (49, 102, 461, 309)),
        ("ca_wide2_12th_b.png", (49, 319, 461, 524)),
        ("ca_vert1_exam.png", (475, 104, 667, 525)),
        ("ca_vert2_sale.png", (676, 102, 869, 525)),
        ("ca_bnr1.png", (883, 101, 992, 131)),
        ("ca_bnr2.png", (881, 140, 991, 170)),
        ("ca_bnr3.png", (881, 180, 992, 210)),
        ("ca_bnr4.png", (879, 220, 990, 251)),
    ],
    # 5. 카트라이더 (p34)
    "media_1796597231297_0a32f7cb.jpg": [
        ("kt_wide1_quiz.png", (48, 97, 462, 303)),
        ("kt_wide2_puzzle.png", (49, 313, 461, 520)),
        ("kt_vert1_panda.png", (477, 98, 665, 519)),
        ("kt_vert2_tikkeul.png", (676, 96, 869, 519)),
        ("kt_bnr1.png", (879, 97, 991, 153)),
        ("kt_bnr2.png", (880, 163, 990, 217)),
        ("kt_bnr3.png", (880, 228, 991, 265)),
    ],
    # 6. 바람의나라 (p35)
    "media_1796597231292_5d42e4fc.jpg": [
        ("br_wide1_merge.png", (49, 103, 461, 309)),
        ("br_wide2_onehit.png", (49, 319, 461, 524)),
        ("br_vert1_hero.png", (477, 104, 665, 525)),
        ("br_vert2_clash.png", (677, 102, 868, 525)),
        ("br_bnr1.png", (880, 97, 990, 163)),
        ("br_bnr2.png", (883, 178, 991, 237)),
        ("br_bnr3.png", (880, 250, 991, 312)),
    ],
    # 7. 테일즈위버 (p36)
    "media_1796597231274_29368ec2.jpg": [
        ("tw_wide1_hokan.png", (49, 103, 461, 309)),
        ("tw_wide2_benya.png", (49, 319, 461, 525)),
        ("tw_vert1_anne.png", (476, 104, 667, 525)),
        ("tw_vert2_10th.png", (678, 103, 869, 524)),
        ("tw_bnr1.png", (876, 93, 991, 149)),
        ("tw_bnr2.png", (877, 154, 992, 208)),
        ("tw_bnr3.png", (877, 214, 990, 284)),
    ],
    # 8. 피파온라인3 (p37)
    "media_1796597231278_8b156b8b.jpg": [
        ("ff_wide1_gp.png", (48, 108, 462, 312)),
        ("ff_wide2_maint.png", (49, 324, 461, 530)),
        ("ff_portal_main.png", (476, 108, 805, 312)),
        ("ff_vert1_51.png", (491, 336, 634, 536)),
        ("ff_vert2_forecast.png", (652, 324, 791, 526)),
        ("ff_cash_popups.png", (822, 105, 990, 429)),
    ],
}

def main():
    total = 0
    for src_fn, items in SLICES.items():
        im = Image.open(os.path.join(UPL, src_fn)).convert("RGB")
        for out_fn, box in items:
            crop = im.crop(box)
            crop.save(os.path.join(OUT, out_fn), "PNG")
            total += 1
    print(f"Done! Sliced {total} clean individual artworks -> {OUT}")

if __name__ == "__main__":
    main()
