import os
import numpy as np
from PIL import Image

SRC_IMG = r"C:\Users\coyot\.gemini\antigravity\brain\d1fff202-4653-48a7-88e3-62ddfb51086d\.user_uploaded\media_1796596965772_496ee19f.jpg"
OUT_DIR = r"d:\097.flutter_project\auto_portfolio\hero30_web\assets\sliced"
os.makedirs(OUT_DIR, exist_ok=True)


def find_box(im, rx1, ry1, rx2, ry2, bg_pt=(10, 100), thresh=18):
    arr = np.array(im)
    bg = arr[bg_pt[1], bg_pt[0]].astype(int)
    sub = arr[ry1:ry2, rx1:rx2].astype(int)
    mask = np.max(np.abs(sub - bg), axis=2) > thresh
    ys = np.where(mask.sum(axis=1) > 10)[0]
    xs = np.where(mask.sum(axis=0) > 10)[0]
    if len(ys) == 0 or len(xs) == 0:
        return (rx1, ry1, rx2, ry2)
    return (rx1 + int(xs[0]), ry1 + int(ys[0]), rx1 + int(xs[-1]) + 1, ry1 + int(ys[-1]) + 1)


def save_crop(im, box, name, inset=0):
    x1, y1, x2, y2 = box
    crop = im.crop((x1 + inset, y1 + inset, x2 - inset, y2 - inset))
    crop.save(os.path.join(OUT_DIR, name), "PNG")
    print(f"Saved {name:24s} {crop.size} from {box}")


def main():
    im = Image.open(SRC_IMG).convert("RGB")
    # 1. Left Main Portal Screen (top-left)
    save_crop(im, find_box(im, 48, 178, 566, 360), "hero30_main_portal.png", inset=1)
    # 2. Bottom-Left 3-Item Thumbnail Carousel
    save_crop(im, find_box(im, 120, 384, 498, 456), "hero30_thumb_carousel.png", inset=1)
    # 3. Right 3 Parallax Depth Layers: Background, 1Depth Particles, 2Depth Character
    save_crop(im, find_box(im, 620, 178, 956, 254), "layer_01_bg.png", inset=1)
    save_crop(im, (680, 294, 900, 360), "layer_02_particles.png", inset=0)
    save_crop(im, find_box(im, 680, 392, 910, 512), "layer_03_character.png", inset=0)


if __name__ == "__main__":
    main()
