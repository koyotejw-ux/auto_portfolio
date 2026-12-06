import os
import numpy as np
from PIL import Image

SRC_IMG = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded\media_1796596965782_17e6888f.jpg"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\fifa_online3_app\assets\sliced"
os.makedirs(OUT_DIR, exist_ok=True)


def find_box(im, rx1, ry1, rx2, ry2, bg_pt=(10, 100), thresh=18):
    arr = np.array(im)
    bg = arr[bg_pt[1], bg_pt[0]].astype(int)
    sub = arr[ry1:ry2, rx1:rx2].astype(int)
    mask = np.max(np.abs(sub - bg), axis=2) > thresh
    ys = np.where(mask.sum(axis=1) > 12)[0]
    xs = np.where(mask.sum(axis=0) > 12)[0]
    if len(ys) == 0 or len(xs) == 0:
        return (rx1, ry1, rx2, ry2)
    return (rx1 + int(xs[0]), ry1 + int(ys[0]), rx1 + int(xs[-1]) + 1, ry1 + int(ys[-1]) + 1)


def save_crop(im, box, name, inset_x=0, inset_y=0):
    x1, y1, x2, y2 = box
    crop = im.crop((x1 + inset_x, y1 + inset_y, x2 - inset_x, y2 - inset_y))
    crop.save(os.path.join(OUT_DIR, name), "PNG")
    print(f"Saved {name:24s} {crop.size} from {box}")


def main():
    im = Image.open(SRC_IMG).convert("RGB")
    # 5 Portrait Mobile Screens (strip black phone bezel cleanly -> pure app UI)
    # Center Main screen
    b_main = find_box(im, 420, 138, 616, 462)
    save_crop(im, b_main, "fifa_01_main.png", inset_x=7, inset_y=16)

    # Right 2x2 Grid: Recommend, Message, Friends, Settings
    b_rec = find_box(im, 650, 56, 782, 268)
    save_crop(im, b_rec, "fifa_02_recommend.png", inset_x=5, inset_y=10)

    b_msg = find_box(im, 808, 56, 940, 268)
    save_crop(im, b_msg, "fifa_03_message.png", inset_x=5, inset_y=10)

    b_fr = find_box(im, 650, 298, 782, 512)
    save_crop(im, b_fr, "fifa_04_friends.png", inset_x=5, inset_y=10)

    b_set = find_box(im, 808, 298, 940, 512)
    save_crop(im, b_set, "fifa_05_settings.png", inset_x=5, inset_y=10)

    # 6 Individual White Icons on left (y=276..312, x=42..246)
    arr = np.array(im)
    bg = arr[280, 42].astype(int)
    sub = arr[278:310, 42:248].astype(int)
    mask = np.max(np.abs(sub - bg), axis=2) > 30
    col_sum = mask.sum(axis=0)
    bands = []
    in_b = False
    for x, v in enumerate(col_sum):
        if v > 2 and not in_b:
            s = x; in_b = True
        elif v <= 2 and in_b:
            if x - s >= 8:
                bands.append((s, x))
            in_b = False
    if in_b and len(col_sum) - s >= 8:
        bands.append((s, len(col_sum)))
    for i, (bx1, bx2) in enumerate(bands, 1):
        crop = im.crop((42 + bx1 - 3, 276, 42 + bx2 + 3, 312))
        crop.save(os.path.join(OUT_DIR, f"icon_fifa_{i:02d}.png"), "PNG")
    print(f"Saved {len(bands)} icons: {bands}")


if __name__ == "__main__":
    main()
