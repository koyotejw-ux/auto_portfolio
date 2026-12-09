import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = r"d:\097.flutter_project\auto_portfolio"
ASSETS = os.path.join(ROOT, "assets")
W, H = 1200, 675
HUB_BG = (10, 15, 26)  # #0A0F1A exact hub card background


def make_circle_bg(circle_rgb):
    """Exact hub standard: 1200x675 #0A0F1A with centered bold brand circle (r=368)."""
    ss = 2
    img = Image.new("RGBA", (W * ss, H * ss), (*HUB_BG, 255))
    d = ImageDraw.Draw(img)
    r = 368 * ss
    cx, cy = (W * ss) // 2, (H * ss) // 2
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(*circle_rgb, 255))
    return img.resize((W, H), Image.Resampling.LANCZOS)


def make_landscape_device(img_path, dev_w=596, dev_h=364, radius=20, bezel=13, fit_mode='top_width', bg_fill=(10, 14, 22), extra_bottom_img=None):
    """Exact nexon_closers_clean_devices.png style sleek dark web bezel with zero distortion."""
    ss = 2
    pad = 44
    cw, ch = (dev_w + pad * 2) * ss, (dev_h + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox, oy = pad * ss, pad * ss
    bw, bh = dev_w * ss, dev_h * ss
    r_out = radius * ss
    r_in = max(8, (radius - 7)) * ss

    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        [ox, oy + 14 * ss, ox + bw, oy + bh + 14 * ss],
        radius=r_out, fill=(0, 0, 0, 145)
    )
    sh = sh.filter(ImageFilter.GaussianBlur(18 * ss))
    canvas = Image.alpha_composite(canvas, sh)

    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle(
        [ox, oy, ox + bw, oy + bh],
        radius=r_out, fill=(22, 30, 46, 255), outline=(66, 82, 108, 255), width=2 * ss
    )
    d.rounded_rectangle(
        [ox + 3 * ss, oy + 3 * ss, ox + bw - 3 * ss, oy + bh - 3 * ss],
        radius=r_out - 3 * ss, fill=(10, 14, 22, 255)
    )

    sw, sh_in = (dev_w - bezel * 2) * ss, (dev_h - bezel * 2) * ss
    viewport = Image.new("RGB", (sw, sh_in), bg_fill)
    src = Image.open(img_path).convert("RGB")

    if extra_bottom_img is not None:
        top_h = int(round(sw * (src.height / src.width)))
        top_res = src.resize((sw, top_h), Image.Resampling.LANCZOS)
        sub = Image.open(extra_bottom_img).convert("RGB")
        bot_w = int(round(sw * 0.86))
        bot_h = int(round(bot_w * (sub.height / sub.width)))
        total_h = top_h + 24 * ss + bot_h
        start_y = max(0, (sh_in - total_h) // 2)
        viewport.paste(top_res, (0, start_y))
        viewport.paste(sub.resize((bot_w, bot_h), Image.Resampling.LANCZOS), ((sw - bot_w) // 2, start_y + top_h + 24 * ss))
    elif fit_mode == 'top_width':
        sc = sw / src.width
        nh = int(round(src.height * sc))
        res = src.resize((sw, nh), Image.Resampling.LANCZOS)
        if nh >= sh_in:
            viewport.paste(res.crop((0, 0, sw, sh_in)), (0, 0))
        else:
            viewport.paste(res, (0, (sh_in - nh) // 2))
    else:
        sc = min(sw / src.width, sh_in / src.height)
        nw, nh = int(round(src.width * sc)), int(round(src.height * sc))
        res = src.resize((nw, nh), Image.Resampling.LANCZOS)
        viewport.paste(res, ((sw - nw) // 2, (sh_in - nh) // 2))

    mask = Image.new("L", (sw, sh_in), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh_in - 1], radius=r_in, fill=255)
    canvas.paste(viewport, (ox + bezel * ss, oy + bezel * ss), mask)

    return canvas.resize((dev_w + pad * 2, dev_h + pad * 2), Image.Resampling.LANCZOS)


def make_portrait_phone_native(img_path, screen_h=500, radius=26, bezel=10):
    """Exact native-aspect-ratio portrait smartphone bezel (0% aspect distortion!)."""
    src = Image.open(img_path).convert("RGB")
    ar = src.width / src.height
    screen_w = int(round(screen_h * ar))
    dev_w = screen_w + bezel * 2
    dev_h = screen_h + bezel * 2

    ss = 2
    pad = 40
    cw, ch = (dev_w + pad * 2) * ss, (dev_h + pad * 2) * ss
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox, oy = pad * ss, pad * ss
    bw, bh = dev_w * ss, dev_h * ss
    r_out = radius * ss
    r_in = (radius - 7) * ss

    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        [ox, oy + 14 * ss, ox + bw, oy + bh + 14 * ss],
        radius=r_out, fill=(0, 0, 0, 155)
    )
    sh = sh.filter(ImageFilter.GaussianBlur(16 * ss))
    canvas = Image.alpha_composite(canvas, sh)

    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle(
        [ox, oy, ox + bw, oy + bh],
        radius=r_out, fill=(18, 24, 36, 255), outline=(72, 88, 114, 255), width=2 * ss
    )
    d.rounded_rectangle(
        [ox + 3 * ss, oy + 3 * ss, ox + bw - 3 * ss, oy + bh - 3 * ss],
        radius=r_out - 3 * ss, fill=(8, 12, 18, 255)
    )

    sw, sh_in = screen_w * ss, screen_h * ss
    scr = src.resize((sw, sh_in), Image.Resampling.LANCZOS)
    mask = Image.new("L", (sw, sh_in), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh_in - 1], radius=r_in, fill=255)
    canvas.paste(scr, (ox + bezel * ss, oy + bezel * ss), mask)

    return canvas.resize((dev_w + pad * 2, dev_h + pad * 2), Image.Resampling.LANCZOS)


def build_single_web_thumb(out_name, circle_rgb, screen_path, fit_mode='top_width', extra_bottom_img=None):
    bg = make_circle_bg(circle_rgb)
    dev = make_landscape_device(screen_path, dev_w=596, dev_h=364, radius=20, bezel=13,
                                fit_mode=fit_mode, extra_bottom_img=extra_bottom_img)
    bg.alpha_composite(dev, ((W - dev.width) // 2, (H - dev.height) // 2))
    out_p = os.path.join(ASSETS, out_name)
    bg.convert("RGB").save(out_p, "PNG")
    print(f"Saved {out_name} (Closers-Matched Web Bezel)")


def build_dual_mobile_thumb(out_name, circle_rgb, left_screen, right_screen):
    """Exact AIA/ZeroPass dual overlapping portrait phone composition with 100% native aspect ratio."""
    bg = make_circle_bg(circle_rgb)
    p_left = make_portrait_phone_native(left_screen, screen_h=464, radius=26, bezel=9)
    p_right = make_portrait_phone_native(right_screen, screen_h=516, radius=28, bezel=10)
    total_span = 540
    left_x = (W - total_span) // 2 - 40
    right_x = left_x + 236
    bg.alpha_composite(p_left, (left_x, (H - p_left.height) // 2 + 16))
    bg.alpha_composite(p_right, (right_x, (H - p_right.height) // 2 - 4))
    out_p = os.path.join(ASSETS, out_name)
    bg.convert("RGB").save(out_p, "PNG")
    print(f"Saved {out_name} (Native-Ratio Dual Mobile Bezel)")


def main():
    build_dual_mobile_thumb(
        "fifa_online3_app_clean_devices.png",
        (13, 148, 136),  # #0D9488 Stadium Pitch Teal
        os.path.join(ROOT, "fifa_online3_app", "assets", "sliced", "fifa_02_recommend.png"),
        os.path.join(ROOT, "fifa_online3_app", "assets", "sliced", "fifa_01_main.png"),
    )
    build_single_web_thumb(
        "hero30_web_clean_devices.png",
        (217, 119, 6),   # #D97706 Imperial Wuxia Gold
        os.path.join(ROOT, "hero30_web", "assets", "sliced", "hero30_main_portal.png"),
        extra_bottom_img=os.path.join(ROOT, "hero30_web", "assets", "sliced", "hero30_thumb_carousel.png"),
    )
    build_single_web_thumb(
        "nexon_game_uxui_clean_devices.png",
        (0, 140, 210),   # #008CD2 Nexon Azure Blue
        os.path.join(ROOT, "nexon_game_uxui", "assets", "sliced", "srpg_combat.png"),
        fit_mode='contain',
    )
    build_single_web_thumb(
        "soulark_clean_devices.png",
        (2, 132, 199),   # #0284C7 Cosmic Cyan-Blue
        os.path.join(ROOT, "soulark_game", "assets", "sliced", "hero_combat.png"),
    )
    build_single_web_thumb(
        "ynk_korea_clean_devices.png",
        (16, 185, 129),  # #10B981 YNK Emerald
        os.path.join(ROOT, "ynk_korea", "assets", "sliced", "web_rohan_tobe.png"),
    )
    build_single_web_thumb(
        "agency_web_3d_clean_devices.png",
        (79, 70, 229),   # #4F46E5 Agency Indigo
        os.path.join(ROOT, "agency_web_3d", "assets", "sliced", "bm_wapl_main.png"),
    )


if __name__ == "__main__":
    main()
