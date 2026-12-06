import os
import numpy as np
from PIL import Image

SRC_DIR = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\nexon_game_uxui\assets\sliced"
os.makedirs(OUT_DIR, exist_ok=True)

FILES = {
    "p10_intro":     "media_1796573464671_9ffc388c.jpg",
    "p11_hero_sys":  "media_1796573464668_2d1e92d5.jpg",
    "p12_hero_ba":   "media_1796573464671_c6b9ec8c.jpg",
    "p13_hero_6":    "media_1796573464669_dbfe61c1.jpg",
    "p14_ox_sys":    "media_1796573464670_89754e7e.jpg",
    "p15_ox_anim":   "media_1796573464667_2914c972.jpg",
    "p16_ox_6":      "media_1796573464675_0af29d56.jpg",
    "p17_3d":        "media_1796573464669_7d6d4e3e.jpg",
    "p18_srpg_bi":   "media_1796573464668_4042ee1f.jpg",
}


def load(key):
    return Image.open(os.path.join(SRC_DIR, FILES[key])).convert("RGB")


def find_box(im, rx1, ry1, rx2, ry2, bg_pt=(10, 100), thresh=22):
    arr = np.array(im)
    bg = arr[bg_pt[1], bg_pt[0]].astype(int)
    sub = arr[ry1:ry2, rx1:rx2].astype(int)
    mask = np.max(np.abs(sub - bg), axis=2) > thresh
    ys = np.where(mask.sum(axis=1) > 12)[0]
    xs = np.where(mask.sum(axis=0) > 12)[0]
    if len(ys) == 0 or len(xs) == 0:
        return (rx1, ry1, rx2, ry2)
    return (rx1 + int(xs[0]), ry1 + int(ys[0]), rx1 + int(xs[-1]) + 1, ry1 + int(ys[-1]) + 1)


def save_crop(im, box, name, inset=0):
    x1, y1, x2, y2 = box
    crop = im.crop((x1 + inset, y1 + inset, x2 - inset, y2 - inset))
    p = os.path.join(OUT_DIR, name)
    crop.save(p, "PNG")
    print(f"Saved {name:28s} {crop.size} from {box}")


def slice_icon_row(im, rx1, ry1, rx2, ry2, prefix, min_w=8):
    arr = np.array(im)
    bg = arr[ry1, rx1].astype(int)
    sub = arr[ry1:ry2, rx1:rx2].astype(int)
    mask = np.max(np.abs(sub - bg), axis=2) > 22
    col_sum = mask.sum(axis=0)
    bands = []
    in_b = False
    for x, v in enumerate(col_sum):
        if v > 2 and not in_b:
            s = x; in_b = True
        elif v <= 2 and in_b:
            if x - s >= min_w:
                bands.append((s, x))
            in_b = False
    if in_b and len(col_sum) - s >= min_w:
        bands.append((s, len(col_sum)))
    for i, (bx1, bx2) in enumerate(bands, 1):
        pad = 2
        crop = im.crop((max(rx1, rx1 + bx1 - pad), ry1, min(rx2, rx1 + bx2 + pad), ry2))
        crop.save(os.path.join(OUT_DIR, f"{prefix}_{i:02d}.png"), "PNG")
    print(f"Saved {len(bands)} icons for {prefix}: {bands}")


def main():
    # 1. Page 11: 영웅시대30 Large World Screen + 7 Icons
    im11 = load("p11_hero_sys")
    b_w = find_box(im11, 495, 76, 792, 305)
    save_crop(im11, b_w, "hero30_world_lg.png", inset=8)
    slice_icon_row(im11, 45, 290, 255, 322, "icon_hero", min_w=7)

    # 2. Page 12: 영웅시대30 Before (3) & After (3)
    im12 = load("p12_hero_ba")
    save_crop(im12, find_box(im12, 125, 145, 360, 315), "hero30_before_1.png", inset=1)
    save_crop(im12, find_box(im12, 48, 325, 232, 468), "hero30_before_2.png", inset=1)
    save_crop(im12, find_box(im12, 240, 325, 428, 468), "hero30_before_3.png", inset=1)
    save_crop(im12, find_box(im12, 578, 96, 940, 362), "hero30_after_1.png", inset=1)
    save_crop(im12, find_box(im12, 535, 368, 745, 532), "hero30_after_2.png", inset=1)
    save_crop(im12, find_box(im12, 748, 368, 965, 532), "hero30_after_3.png", inset=1)

    # 3. Page 13: 영웅시대30 6 Screens (2x3)
    im13 = load("p13_hero_6")
    # Detect exact 2x3 boxes cleanly
    r13 = [(134, 298), (341, 505)]
    c13 = [(157, 368), (392, 603), (627, 838)]
    names13 = [
        "hero30_01_server.png", "hero30_02_loading.png", "hero30_03_newchar.png",
        "hero30_04_vault.png", "hero30_05_custom.png", "hero30_06_combat.png",
    ]
    idx = 0
    for ry1, ry2 in r13:
        for cx1, cx2 in c13:
            b = find_box(im13, cx1 - 6, ry1 - 6, cx2 + 6, ry2 + 6)
            save_crop(im13, b, names13[idx], inset=6)
            idx += 1

    # 4. Page 14: OX? OX! Large Combat Screen + 5 Icons
    im14 = load("p14_ox_sys")
    b_ox = find_box(im14, 455, 76, 845, 306)
    save_crop(im14, b_ox, "ox_hero_combat.png", inset=8)
    slice_icon_row(im14, 42, 286, 250, 326, "icon_ox", min_w=12)

    # 5. Page 15: OX? OX! 4 Animation Frames + Unity3D Prefab Tree
    im15 = load("p15_ox_anim")
    anim_xs = [(35, 255), (275, 495), (515, 735), (755, 975)]
    for i, (ax1, ax2) in enumerate(anim_xs, 1):
        b = find_box(im15, ax1, 136, ax2, 270)
        save_crop(im15, b, f"ox_anim_{i:02d}.png", inset=1)
    save_crop(im15, find_box(im15, 375, 330, 650, 500), "ox_unity_prefab.png", inset=1)

    # 6. Page 16: OX? OX! 6 Screens (2x3)
    im16 = load("p16_ox_6")
    r16 = [(112, 290), (328, 505)]
    c16 = [(42, 355), (360, 665), (675, 980)]
    names16 = [
        "ox_01_login.png", "ox_02_minigame.png", "ox_03_correct.png",
        "ox_04_item.png", "ox_05_ranking.png", "ox_06_result.png",
    ]
    idx = 0
    for ry1, ry2 in r16:
        for cx1, cx2 in c16:
            b = find_box(im16, cx1, ry1, cx2, ry2)
            save_crop(im16, b, names16[idx], inset=7)
            idx += 1

    # 7. Page 17: 3D B Project (2 Renders)
    im17 = load("p17_3d")
    save_crop(im17, find_box(im17, 40, 155, 500, 420), "bproj_3d_insect.png", inset=1)
    save_crop(im17, find_box(im17, 520, 155, 985, 420), "bproj_3d_strategy.png", inset=1)

    # 8. Page 18: SRPG 2 Screens + Pro Baseball 2K BI
    im18 = load("p18_srpg_bi")
    save_crop(im18, find_box(im18, 40, 125, 498, 385), "srpg_combat.png", inset=1)
    save_crop(im18, find_box(im18, 520, 125, 975, 385), "srpg_status.png", inset=1)
    save_crop(im18, find_box(im18, 380, 408, 655, 535), "bi_probaseball2k.png", inset=2)


if __name__ == "__main__":
    main()
