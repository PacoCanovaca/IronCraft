"""Generate cohesive, lightweight animated GIFs for all 20 IronCraft exercises.

Visual style strictly follows docs/designPlan.md:
- Surface background: #141615
- Subtle border/floor/equipment: #2B302D / #9CA39F
- Athlete primary limbs: #F4F6F5 (far limbs #6A726E for depth)
- Target muscle / bar path highlight: #76E630 (brand neon green)
- Secondary accent: #38BDF8 (info sky blue for cables/pads)

Run from /backend:
    uv run --with pillow python -m scripts.generate_exercise_gifs
"""

from __future__ import annotations

import math
from collections.abc import Callable
from pathlib import Path

from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "static" / "exercises"

SIZE = 240
SCALE = 2  # 2x supersampling for crisp antialiasing
W = SIZE * SCALE
H = SIZE * SCALE
FRAMES = 16
DURATION_MS = 85

# Palette from docs/designPlan.md
BG = (20, 22, 21)  # #141615 surface
CARD = (28, 31, 29)  # #1C1F1D card
BORDER = (43, 48, 45)  # #2B302D border
BODY = (244, 246, 245)  # #F4F6F5 textPrimary
BODY_FAR = (110, 118, 114)  # dimmed far-side limb for depth
EQUIP = (156, 163, 159)  # #9CA39F textSecondary
BRAND = (118, 230, 48)  # #76E630 brand neon green
BRAND_DIM = (54, 102, 28)  # subtle glow/trail
INFO = (56, 189, 248)  # #38BDF8 info accent


def ease(phase: float) -> float:
    """Smooth 0 -> 1 -> 0 sinusoidal rep curve."""
    return 0.5 - 0.5 * math.cos(2.0 * math.pi * phase)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def pt_lerp(
    a: tuple[float, float],
    b: tuple[float, float],
    t: float,
) -> tuple[float, float]:
    return (lerp(a[0], b[0], t), lerp(a[1], b[1], t))


def limb(
    draw: ImageDraw.ImageDraw,
    p1: tuple[float, float],
    p2: tuple[float, float],
    color: tuple[int, int, int],
    width: int = 18,
) -> None:
    draw.line([p1, p2], fill=color, width=width)
    r = width / 2
    for x, y in (p1, p2):
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color)


def head(
    draw: ImageDraw.ImageDraw,
    center: tuple[float, float],
    color: tuple[int, int, int] = BODY,
    radius: float = 20,
) -> None:
    x, y = center
    draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=color)


def highlight_zone(
    draw: ImageDraw.ImageDraw,
    p1: tuple[float, float],
    p2: tuple[float, float],
    width: int = 24,
) -> None:
    limb(draw, p1, p2, BRAND_DIM, width=width + 10)
    limb(draw, p1, p2, BRAND, width=width - 2)


def plate(
    draw: ImageDraw.ImageDraw,
    center: tuple[float, float],
    radius: float = 24,
    accent: bool = True,
) -> None:
    x, y = center
    draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=EQUIP)
    inner = radius * 0.45
    draw.ellipse(
        [x - inner, y - inner, x + inner, y + inner],
        fill=BRAND if accent else CARD,
    )


def dumbbell(
    draw: ImageDraw.ImageDraw,
    center: tuple[float, float],
    size: float = 15,
) -> None:
    x, y = center
    draw.rounded_rectangle(
        [x - size, y - size * 0.55, x + size, y + size * 0.55],
        radius=5,
        fill=EQUIP,
    )
    draw.ellipse([x - 5, y - 5, x + 5, y + 5], fill=BRAND)


def base_canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)
    # Subtle floor line + corner athletic ticks
    draw.line([(48, 412), (432, 412)], fill=BORDER, width=4)
    draw.line([(24, 24), (56, 24)], fill=BORDER, width=3)
    draw.line([(24, 24), (24, 56)], fill=BORDER, width=3)
    draw.line([(456, 456), (424, 456)], fill=BORDER, width=3)
    draw.line([(456, 456), (456, 424)], fill=BORDER, width=3)
    return img, draw


def motion_arrow(
    draw: ImageDraw.ImageDraw,
    p1: tuple[float, float],
    p2: tuple[float, float],
) -> None:
    draw.line([p1, p2], fill=BRAND_DIM, width=4)
    for x, y in (p1, p2):
        draw.ellipse([x - 4, y - 4, x + 4, y + 4], fill=BRAND)


# --- 20 Exercise Frame Renderers (t in [0.0, 1.0]) ---


def draw_barbell_back_squat(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (240.0, 404.0)
    knee = pt_lerp((248, 316), (298, 326), t)
    hip = pt_lerp((232, 232), (186, 322), t)
    shoulder = pt_lerp((236, 134), (248, 224), t)
    hd = (shoulder[0] + 6, shoulder[1] - 32)
    elbow = (shoulder[0] - 12, shoulder[1] + 46)
    hand = (shoulder[0] - 18, shoulder[1] + 6)
    bar = (shoulder[0] - 14, shoulder[1] + 2)

    limb(draw, hip, (knee[0] - 10, knee[1]), BODY_FAR, 16)
    limb(draw, (knee[0] - 10, knee[1]), (ankle[0] - 10, ankle[1]), BODY_FAR, 15)
    highlight_zone(draw, hip, knee, 20)
    limb(draw, knee, ankle, BODY, 17)
    limb(draw, hip, shoulder, BODY, 22)
    limb(draw, shoulder, elbow, BODY, 14)
    limb(draw, elbow, hand, BODY, 13)
    head(draw, hd)
    plate(draw, bar, 26)


def draw_conventional_deadlift(draw: ImageDraw.ImageDraw, t: float) -> None:
    # t=0 bottom (bar on floor), t=1 top lockout
    ankle = (232.0, 404.0)
    knee = pt_lerp((268, 324), (238, 318), t)
    hip = pt_lerp((182, 286), (228, 230), t)
    shoulder = pt_lerp((266, 214), (232, 132), t)
    hd = pt_lerp((296, 198), (240, 100), t)
    hand = pt_lerp((276, 380), (254, 246), t)

    highlight_zone(draw, hip, knee, 20)
    limb(draw, knee, ankle, BODY, 17)
    limb(draw, hip, shoulder, BODY, 22)
    limb(draw, shoulder, hand, BODY, 15)
    head(draw, hd)
    plate(draw, hand, 30)


def draw_barbell_bench_press(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Bench
    draw.rounded_rectangle([120, 318, 355, 338], radius=6, fill=CARD, outline=BORDER, width=3)
    draw.line([(155, 338), (155, 410)], fill=EQUIP, width=8)
    draw.line([(320, 338), (320, 410)], fill=EQUIP, width=8)

    # Lying athlete
    hip = (280.0, 302.0)
    shoulder = (182.0, 300.0)
    knee = (352.0, 318.0)
    ankle = (362.0, 404.0)
    hd = (142.0, 296.0)
    hand = pt_lerp((196, 264), (196, 158), t)
    elbow = pt_lerp((200, 332), (190, 228), t)

    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, (182, 296), (222, 296), 20)
    limb(draw, shoulder, elbow, BODY, 15)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd, radius=19)
    plate(draw, hand, 26)


def draw_pull_up(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Overhead bar
    draw.line([(96, 92), (384, 92)], fill=EQUIP, width=10)
    draw.line([(112, 92), (112, 410)], fill=BORDER, width=6)
    draw.line([(368, 92), (368, 410)], fill=BORDER, width=6)

    y_off = lerp(0, -86, t)
    l_hand, r_hand = (176.0, 96.0), (304.0, 96.0)
    l_sh, r_sh = (206.0, 196.0 + y_off), (274.0, 196.0 + y_off)
    l_el = pt_lerp((184, 148), (156, 168), t)
    r_el = pt_lerp((296, 148), (324, 168), t)
    hip_c = (240.0, 286.0 + y_off)
    hd = (240.0, 160.0 + y_off)

    # Torso triangle + lat highlight
    highlight_zone(draw, l_sh, (226, 268 + y_off), 18)
    highlight_zone(draw, r_sh, (254, 268 + y_off), 18)
    limb(draw, (240, 196 + y_off), hip_c, BODY, 30)
    limb(draw, l_sh, r_sh, BODY, 20)
    for sh, el, ha in ((l_sh, l_el, l_hand), (r_sh, r_el, r_hand)):
        limb(draw, sh, el, BODY, 14)
        limb(draw, el, ha, BODY, 13)
    limb(draw, (226, 288 + y_off), (222, 384 + y_off), BODY, 16)
    limb(draw, (254, 288 + y_off), (258, 384 + y_off), BODY, 16)
    head(draw, hd, radius=19)


def draw_standing_overhead_press(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (238.0, 404.0)
    knee = (242.0, 316.0)
    hip = (236.0, 232.0)
    shoulder = (236.0, 144.0)
    hd = (236.0, 110.0)
    hand = pt_lerp((258, 148), (242, 56), t)
    elbow = pt_lerp((268, 196), (240, 100), t)

    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, shoulder, (shoulder[0] + 6, shoulder[1] + 18), 22)
    limb(draw, shoulder, elbow, BODY, 15)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)
    plate(draw, hand, 22)


def draw_bent_over_barbell_row(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (210.0, 404.0)
    knee = (232.0, 320.0)
    hip = (182.0, 250.0)
    shoulder = (276.0, 194.0)
    hd = (308.0, 178.0)
    hand = pt_lerp((288, 322), (242, 246), t)
    elbow = pt_lerp((284, 260), (218, 182), t)

    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    highlight_zone(draw, hip, shoulder, 22)
    limb(draw, shoulder, elbow, BODY, 15)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)
    plate(draw, hand, 24)


def draw_bulgarian_split_squat(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Rear bench
    draw.rounded_rectangle([92, 316, 170, 336], radius=6, fill=CARD, outline=BORDER, width=3)
    draw.line([(106, 336), (106, 410)], fill=EQUIP, width=7)
    draw.line([(156, 336), (156, 410)], fill=EQUIP, width=7)

    front_ankle = (312.0, 404.0)
    rear_foot = (146.0, 314.0)
    hip = pt_lerp((244, 232), (244, 306), t)
    front_knee = pt_lerp((298, 316), (324, 318), t)
    rear_knee = pt_lerp((202, 316), (206, 382), t)
    shoulder = (hip[0] + 8, hip[1] - 96)
    hd = (shoulder[0] + 4, shoulder[1] - 32)
    hand = (shoulder[0] + 10, shoulder[1] + 92)

    limb(draw, hip, rear_knee, BODY_FAR, 16)
    limb(draw, rear_knee, rear_foot, BODY_FAR, 15)
    highlight_zone(draw, hip, front_knee, 20)
    limb(draw, front_knee, front_ankle, BODY, 17)
    limb(draw, hip, shoulder, BODY, 22)
    limb(draw, shoulder, hand, BODY, 14)
    head(draw, hd)
    dumbbell(draw, hand)


def draw_romanian_deadlift(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (224.0, 404.0)
    knee = pt_lerp((230, 318), (244, 322), t)
    hip = pt_lerp((224, 230), (168, 250), t)
    shoulder = pt_lerp((228, 134), (294, 214), t)
    hd = pt_lerp((234, 102), (326, 208), t)
    hand = pt_lerp((246, 246), (294, 334), t)

    highlight_zone(draw, hip, knee, 20)
    limb(draw, knee, ankle, BODY, 17)
    limb(draw, hip, shoulder, BODY, 22)
    limb(draw, shoulder, hand, BODY, 15)
    head(draw, hd)
    plate(draw, hand, 25)


def draw_parallel_bar_dips(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Dip station
    draw.line([(160, 234), (316, 234)], fill=EQUIP, width=9)
    draw.line([(178, 234), (178, 410)], fill=BORDER, width=7)
    draw.line([(298, 234), (298, 410)], fill=BORDER, width=7)

    y_drop = lerp(0, 62, t)
    hand = (242.0, 234.0)
    shoulder = (254.0, 144.0 + y_drop)
    elbow = pt_lerp((246, 190), (206, 178 + y_drop * 0.4), t)
    hip = (236.0, 236.0 + y_drop)
    knee = (248.0, 314.0 + y_drop * 0.65)
    ankle = (212.0, 344.0 + y_drop * 0.65)
    hd = (264.0, 112.0 + y_drop)

    limb(draw, hip, knee, BODY, 17)
    limb(draw, knee, ankle, BODY, 15)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, shoulder, elbow, 18)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)


def draw_kettlebell_swing(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (218.0, 404.0)
    knee = pt_lerp((244, 326), (226, 318), t)
    hip = pt_lerp((168, 266), (226, 232), t)
    shoulder = pt_lerp((258, 206), (224, 136), t)
    hd = pt_lerp((288, 194), (230, 104), t)
    hand = pt_lerp((196, 318), (330, 152), t)

    highlight_zone(draw, hip, knee, 20)
    limb(draw, knee, ankle, BODY, 17)
    limb(draw, hip, shoulder, BODY, 22)
    limb(draw, shoulder, hand, BODY, 14)
    head(draw, hd)
    # Kettlebell
    draw.arc([hand[0] - 12, hand[1] - 14, hand[0] + 12, hand[1] + 10], 0, 360, fill=EQUIP, width=5)
    draw.ellipse([hand[0] - 16, hand[1] + 2, hand[0] + 16, hand[1] + 34], fill=BRAND)


def draw_barbell_bicep_curl(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (224.0, 404.0)
    knee = (228.0, 316.0)
    hip = (222.0, 232.0)
    shoulder = (222.0, 138.0)
    elbow = (228.0, 212.0)
    hand = pt_lerp((242, 286), (266, 154), t)
    hd = (226.0, 104.0)

    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, shoulder, elbow, 18)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)
    plate(draw, hand, 20)


def draw_leg_extension(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Machine seat + backrest
    draw.rounded_rectangle([144, 276, 266, 296], radius=6, fill=CARD, outline=BORDER, width=3)
    draw.rounded_rectangle([140, 176, 160, 290], radius=6, fill=CARD, outline=BORDER, width=3)
    draw.line([(166, 296), (166, 410)], fill=EQUIP, width=8)
    draw.line([(246, 296), (246, 410)], fill=EQUIP, width=8)

    hip = (182.0, 266.0)
    shoulder = (174.0, 180.0)
    hd = (176.0, 144.0)
    knee = (266.0, 270.0)
    ankle = pt_lerp((268, 366), (362, 274), t)

    # Pivot arm + roller pad
    draw.line([(262, 292), ankle], fill=INFO, width=6)
    draw.ellipse([ankle[0] - 11, ankle[1] - 11, ankle[0] + 11, ankle[1] + 11], fill=INFO)

    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, hip, knee, 20)
    limb(draw, knee, ankle, BODY, 17)
    limb(draw, shoulder, (206, 266), BODY, 13)
    head(draw, hd)


def draw_seated_leg_curl(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Machine seat + backrest
    draw.rounded_rectangle([144, 276, 266, 296], radius=6, fill=CARD, outline=BORDER, width=3)
    draw.rounded_rectangle([140, 176, 160, 290], radius=6, fill=CARD, outline=BORDER, width=3)
    draw.line([(166, 296), (166, 410)], fill=EQUIP, width=8)
    draw.line([(246, 296), (246, 410)], fill=EQUIP, width=8)

    hip = (182.0, 266.0)
    shoulder = (174.0, 180.0)
    hd = (176.0, 144.0)
    knee = (266.0, 270.0)
    ankle = pt_lerp((358, 286), (248, 362), t)

    draw.line([(266, 290), ankle], fill=INFO, width=6)
    draw.ellipse([ankle[0] - 11, ankle[1] - 11, ankle[0] + 11, ankle[1] + 11], fill=INFO)

    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, hip, knee, 20)
    limb(draw, knee, ankle, BODY, 17)
    limb(draw, shoulder, (214, 264), BODY, 13)
    head(draw, hd)


def draw_dumbbell_lateral_raise(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Front view
    hd = (240.0, 110.0)
    l_sh, r_sh = (206.0, 152.0), (274.0, 152.0)
    hip_c = (240.0, 250.0)
    l_hand = pt_lerp((188, 272), (96, 156), t)
    r_hand = pt_lerp((292, 272), (384, 156), t)
    l_el = pt_lerp((194, 212), (148, 150), t)
    r_el = pt_lerp((286, 212), (332, 150), t)

    limb(draw, (226, 252), (220, 404), BODY, 17)
    limb(draw, (254, 252), (260, 404), BODY, 17)
    limb(draw, (240, 152), hip_c, BODY, 32)
    highlight_zone(draw, l_sh, (l_sh[0] - 12, l_sh[1] + 12), 18)
    highlight_zone(draw, r_sh, (r_sh[0] + 12, r_sh[1] + 12), 18)
    limb(draw, l_sh, r_sh, BODY, 20)
    for sh, el, ha in ((l_sh, l_el, l_hand), (r_sh, r_el, r_hand)):
        limb(draw, sh, el, BODY, 14)
        limb(draw, el, ha, BODY, 13)
        dumbbell(draw, ha, 13)
    head(draw, hd)


def draw_cable_tricep_pushdown(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Cable tower on right
    draw.line([(364, 72), (364, 410)], fill=BORDER, width=10)
    draw.ellipse([348, 72, 376, 100], fill=EQUIP)

    ankle = (196.0, 404.0)
    knee = (202.0, 316.0)
    hip = (196.0, 232.0)
    shoulder = (204.0, 142.0)
    elbow = (220.0, 212.0)
    hand = pt_lerp((296, 198), (242, 286), t)
    hd = (210.0, 108.0)

    draw.line([(362, 86), hand], fill=INFO, width=4)
    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, shoulder, elbow, 18)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)
    draw.ellipse([hand[0] - 8, hand[1] - 8, hand[0] + 8, hand[1] + 8], fill=BRAND)


def draw_cable_chest_fly(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Dual cable posts (front view)
    draw.line([(68, 76), (68, 410)], fill=BORDER, width=8)
    draw.line([(412, 76), (412, 410)], fill=BORDER, width=8)

    hd = (240.0, 114.0)
    l_sh, r_sh = (206.0, 156.0), (274.0, 156.0)
    hip_c = (240.0, 254.0)
    l_hand = pt_lerp((116, 174), (228, 198), t)
    r_hand = pt_lerp((364, 174), (252, 198), t)
    l_el = pt_lerp((158, 170), (186, 188), t)
    r_el = pt_lerp((322, 170), (294, 188), t)

    draw.line([(68, 166), l_hand], fill=INFO, width=4)
    draw.line([(412, 166), r_hand], fill=INFO, width=4)

    limb(draw, (226, 256), (220, 404), BODY, 17)
    limb(draw, (254, 256), (260, 404), BODY, 17)
    limb(draw, (240, 156), hip_c, BODY, 32)
    highlight_zone(draw, (214, 172), (266, 172), 20)
    for sh, el, ha in ((l_sh, l_el, l_hand), (r_sh, r_el, r_hand)):
        limb(draw, sh, el, BODY, 14)
        limb(draw, el, ha, BODY, 13)
        draw.ellipse([ha[0] - 7, ha[1] - 7, ha[0] + 7, ha[1] + 7], fill=BRAND)
    head(draw, hd)


def draw_standing_calf_raise(draw: ImageDraw.ImageDraw, t: float) -> None:
    # Step block
    draw.rounded_rectangle([192, 386, 290, 412], radius=5, fill=CARD, outline=EQUIP, width=3)

    rise = lerp(0, -34, t)
    toe = (260.0, 386.0)
    ankle = (236.0, 386.0 + rise)
    knee = (238.0, 300.0 + rise)
    hip = (232.0, 214.0 + rise)
    shoulder = (234.0, 122.0 + rise)
    hd = (238.0, 88.0 + rise)

    draw.line([ankle, toe], fill=BODY, width=12)
    highlight_zone(draw, knee, ankle, 19)
    limb(draw, hip, knee, BODY, 18)
    limb(draw, hip, shoulder, BODY, 22)
    limb(draw, shoulder, (238, 212 + rise), BODY, 14)
    head(draw, hd)
    motion_arrow(draw, (318, 356), (318, 314))


def draw_cable_face_pull(draw: ImageDraw.ImageDraw, t: float) -> None:
    draw.line([(374, 72), (374, 410)], fill=BORDER, width=10)
    draw.ellipse([358, 124, 386, 152], fill=EQUIP)

    ankle = (188.0, 404.0)
    knee = (196.0, 316.0)
    hip = (188.0, 232.0)
    shoulder = (192.0, 140.0)
    hd = (196.0, 106.0)
    hand = pt_lerp((314, 140), (224, 114), t)
    elbow = pt_lerp((256, 144), (170, 124), t)

    draw.line([(372, 138), hand], fill=INFO, width=4)
    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, shoulder, (shoulder[0] - 8, shoulder[1] + 6), 22)
    limb(draw, shoulder, elbow, BODY, 15)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)
    draw.ellipse([hand[0] - 7, hand[1] - 7, hand[0] + 7, hand[1] + 7], fill=BRAND)


def draw_hanging_leg_raise(draw: ImageDraw.ImageDraw, t: float) -> None:
    draw.line([(132, 68), (348, 68)], fill=EQUIP, width=10)

    hand = (206.0, 72.0)
    shoulder = (206.0, 156.0)
    hd = (218.0, 134.0)
    hip = (204.0, 248.0)
    knee = pt_lerp((208, 326), (294, 240), t)
    ankle = pt_lerp((204, 396), (368, 224), t)

    limb(draw, hand, shoulder, BODY, 14)
    highlight_zone(draw, (206, 198), hip, 22)
    limb(draw, shoulder, (206, 206), BODY, 22)
    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    head(draw, hd, radius=18)


def draw_dumbbell_hammer_curl(draw: ImageDraw.ImageDraw, t: float) -> None:
    ankle = (226.0, 404.0)
    knee = (230.0, 316.0)
    hip = (224.0, 232.0)
    shoulder = (224.0, 138.0)
    elbow = (230.0, 212.0)
    hand = pt_lerp((238, 286), (268, 156), t)
    hd = (228.0, 104.0)

    limb(draw, hip, knee, BODY, 18)
    limb(draw, knee, ankle, BODY, 16)
    limb(draw, hip, shoulder, BODY, 22)
    highlight_zone(draw, shoulder, elbow, 18)
    limb(draw, elbow, hand, BODY, 14)
    head(draw, hd)
    # Vertical (neutral grip) dumbbell
    x, y = hand
    draw.rounded_rectangle([x - 8, y - 16, x + 8, y + 16], radius=4, fill=EQUIP)
    draw.ellipse([x - 4, y - 4, x + 4, y + 4], fill=BRAND)


RENDERERS: dict[str, Callable[[ImageDraw.ImageDraw, float], None]] = {
    "barbell-back-squat": draw_barbell_back_squat,
    "conventional-deadlift": draw_conventional_deadlift,
    "barbell-bench-press": draw_barbell_bench_press,
    "pull-up": draw_pull_up,
    "standing-overhead-press": draw_standing_overhead_press,
    "bent-over-barbell-row": draw_bent_over_barbell_row,
    "bulgarian-split-squat": draw_bulgarian_split_squat,
    "romanian-deadlift": draw_romanian_deadlift,
    "parallel-bar-dips": draw_parallel_bar_dips,
    "kettlebell-swing": draw_kettlebell_swing,
    "barbell-bicep-curl": draw_barbell_bicep_curl,
    "leg-extension": draw_leg_extension,
    "seated-leg-curl": draw_seated_leg_curl,
    "dumbbell-lateral-raise": draw_dumbbell_lateral_raise,
    "cable-tricep-pushdown": draw_cable_tricep_pushdown,
    "cable-chest-fly": draw_cable_chest_fly,
    "standing-calf-raise": draw_standing_calf_raise,
    "cable-face-pull": draw_cable_face_pull,
    "hanging-leg-raise": draw_hanging_leg_raise,
    "dumbbell-hammer-curl": draw_dumbbell_hammer_curl,
}


def render_gif(slug: str, draw_fn: Callable[[ImageDraw.ImageDraw, float], None]) -> Path:
    frames: list[Image.Image] = []
    for i in range(FRAMES):
        t = ease(i / FRAMES)
        img, draw = base_canvas()
        draw_fn(draw, t)
        downsampled = img.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
        quantized = downsampled.quantize(
            colors=24,
            method=Image.Quantize.MEDIANCUT,
            dither=Image.Dither.NONE,
        )
        frames.append(quantized)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out_path = OUT_DIR / f"{slug}.gif"
    frames[0].save(
        out_path,
        save_all=True,
        append_images=frames[1:],
        duration=DURATION_MS,
        loop=0,
        optimize=True,
        disposal=2,
    )
    return out_path


def main() -> None:
    total_bytes = 0
    for slug, fn in RENDERERS.items():
        path = render_gif(slug, fn)
        size = path.stat().st_size
        total_bytes += size
        print(f"{slug}.gif -> {size / 1024:.1f} KB")
    print(f"Generated {len(RENDERERS)} GIFs (total {total_bytes / 1024:.1f} KB).")


if __name__ == "__main__":
    main()
