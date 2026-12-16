"""Generate the extra GatherGlow icon choices. Run with Pillow installed."""

from math import cos, pi, radians, sin
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE, SCALE = 64, 6


class Icon:
    """Draw in 64-unit coordinates with a dark rim for tiny minimap pins."""

    def __init__(self, ink):
        self.canvas = Image.new("RGBA", (SIZE * SCALE,) * 2)
        self.draw = ImageDraw.Draw(self.canvas)
        self.ink = ink

    def shape(self, color, *points, rim=0, transform=None):
        # A six-number point describes a cubic segment from the previous point.
        path = []
        for point in points:
            if len(point) == 2:
                path.append(point)
                continue
            a, b = path[-1]
            c, d, e, f, g, h = point
            for i in range(1, 21):
                t = i / 20
                s = 1 - t
                path.append((s**3*a + 3*s*s*t*c + 3*s*t*t*e + t**3*g,
                             s**3*b + 3*s*s*t*d + 3*s*t*t*f + t**3*h))
        if transform:
            path = [transform(x, y) for x, y in path]
        xy = [(round(x*SCALE), round(y*SCALE)) for x, y in path]
        if rim:
            self.draw.line(xy + [xy[0]], self.ink, width=round(2*rim*SCALE), joint="curve")
            # Round the seam too, so the first vertex stays as bold as the rest.
            x, y = xy[0]
            r = round(rim*SCALE)
            self.draw.ellipse((x-r, y-r, x+r, y+r), fill=self.ink)
        self.draw.polygon(xy, fill=color)

    def oval(self, color, x, y, rx, ry, angle=0, rim=0):
        self.shape(color, *((x+rx*cos(i*pi/24), y+ry*sin(i*pi/24)) for i in range(48)),
                   rim=rim, transform=rotation(angle, x, y))

    def save(self, filename):
        icon = self.canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
        icon.save(ROOT / (filename + ".tga"))


def rotation(angle, cx=32, cy=32):
    co, si = cos(radians(angle)), sin(radians(angle))
    return lambda x, y: (cx+(x-cx)*co-(y-cy)*si, cy+(x-cx)*si+(y-cy)*co)


def sunbloom():
    icon = Icon("#422112")
    p = icon.shape
    petal = ((32, 31), (20, 16, 24, 6, 32, 6), (40, 6, 44, 16, 32, 31))
    # Draw the backing first to keep a continuous outside edge.
    for angle in range(0, 360, 45):
        p("#db6621", *petal, rim=3.7, transform=rotation(angle))
    for angle in range(0, 360, 45):
        turn = rotation(angle)
        p("#ffb625", *petal, transform=turn)
        p("#ffe763", (32, 29), (23, 18, 22, 9, 32, 6), (37, 7, 39, 12, 37, 16),
          (32, 23), transform=turn)
        p("#fff9c4", (26, 16), (25, 9, 31, 4, 36, 9), (31, 10), transform=turn)
    icon.oval("#a84815", 32, 32, 10, 10, rim=3)
    icon.oval("#f7841e", 31.5, 30, 8.5, 7.7)
    icon.oval("#ffdf78", 29, 28.5, 4.5, 2.5, -35)
    icon.save("HerbSunbloom")


def sprout():
    icon = Icon("#0a3028")
    p = icon.shape
    p("#5ee792", (27, 57), (32, 41, 24, 34, 16, 27), (26, 30), (31, 37),
      (35, 26), (43, 24), (34, 32, 33, 44, 35, 55), rim=3.6)
    p("#c0ffcc", (27, 57), (30, 41), (31, 47), (31, 55))
    p("#1eb979", (34, 32), (31, 14, 42, 11, 57, 7), (59, 23, 54, 34, 34, 32), rim=3.6)
    p("#66f4b6", (34, 32), (31, 14, 42, 11, 57, 7), (45, 24))
    p("#c1ffdf", (34, 25), (35, 14, 45, 10, 57, 7), (46, 16))
    p("#ddffea", (33, 33), (38, 24), (51, 15), (39, 29))
    p("#70c834", (28, 39), (12, 43, 6, 32, 6, 17), (20, 19, 31, 24, 28, 39), rim=3.6)
    p("#c0f650", (6, 17), (20, 19, 31, 24, 28, 39), (21, 32), (12, 29))
    p("#f0ffa5", (6, 17), (17, 19, 24, 22, 26, 27), (15, 24))
    p("#ecffca", (12, 24), (25, 33), (29, 40), (23, 37))
    icon.save("HerbSprout")


def lotus():
    icon = Icon("#2a1646")
    p = icon.shape
    for mirror in (False, True):
        flip = (lambda x, y: (64-x, y)) if mirror else None
        p("#8852e4", (31, 52), (17, 58, 7, 49, 5, 32), (20, 32, 29, 40, 31, 52),
          rim=3.4, transform=flip)
        p("#cc97fe", (5, 32), (20, 32, 29, 40, 31, 52), (17, 44), transform=flip)
        p("#b65aed", (32, 51), (19, 48, 11, 34, 14, 17), (27, 21, 33, 31, 32, 51),
          rim=2.8, transform=flip)
        p("#f4a3ff", (14, 17), (27, 21, 33, 31, 32, 51), (22, 36), transform=flip)
        p("#ffe0ff", (14, 17), (25, 28), (21, 32), transform=flip)
    p("#df65ff", (32, 46), (20, 34, 22, 23, 32, 8), (42, 23, 44, 34, 32, 46), rim=3)
    p("#ffaaf9", (32, 46), (20, 34, 22, 23, 32, 8), (35, 27))
    p("#fff0ff", (32, 8), (33, 26), (26, 31), (25, 25, 27, 17, 32, 8))
    p("#ffdf59", (32, 38), (39, 48), (32, 55), (25, 48), rim=2.6)
    p("#fff7cd", (32, 38), (32, 51), (25, 48))
    icon.save("HerbLotus")


def ruby():
    icon = Icon("#390f24")
    p = icon.shape
    a, b, c, d = (5, 25), (17, 10), (47, 10), (59, 25)
    e, f, g, h = (32, 56), (20, 25), (44, 25), (32, 10)
    p("#e51a44", a, b, c, d, e, rim=4)
    p("#ff8993", a, b, h, f)
    p("#ffe5d8", b, a, f)
    p("#ff4c6a", f, h, g)
    p("#ffcace", h, c, g)
    p("#ff7896", c, d, g)
    p("#a40845", g, d, e)
    p("#ff6782", a, f, e)
    p("#ff3358", f, (32, 29), e)
    p("#ffb6ab", a, f, g, d, (32, 29))
    p("#fff9ee", (19, 12), (22, 20), (30, 22), (22, 24), (19, 32), (17, 24), (10, 22), (17, 20))
    icon.save("OreRuby")


def gold():
    icon = Icon("#41220e")
    p = icon.shape
    p("#f39915", (6, 33), (15, 27), (19, 16), (35, 10), (47, 14), (50, 25),
      (57, 31), (58, 43), (44, 52), (20, 54), (7, 46), rim=4)
    p("#ffe042", (6, 33), (15, 27), (27, 30), (30, 42), (16, 45), (7, 41))
    p("#fff6a4", (6, 33), (15, 27), (27, 30), (17, 35))
    p("#ffca1f", (17, 35), (27, 30), (30, 42), (17, 46))
    p("#ffde46", (15, 27), (19, 16), (35, 10), (47, 14), (42, 27), (27, 30))
    p("#fffbbf", (19, 16), (35, 10), (47, 14), (30, 20))
    p("#e78312", (42, 27), (47, 14), (50, 25), (33, 37), (27, 30))
    p("#ffda37", (33, 37), (50, 25), (57, 31), (50, 41), (29, 48))
    p("#fff296", (33, 37), (50, 25), (57, 31), (43, 33))
    p("#be5a19", (7, 41), (17, 46), (30, 42), (29, 48), (50, 41), (58, 36),
      (58, 43), (44, 52), (20, 54), (7, 46))
    p("#fffef6", (27, 11), (30, 17), (38, 18), (30, 21), (27, 27), (25, 21), (18, 19), (25, 17))
    icon.save("OreGold")


def amethyst():
    icon = Icon("#211037")
    p = icon.shape
    def shard(tip, left, ridge, right, base, foot):
        p("#8545ce", tip, left, base, foot, right, rim=3.4)
        p("#f7e9ff", tip, left, ridge)
        p("#d798ff", tip, ridge, right)
        p("#bb78ff", left, ridge, foot, base)
        p("#7635b6", ridge, right, foot)
    shard((6, 20), (6, 35), (14, 31), (20, 27), (17, 52), (30, 54))
    shard((57, 23), (44, 27), (50, 34), (58, 38), (31, 55), (47, 52))
    shard((34, 5), (21, 22), (32, 26), (42, 22), (23, 52), (34, 57))
    p("#e7bbff", (21, 22), (32, 26), (23, 52))
    p("#fffbff", (34, 5), (33, 22), (42, 22), (33, 26), (33, 40), (30, 26), (21, 22), (30, 22))
    icon.save("OreAmethyst")


def paw():
    icon = Icon("#392019")
    p = icon.shape
    for x, y, angle in ((11, 26, -23), (24, 16, -9), (40, 16, 9), (53, 26, 23)):
        icon.oval("#e47c2c", x, y, 5.8, 8.6, angle, rim=3.2)
        icon.oval("#ffcb61", x-0.6, y-1.3, 5.2, 7.1, angle)
        icon.oval("#fff3b0", x-1.7, y-4.1, 2.5, 3.3, angle+20)
    p("#db702b", (32, 30), (39, 30, 51, 43, 50, 51), (48, 61, 39, 55, 32, 55),
      (25, 55, 16, 61, 14, 51), (13, 43, 25, 30, 32, 30), rim=3.8)
    p("#ffbc53", (32, 30), (39, 30, 47, 40, 49, 46), (48, 54, 38, 49, 32, 50),
      (25, 50, 19, 56, 14, 50), (14, 43, 25, 30, 32, 30))
    p("#ffec9d", (17, 43), (22, 36, 30, 24, 40, 34), (30, 36), (24, 42))
    icon.save("SkinningPaw")


def claw():
    icon = Icon("#3a1216")
    p = icon.shape
    for x, y, height in ((0, 9, .78), (13, 0, 1), (29, 4, .86)):
        def slash(u, v):
            return x+u, y+v*height
        p("#ee3237", (6, 58), (3, 39, 16, 14, 31, 6), (22, 23, 14, 44, 6, 58),
          rim=3.2, transform=slash)
        p("#ff8b41", (6, 58), (3, 39, 16, 14, 31, 6), (17, 26), (10, 43), transform=slash)
        p("#ffe388", (9, 35), (15, 19, 25, 9, 31, 6), (19, 23), transform=slash)
    icon.save("SkinningClaw")


def fang():
    icon = Icon("#35211e")
    p = icon.shape
    p("#d7ae79", (12, 19), (31, 10), (49, 15), (56, 40, 35, 58, 10, 58),
      (23, 47, 28, 33, 12, 19), rim=3.8)
    p("#fff0c2", (16, 23), (41, 18), (48, 36, 32, 51, 10, 58),
      (22, 46, 26, 36, 16, 23))
    p("#fffef2", (18, 23), (31, 23), (33, 38, 21, 51, 10, 58),
      (22, 46, 26, 36, 18, 23))
    p("#915136", (13, 27), (9, 15), (19, 5), (38, 5), (50, 14), (50, 19),
      (30, 20), rim=3.4)
    p("#d28341", (9, 15), (19, 5), (38, 5), (50, 14), (28, 12))
    p("#ffbf3b", (11, 20), (30, 14), (50, 14), (51, 22), (31, 22), (14, 28), rim=2.7)
    p("#ffe898", (11, 20), (30, 14), (50, 14), (48, 17), (31, 18), (14, 24))
    p("#fff5b8", (26, 16), (32, 14), (34, 22), (29, 23))
    icon.save("SkinningFang")


def bobber():
    icon = Icon("#14243b")
    p = icon.shape
    p("#ff7040", (33, 21), (40, 5), (49, 9), (42, 25), rim=3.2)
    p("#fff1ac", (33, 21), (40, 5), (43, 6), (37, 22))
    icon.oval("#a2cbe4", 30, 37, 21.5, 21.5, rim=3.8)
    p("#f6fcff", (10, 30), (31, 24), (49, 36), (45, 54, 19, 60, 10, 43),
      (8, 37, 9, 33, 10, 30))
    p("#d1263a", (9, 32), (16, 3, 61, 16, 50, 45), (43, 35, 23, 27, 9, 32), rim=2.1)
    p("#ff5044", (9, 32), (12, 16, 34, 8, 44, 24), (43, 38), (26, 31), (17, 30))
    icon.oval("#ffe8ad", 24, 22.5, 6.7, 3.4, -22)
    icon.save("FishingBobber")


def wave():
    icon = Icon("#0e2845")
    p = icon.shape
    p("#2263c5", (5, 47), (16, 45, 14, 22, 28, 14), (42, 5, 58, 12, 59, 27),
      (55, 24), (53, 31), (49, 26), (36, 18, 29, 47, 58, 47),
      (47, 54, 28, 59, 5, 47), rim=3.5)
    p("#1db1ee", (5, 47), (18, 40, 13, 14, 42, 11),
      (27, 25, 29, 43, 48, 48), (35, 53, 19, 52, 5, 47))
    p("#52f1f7", (9, 45), (21, 33, 16, 12, 42, 11),
      (37, 19, 28, 24, 25, 34), (20, 39, 17, 43, 9, 45))
    p("#b3fffd", (16, 32), (20, 9, 53, 1, 59, 27), (55, 24), (53, 31), (49, 26),
      (42, 21, 36, 29, 38, 35), (33, 30), (33, 23), (28, 28), (27, 22))
    p("#ffffff", (18, 28), (26, 6, 52, 6, 58, 23), (47, 17), (39, 20),
      (37, 17), (30, 21), (29, 18))
    p("#91fffa", (9, 47), (24, 46, 23, 38, 30, 31), (27, 43, 21, 47, 9, 47))
    icon.save("FishingWave")


def goldfish():
    icon = Icon("#382019")
    p = icon.shape
    p("#f77417", (28, 21), (41, 8, 54, 8, 58, 14), (50, 19, 53, 28, 46, 33),
      (56, 34, 52, 45, 59, 50), (46, 53, 36, 48, 29, 39), rim=3.5)
    p("#ffcc44", (34, 24), (43, 11, 53, 10, 58, 14), (49, 15), (41, 27))
    p("#ffbd33", (34, 35), (52, 36), (56, 48), (41, 40))
    p("#ff8a1c", (17, 21), (24, 8, 35, 5, 45, 9), (38, 14), (36, 24), rim=3)
    p("#ff9524", (5, 33), (5, 17, 29, 9, 43, 31), (41, 45, 32, 51, 18, 49),
      (9, 47, 5, 41, 5, 33), rim=3.6)
    p("#ffd144", (5, 33), (5, 17, 29, 9, 43, 31), (35, 28), (22, 35), (12, 36))
    p("#fff2ac", (6, 30), (8, 20, 22, 12, 35, 23), (22, 22), (14, 26))
    p("#ffea98", (6, 39), (21, 44), (38, 39), (33, 51, 12, 53, 6, 39))
    p("#f36c1c", (24, 34), (35, 30), (34, 37), (27, 39), rim=1.7)
    p("#ffde71", (24, 34), (35, 30), (30, 34))
    icon.oval(icon.ink, 15, 31, 4, 4)
    icon.oval("#fffbee", 14, 29.5, 1.5, 1.5)
    icon.save("FishingGoldfish")


if __name__ == "__main__":
    sunbloom()
    sprout()
    lotus()
    ruby()
    gold()
    amethyst()
    paw()
    claw()
    fang()
    bobber()
    wave()
    goldfish()
