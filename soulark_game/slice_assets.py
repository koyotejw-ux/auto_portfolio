import os
import numpy as np
from PIL import Image

SRC_DIR = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\soulark_game\assets\sliced"
os.makedirs(OUT_DIR, exist_ok=True)

FILES = {
    "p4_intro":   "media_1796562353350_9b919885.jpg",
    "p5_sys":     "media_1796562353349_d7baea2a.jpg",
    "p6_ugui":    "media_1796562353350_b6312ab8.jpg",
    "p7_combat":  "media_1796562353352_b1c54e61.jpg",
    "p8_world":   "media_1796562353353_ee6dd898.jpg",
    "p9_content": "media_1796562353350_b88e7a39.jpg",
}


def load(key):
    return Image.open(os.path.join(SRC_DIR, FILES[key])).convert("RGB")


def find_box(im, rx1, ry1, rx2, ry2, bg_pt=(10, 100), thresh=24):
    arr = np.array(im)
    bg = arr[bg_pt[1], bg_pt[0]].astype(int)
    sub = arr[ry1:ry2, rx1:rx2].astype(int)
    mask = np.max(np.abs(sub - bg), axis=2) > thresh
    ys = np.where(mask.sum(axis=1) > 15)[0]
    xs = np.where(mask.sum(axis=0) > 15)[0]
    if len(ys) == 0 or len(xs) == 0:
        return (rx1, ry1, rx2, ry2)
    return (rx1 + int(xs[0]), ry1 + int(ys[0]), rx1 + int(xs[-1]) + 1, ry1 + int(ys[-1]) + 1)


def save_crop(im, box, name, inset=0):
    x1, y1, x2, y2 = box
    crop = im.crop((x1 + inset, y1 + inset, x2 - inset, y2 - inset))
    p = os.path.join(OUT_DIR, name)
    crop.save(p, "PNG")
    print(f"Saved {name:28s} {crop.size} from {box}")


def main():
    # 1. Page 04: Title screen inside phone mockup (bottom-left)
    im4 = load("p4_intro")
    # Phone frame is roughly x=42..308, y=365..505; inner screen inside bezel
    save_crop(im4, (51, 376, 297, 496), "title_screen.png", inset=0)

    # 2. Page 05: Large Combat Hero Screen + Individual Sliced Icons
    im5 = load("p5_sys")
    b_hero = find_box(im5, 420, 62, 910, 345)
    save_crop(im5, b_hero, "hero_combat.png", inset=9)
    save_crop(im5, (48, 270, 254, 314), "icon_strip.png", inset=0)
    ic_strip = im5.crop((48, 270, 254, 314))
    icon_bands = [(6, 35), (39, 72), (76, 109), (114, 138), (140, 158), (160, 177), (178, 199)]
    for idx, (ix1, ix2) in enumerate(icon_bands, 1):
        sub_ic = ic_strip.crop((ix1, 2, ix2, 42))
        sub_ic.save(os.path.join(OUT_DIR, f"icon_{idx:02d}.png"), "PNG")
    print(f"Saved 7 individual game icons (icon_01..07.png)")

    # 3. Page 06: Unity3D UGUI Editor + Sub-panels (Gacha Canvas & Inspector) + Prefab Tree
    im6 = load("p6_ugui")
    b_ugui = find_box(im6, 40, 130, 620, 434)
    save_crop(im6, b_ugui, "unity_ugui.png", inset=1)
    ug_im = Image.open(os.path.join(OUT_DIR, "unity_ugui.png"))
    # Clean inner Gacha/Shop 3-card UGUI viewport & RectTransform Inspector (zero tab bar bleed)
    ug_im.crop((39, 54, 393, 183)).save(os.path.join(OUT_DIR, "ugui_canvas_gacha.png"), "PNG")
    ug_im.crop((422, 23, 546, 279)).save(os.path.join(OUT_DIR, "ugui_inspector.png"), "PNG")
    print("Saved ugui_canvas_gacha.png & ugui_inspector.png")
    b_pref = find_box(im6, 630, 130, 965, 338)
    save_crop(im6, b_pref, "unity_prefab.png", inset=1)

    # 4. Standard 2x3 Grid (Pages 07, 08, 09)
    rows = [(112, 281), (325, 494)]
    cols = [(48, 339), (365, 656), (681, 972)]

    grid_specs = [
        ("p7_combat", [
            "combat_01_stage.png", "combat_02_normal.png", "combat_03_levelup.png",
            "combat_04_boss.png", "combat_05_arena_buff.png", "combat_06_reward.png",
        ]),
        ("p8_world", [
            "world_01_town.png", "world_02_gather.png", "world_03_map.png",
            "world_04_exchange.png", "world_05_boss_intrude.png", "world_06_boss_raid.png",
        ]),
        ("p9_content", [
            "content_01_pocha.png", "content_02_arena.png", "content_03_codex.png",
            "content_04_roulette.png", "content_05_comics.png", "content_06_bopae.png",
        ]),
    ]

    for key, names in grid_specs:
        im = load(key)
        idx = 0
        for ry1, ry2 in rows:
            for cx1, cx2 in cols:
                # 6px clean inset strips dark tablet bezel leaving pure 16:9 game viewport
                save_crop(im, (cx1, ry1, cx2, ry2), names[idx], inset=6)
                idx += 1


if __name__ == "__main__":
    main()
