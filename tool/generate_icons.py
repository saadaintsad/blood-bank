"""Draws Reddify's icon source images and the push notification icon.

Run from the project root:  python tool/generate_icons.py
Then run:                  dart run flutter_launcher_icons

Why a script: the icons are built from the same values the app uses, so they
can be rebuilt exactly if the brand colour or shape changes.

- Crimson and white come from lib/theme/colors.dart (AppColors.primary,
  AppColors.onPrimary).
- The corner radius comes from AppLogo: a 34 px square with radius
  AppRadius.badge = 10.
- The drop is the real Icons.water_drop glyph, taken from the Material Icons
  font that ships with the Flutter SDK. AppLogo draws it at 20/34 of the square.

Needs Python 3 and Pillow (pip install pillow).
"""

import math
import os
import shutil
import sys

from PIL import Image, ImageDraw, ImageFont

CRIMSON = (0xA3, 0x12, 0x2A, 255)  # AppColors.primary
WHITE = (255, 255, 255, 255)  # AppColors.onPrimary
WATER_DROP = chr(0xF05A2)  # Icons.water_drop

LOGO_SIZE = 34  # AppLogo square, logical px
LOGO_RADIUS = 10  # AppRadius.badge
LOGO_ICON = 20  # Icon size inside AppLogo

SCALE = 4  # draw 4x larger, then shrink, for smooth edges
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")


def material_font_path():
    """Finds materialicons-regular.otf inside the Flutter SDK."""
    flutter = shutil.which("flutter")
    if flutter is None:
        sys.exit("Can't find the flutter command on PATH.")
    sdk = os.path.dirname(os.path.dirname(os.path.realpath(flutter)))
    path = os.path.join(
        sdk, "bin", "cache", "artifacts", "material_fonts",
        "materialicons-regular.otf")
    if not os.path.exists(path):
        sys.exit("Material Icons font not found at " + path)
    return path


FONT_PATH = material_font_path()


def glyph(em_size, color):
    """The water drop glyph at [em_size] px, cropped to its visible pixels."""
    font = ImageFont.truetype(FONT_PATH, em_size)
    canvas = Image.new("RGBA", (em_size * 2, em_size * 2), (0, 0, 0, 0))
    ImageDraw.Draw(canvas).text(
        (em_size / 2, em_size / 2), WATER_DROP, font=font, fill=color)
    return canvas.crop(canvas.getchannel("A").getbbox())


# How tall the visible drop is, as a share of the font size.
INK_RATIO = glyph(1000, WHITE).height / 1000


def draw_drop(image, em_size, color):
    """Draws the drop at font size [em_size], centred on [image].

    Centring the visible drop (not the font's line box) matches how the
    glyph sits in the middle of AppLogo's square.
    """
    drop = glyph(em_size, color)
    x = (image.width - drop.width) // 2
    y = (image.height - drop.height) // 2
    image.alpha_composite(drop, (x, y))


def render(size, paint):
    """Paints at SCALE x [size], then shrinks to [size] for anti-aliasing."""
    big = Image.new("RGBA", (size * SCALE, size * SCALE), (0, 0, 0, 0))
    paint(big)
    return big.resize((size, size), Image.LANCZOS)


def full_icon(image):
    """Crimson rounded square with the white drop, like AppLogo inverted."""
    side = image.width
    radius = round(side * LOGO_RADIUS / LOGO_SIZE)
    ImageDraw.Draw(image).rounded_rectangle(
        (0, 0, side - 1, side - 1), radius=radius, fill=CRIMSON)
    draw_drop(image, round(side * LOGO_ICON / LOGO_SIZE), WHITE)


def foreground(image):
    """White drop only, for the adaptive icon (108 dp canvas).

    Launchers show only the middle 72 dp, so the drop takes the same share
    of those 72 dp as it does of AppLogo's square.
    """
    side = image.width
    visible = side * 72 / 108
    draw_drop(image, round(visible * LOGO_ICON / LOGO_SIZE), WHITE)


def notification(image):
    """White drop on transparent. Android uses only the alpha channel.

    The icon is 24 dp; the drop is 20 dp tall, leaving the 2 dp margin
    Material asks for at the top and bottom.
    """
    drop_height = image.width * 20 / 24
    draw_drop(image, round(drop_height / INK_RATIO), WHITE)


def check_safe_zone(image):
    """Stops if any drop pixel is outside the 66 dp safe circle."""
    side = image.width
    centre = side / 2
    limit = side * 33 / 108  # radius of the 66 dp circle
    alpha = image.getchannel("A")
    worst = 0.0
    for y in range(side):
        for x in range(side):
            if alpha.getpixel((x, y)) > 0:
                worst = max(worst, math.hypot(x + 0.5 - centre,
                                              y + 0.5 - centre))
    if worst > limit:
        sys.exit("Foreground drop leaves the safe zone: %.0f px > %.0f px"
                 % (worst, limit))
    print("Safe zone OK: drop reaches %.0f px from centre (limit %.0f px)"
          % (worst, limit))


def main():
    out = os.path.join(ROOT, "assets", "icon")
    os.makedirs(out, exist_ok=True)

    icon_path = os.path.join(out, "icon.png")
    render(1024, full_icon).save(icon_path)
    print("Wrote", icon_path)

    fg = render(1024, foreground)
    check_safe_zone(fg)
    fg_path = os.path.join(out, "icon_foreground.png")
    fg.save(fg_path)
    print("Wrote", fg_path)

    # 24 dp at each Android screen density.
    densities = {"mdpi": 24, "hdpi": 36, "xhdpi": 48,
                 "xxhdpi": 72, "xxxhdpi": 96}
    for name, px in densities.items():
        folder = os.path.join(RES, "drawable-" + name)
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, "ic_notification.png")
        render(px, notification).save(path)
        print("Wrote", path)


if __name__ == "__main__":
    main()
