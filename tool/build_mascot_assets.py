"""Cắt, thu nhỏ và nén bộ ảnh Ốc trong docs/images thành asset của ứng dụng.

Chạy từ thư mục gốc dự án:  python -X utf8 tool/build_mascot_assets.py
"""
from pathlib import Path

from PIL import Image, ImageChops

SRC = Path("docs/images/CashFlow-Oc-Complete-60")
INC = SRC / "assets/_incoming"
OUT = Path("assets")
RES = Path("android/app/src/main/res")
INDIGO = (0x1E, 0x23, 0x57)


def load(path):
    return Image.open(path).convert("RGBA")


def fit(im, size):
    # Thu nhỏ với alpha nhân sẵn để viền không bị quầng sáng.
    return im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def webp(im, path, quality=88):
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, "WEBP", quality=quality, alpha_quality=95, method=6)


def centred(mark, size, ratio, background=None):
    """Đặt [mark] (đã cắt sát) vào giữa khung vuông, cạnh dài chiếm [ratio]."""
    canvas = Image.new("RGBA", (size, size), background or (0, 0, 0, 0))
    scale = size * ratio / max(mark.size)
    small = fit(mark, tuple(max(1, round(v * scale)) for v in mark.size))
    canvas.alpha_composite(
        small, ((size - small.width) // 2, (size - small.height) // 2)
    )
    return canvas


def png(im, path, rgb=False):
    path.parent.mkdir(parents=True, exist_ok=True)
    (im.convert("RGB") if rgb else im).save(path, optimize=True)


def main():
    for f in sorted((INC / "mascot").glob("*.png")):
        if f.stem not in ("oc_sheet", "shells"):
            webp(fit(load(f), (560, 560)), OUT / "mascot" / f"{f.stem}.webp")
    for f in sorted((INC / "anim").glob("*.png")):
        webp(fit(load(f), (800, 800)), OUT / "anim" / f"{f.stem}.webp")
    for f in sorted((SRC / "extras/shells").glob("*.png")):
        webp(fit(load(f), (160, 160)), OUT / "shells" / f"{f.stem}.webp")
    for f in sorted((SRC / "extras/icons").glob("*.png")):
        png(fit(load(f), (160, 160)), OUT / "icons" / f.name)
    webp(load(INC / "patterns/spirals.png").resize((512, 512), Image.LANCZOS),
         OUT / "patterns/spirals.webp", 80)

    icon = load(INC / "branding/app_icon.png")
    mark = load(INC / "branding/logo_mark.png")
    mark = mark.crop(mark.getbbox())
    png(centred(mark, 320, 0.96), OUT / "branding/cashflow_logo.png")

    # logo_mono: lấy phần đen làm alpha, tô trắng theo yêu cầu của Android.
    mono = load(INC / "branding/logo_mono.png")
    alpha = ImageChops.multiply(
        ImageChops.invert(mono.convert("L")), mono.getchannel("A")
    )
    white = Image.new("RGBA", mono.size, (255, 255, 255, 0))
    white.putalpha(alpha)
    white = white.crop(white.getbbox())

    for name, k in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
        rounded = fit(icon, (round(48 * k),) * 2)
        png(rounded, RES / f"mipmap-{name}/ic_launcher.png", rgb=True)
        adaptive = round(108 * k)
        # Vùng an toàn của icon thích ứng là 66/108 khung.
        png(centred(mark, adaptive, 0.56),
            RES / f"mipmap-{name}/ic_launcher_foreground.png")
        png(centred(white, adaptive, 0.52),
            RES / f"mipmap-{name}/ic_launcher_monochrome.png")
        png(centred(white, round(24 * k), 0.92),
            RES / f"drawable-{name}/ic_notification.png")
        png(centred(mark, round(160 * k), 0.9),
            RES / f"drawable-{name}/launch_mark.png")

    for folder in ("ios/Runner/Assets.xcassets/AppIcon.appiconset",
                   "macos/Runner/Assets.xcassets/AppIcon.appiconset"):
        for f in Path(folder).glob("*.png"):
            with Image.open(f) as old:
                size = old.size
            png(fit(icon, size), f, rgb=True)
    for k, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        png(centred(mark, 160 * k, 0.9),
            Path("ios/Runner/Assets.xcassets/LaunchImage.imageset")
            / f"LaunchImage{suffix}.png")
    for s in (192, 512):
        png(fit(icon, (s, s)), Path(f"web/icons/Icon-{s}.png"), rgb=True)
        png(fit(icon, (s, s)), Path(f"web/icons/Icon-maskable-{s}.png"), rgb=True)
    png(fit(icon, (32, 32)), Path("web/favicon.png"), rgb=True)
    fit(icon, (256, 256)).save(
        "windows/runner/resources/app_icon.ico",
        sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)],
    )


main()
