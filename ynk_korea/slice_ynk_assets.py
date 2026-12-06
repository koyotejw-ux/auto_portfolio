import os
from PIL import Image

SRC_DIR = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\ynk_korea\assets\sliced"
os.makedirs(OUT_DIR, exist_ok=True)

SLICES = {
    # Page 43: 로한 시공의탑 웹게임 UI 컨셉 & 시스템
    "media_1796597369125_95375daa.jpg": [
        # 4 UI screens (trim outer grey bezel slightly for crisp inner game screen)
        ("rohan_ui_battle.png", (526, 70, 805, 286)),
        ("rohan_ui_char.png", (354, 351, 533, 490)),
        ("rohan_ui_mypage.png", (576, 351, 755, 490)),
        ("rohan_ui_login.png", (793, 351, 972, 490)),
        # 6 Game Icons
        ("rohan_icon_1.png", (48, 278, 74, 304)),
        ("rohan_icon_2.png", (86, 278, 112, 304)),
        ("rohan_icon_3.png", (124, 278, 151, 304)),
        ("rohan_icon_4.png", (163, 278, 189, 304)),
        ("rohan_icon_5.png", (202, 278, 228, 304)),
        ("rohan_icon_6.png", (240, 278, 267, 304)),
    ],
    # Page 44: 로한 시공의탑 인터랙션 & 3D 주사위 애니메이션
    "media_1796597369118_9a3dd364.jpg": [
        ("rohan_anim_step1.png", (50, 225, 276, 397)),
        ("rohan_anim_dice.png", (338, 224, 417, 397)),
        ("rohan_anim_step3.png", (474, 225, 701, 397)),
        ("rohan_anim_step4.png", (760, 226, 982, 395)),
    ],
    # Page 45: 운영 웹사이트 디자인 정의
    "media_1796597369126_e93d7dc8.jpg": [
        ("web_rohan_asis.png", (41, 237, 260, 378)),
        ("web_rohan_tobe.png", (268, 158, 695, 453)),
        ("web_seal.png", (750, 67, 960, 190)),
        ("web_sting.png", (751, 226, 960, 349)),
        ("web_crepas.png", (749, 384, 961, 508)),
    ],
    # Page 46: 마이크로 티저 · 가이드 · 플래시 미니게임
    "media_1796597369127_fd457591.jpg": [
        ("teaser_sting_main.png", (54, 138, 293, 326)),
        ("teaser_sting_rock.png", (332, 138, 577, 326)),
        ("guide_sting_weapon.png", (613, 138, 926, 233)),
        ("flash_sting_minigame.png", (613, 266, 926, 500)),
        ("content_crepas.png", (44, 359, 291, 503)),
        ("content_sting.png", (332, 359, 578, 501)),
    ],
    # Page 47: 서비스 웹사이트 운영 프로모션 5종
    "media_1796597369126_9a19e6db.jpg": [
        ("promo_rot.png", (51, 122, 408, 293)),
        ("promo_seal_summer.png", (50, 332, 409, 528)),
        ("promo_clan_match.png", (464, 61, 697, 351)),
        ("promo_gm_order.png", (464, 390, 688, 524)),
        ("promo_tarot_gacha.png", (727, 132, 965, 476)),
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
    print(f"Done! Sliced {total} YNK Korea artworks -> {OUT_DIR}")

if __name__ == "__main__":
    main()
