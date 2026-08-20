#!/usr/bin/env python3
"""Generate the placeholder pixel art used by the Deep Focus website.

Every image is an SVG made of 1x1 rects on an integer grid, so it stays crisp
at any size and stays tiny on the wire. These are stand-ins drawn from the
app's own palette. Swap them for the real exports in images/Fish and
images/Sprites when those land in the repo.

Usage: python3 tools/gen-art.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def svg(w, h, body, extra=""):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" '
        f'width="{w}" height="{h}" shape-rendering="crispEdges" '
        f'role="img" {extra}>{body}</svg>'
    )


def pixels(art, key, ox=0, oy=0):
    """Turn a list of strings into rects, one per run of identical chars."""
    out = []
    for y, row in enumerate(art):
        x = 0
        while x < len(row):
            ch = row[x]
            run = 1
            while x + run < len(row) and row[x + run] == ch:
                run += 1
            if ch in key:
                out.append(
                    f'<rect x="{x+ox}" y="{y+oy}" width="{run}" height="1" fill="{key[ch]}"/>'
                )
            x += run
    return "".join(out)


def write(path, data):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as fh:
        fh.write(data)
    return full


# --------------------------------------------------------------------------
# Places. Each one repaints sky, water and landmark, the way travelling does
# in the app.
# --------------------------------------------------------------------------

PLACES = [
    # slug, sky top, sky bottom, water top, water bottom, landmark palette
    ("home-dock",      "#4B3A6B", "#F5A05C", "#2C6274", "#0A1622",
     {"a": "#DCEFF2", "b": "#F06A5C", "c": "#0B141C", "d": "#FFC94A"}),
    ("donut-reef",     "#F0A6C8", "#F5C9DC", "#1E8A8A", "#0C3A44",
     {"a": "#F3D9A8", "b": "#F06A5C", "c": "#DCEFF2", "d": "#6FBF8F"}),
    ("the-big-cup",    "#C99A6B", "#E4C39B", "#6B4A2E", "#241408",
     {"a": "#DCEFF2", "b": "#B58A62", "c": "#0B141C", "d": "#F5A05C"}),
    ("rubber-duck-bay", "#7EC8F0", "#C6E7F7", "#2E9BD6", "#0F3A5A",
     {"a": "#FFC94A", "b": "#F5A05C", "c": "#0B141C", "d": "#FFE08A"}),
    ("sunken-ruins",   "#8FA87A", "#C3CFA4", "#3E7A5A", "#0E2A1E",
     {"a": "#4A5A44", "b": "#6FBF8F", "c": "#0B141C", "d": "#7A8A6A"}),
    ("drowned-arcade", "#2A1A3A", "#4A2C63", "#1A0F2A", "#080410",
     {"a": "#2A2038", "b": "#B07BE0", "c": "#0B141C", "d": "#6FBF8F"}),
    ("the-big-can",    "#C4202E", "#F0555F", "#8A1A28", "#2A0A10",
     {"a": "#DCEFF2", "b": "#F06A5C", "c": "#0B141C", "d": "#C4202E"}),
]

# Landmark pixel maps, drawn on a 64x40 card. '.' is transparent.
LANDMARKS = {
    "home-dock": [
        "..cccc..",
        "..cddc..",
        ".ccaacc.",
        ".cabbac.",
        ".caaaac.",
        ".cabbac.",
        ".caaaac.",
        "ccccccc.",
    ],
    "donut-reef": [
        "..aaaa..",
        ".abaaba.",
        "aaaccaaa",
        "adcc.caa",
        "aac...ca",
        "aacc.caa",
        ".aaccaad",
        "..aaaa..",
    ],
    "the-big-cup": [
        "aaaaaa..",
        "aaaaaacc",
        "abbbbac.",
        "abbbba.c",
        "abbbbacc",
        "aabbba..",
        ".aaaaa..",
        "..aaa...",
    ],
    "rubber-duck-bay": [
        "..aaa...",
        ".aacaa..",
        ".aaaabb.",
        "..aaa...",
        ".aaaaa..",
        "aaaaaaa.",
        "aaaaaaa.",
        ".aaaaa..",
    ],
    "sunken-ruins": [
        "aa..aa.a",
        "aa..aa.a",
        "aa..aa..",
        "aa..aa.a",
        "aa...a.a",
        "aa...a.a",
        "aaa.aa.a",
        "aaaaaaaa",
    ],
    "drowned-arcade": [
        ".aaaaaa.",
        ".abbbba.",
        ".abddba.",
        ".abbbba.",
        ".aaaaaa.",
        ".abbbaa.",
        ".aaaaaa.",
        ".aaaaaa.",
    ],
    "the-big-can": [
        "........",
        "..aaaaac",
        ".addddac",
        "abbbbbac",
        ".addddac",
        "..aaaaac",
        "........",
        "........",
    ],
}

CAT = [
    "..c....c..",
    ".ccc..ccc.",
    ".cbbccbbc.",
    "ccbbbbbbcc",
    "cbaabbaabc",
    "cbbbbbbbbc",
    "cbaaaaaabc",
    "cbaaeeaabc",
    ".caaaaaac.",
    "..cccccc..",
]

FISH_SHADOW = ["..dd..", ".dddd.", "dddddd", ".dddd."]


def place_card(slug, sky_a, sky_b, wat_a, wat_b, key):
    w, h = 64, 40
    horizon = 20
    body = [
        f'<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{sky_a}"/><stop offset="1" stop-color="{sky_b}"/>'
        f'</linearGradient><linearGradient id="w" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{wat_a}"/><stop offset="1" stop-color="{wat_b}"/>'
        f"</linearGradient></defs>",
        f'<rect width="{w}" height="{horizon}" fill="url(#s)"/>',
        f'<rect y="{horizon}" width="{w}" height="{h-horizon}" fill="url(#w)"/>',
    ]
    # sun or moon, an octagon of rects
    for i, (dx, dw) in enumerate([(1, 3), (0, 5), (0, 5), (1, 3)]):
        body.append(
            f'<rect x="{28+dx}" y="{5+i}" width="{dw}" height="1" fill="{sky_b}" opacity="0.85"/>'
        )
    body.append(pixels(LANDMARKS[slug], key, ox=48, oy=horizon - 8))
    # dock and cat on the left, boat only for the big can
    if slug == "the-big-can":
        body.append(f'<rect x="6" y="{horizon-1}" width="12" height="2" fill="#DCEFF2"/>')
        body.append(f'<rect x="8" y="{horizon-2}" width="8" height="1" fill="#A8C4CC"/>')
    else:
        body.append(f'<rect x="0" y="{horizon-1}" width="20" height="2" fill="#3A2416"/>')
    catkey = {"c": "#0B141C", "b": "#5A4436", "a": "#E8DCC4", "e": "#F06A5C"}
    body.append(pixels(CAT, catkey, ox=7, oy=horizon - 11))
    # line and bobber
    body.append(f'<rect x="20" y="{horizon-9}" width="16" height="1" fill="#0B141C"/>')
    body.append(f'<rect x="36" y="{horizon-9}" width="1" height="16" fill="#DCEFF2"/>')
    body.append(f'<rect x="35" y="{horizon+7}" width="3" height="3" fill="#F06A5C"/>')
    # drifting silhouettes, tinted toward the floor colour
    for (fx, fy) in [(6, 26), (46, 30), (24, 34), (54, 22)]:
        body.append(pixels(FISH_SHADOW, {"d": wat_b}, ox=fx, oy=fy))
    return svg(w, h, "".join(body), 'aria-hidden="true" preserveAspectRatio="xMidYMid slice"')


for slug, sa, sb, wa, wb, key in PLACES:
    write(f"assets/img/places/{slug}.svg", place_card(slug, sa, sb, wa, wb, key))


# --------------------------------------------------------------------------
# Fish. Six body shapes, tinted per species.
# --------------------------------------------------------------------------

SHAPES = {
    "fish": [
        "...ffff...",
        "..ffffff.f",
        ".fffffffff",
        "ffefffffff",
        ".fffffffff",
        "..ffffff.f",
        "...ffff...",
    ],
    "goby": [
        "....ff....",
        "..ffffff..",
        ".ffffffff.",
        "ffefffffff",
        "ffffffffff",
        ".ffffff.ff",
        "..ffff....",
    ],
    "koi": [
        "..f.ffff..",
        ".fffffffff",
        ".fffffffff",
        "ffefffffff",
        ".fffffffff",
        ".fffffffff",
        "..f.ffff.f",
    ],
    "eel": [
        "..........",
        "..ffff....",
        ".fefffff..",
        "..fffffff.",
        "....ffffff",
        "......ffff",
        "..........",
    ],
    "ray": [
        "....ff....",
        "..ffffff..",
        ".ffffffff.",
        "ffffffffff",
        ".ffffffff.",
        "...ffff.ff",
        "....ff....",
    ],
    "crab": [
        "..........",
        "f........f",
        "ff.ffff.ff",
        ".ffffffff.",
        ".ffefefff.",
        ".ffffffff.",
        "..f.ff.f..",
    ],
    "jelly": [
        "...ffff...",
        "..ffffff..",
        ".ffffffff.",
        ".ffefeffff",
        ".ffffffff.",
        "..f.ff.f..",
        "..f..f..f.",
    ],
    "shark": [
        "....f.....",
        "...fff....",
        "..fffffff.",
        "fffffffff.",
        "ffeffffff.",
        "..fffffff.",
        "....ff...f",
    ],
}

# name, rarity, shape, body colour
FISH = [
    ("Minnow", "common", "fish", "#7FC7D6"),
    ("Sun Perch", "common", "fish", "#F5A05C"),
    ("Greenling", "common", "fish", "#6FBF8F"),
    ("Dockside Koi", "rare", "koi", "#F06A5C"),
    ("Lanternfish", "epic", "fish", "#FFC94A"),
    ("Tide Warden", "mythic", "shark", "#7FC7D6"),
    ("Sprinkle Fry", "common", "fish", "#F0A6C8"),
    ("Glazed Goby", "common", "goby", "#E4C39B"),
    ("Jelly Filled", "common", "jelly", "#C46A9A"),
    ("Frosted Ray", "rare", "ray", "#BFE3F2"),
    ("Old Fashioned", "epic", "fish", "#C98A3C"),
    ("Bean Crab", "common", "crab", "#6B4A2E"),
    ("Creamer Jelly", "common", "jelly", "#F2E6D2"),
    ("Espresso Eel", "uncommon", "eel", "#4A2E1E"),
    ("Latte Ray", "uncommon", "ray", "#D9B48A"),
    ("The Last Drop", "epic", "fish", "#3A2416"),
    ("Third Refill", "mythic", "fish", "#F2E6D2"),
    ("Soap Minnow", "common", "fish", "#BFE0D2"),
    ("Bath Bubble", "common", "jelly", "#DCEFF2"),
    ("Duckling", "uncommon", "fish", "#FFC94A"),
    ("Rubber Ray", "uncommon", "ray", "#F5C24A"),
    ("The Big Shadow", "epic", "shark", "#2C3A46"),
    ("Porcelain Koi", "mythic", "koi", "#F2F6F7"),
    ("Silt Goby", "common", "goby", "#8A8A5C"),
    ("Moss Crab", "common", "crab", "#5C8A5C"),
    ("Column Eel", "uncommon", "eel", "#A8B0B4"),
]


def slugify(name):
    return "".join(c.lower() if c.isalnum() else "-" for c in name).strip("-")


for name, rarity, shape, colour in FISH:
    art = SHAPES[shape]
    body = pixels(art, {"f": colour, "e": "#0B141C"})
    write(
        f"assets/img/fish/{slugify(name)}.svg",
        svg(len(art[0]), len(art), body, f'aria-hidden="true"'),
    )

print(f"places: {len(PLACES)}  fish: {len(FISH)}")


# --------------------------------------------------------------------------
# Hero scene, brand mark, favicon.
# --------------------------------------------------------------------------

LIGHTHOUSE = [
    "..dddd..",
    ".dccccd.",
    ".daaaad.",
    "ddddddd.",
    ".abbba..",
    ".aaaaa..",
    ".abbba..",
    ".aaaaa..",
    ".abbba..",
    "daaaaad.",
    "dddddddd",
]


def scaled(art, key, ox, oy, s):
    inner = pixels(art, key)
    return f'<g transform="translate({ox},{oy}) scale({s})">{inner}</g>'


def hero():
    w, h, horizon = 200, 150, 52
    parts = [
        '<defs>'
        '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#3E2F5E"/><stop offset=".55" stop-color="#8B5A70"/>'
        '<stop offset="1" stop-color="#F5A05C"/></linearGradient>'
        '<linearGradient id="water" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#2C6274"/><stop offset=".45" stop-color="#173C4E"/>'
        '<stop offset="1" stop-color="#0A1622"/></linearGradient>'
        '</defs>',
        f'<rect width="{w}" height="{horizon}" fill="url(#sky)"/>',
        f'<rect y="{horizon}" width="{w}" height="{h-horizon}" fill="url(#water)"/>',
    ]
    # sun
    for i, (dx, dw) in enumerate([(2, 8), (1, 10), (0, 12), (0, 12), (0, 12), (0, 12), (1, 10), (2, 8)]):
        parts.append(f'<rect x="{104+dx}" y="{16+i}" width="{dw}" height="1" fill="#F5A05C"/>')
    # lighthouse
    lkey = {"a": "#DCEFF2", "b": "#F06A5C", "c": "#FFC94A", "d": "#0B141C"}
    parts.append(scaled(LIGHTHOUSE, lkey, 158, horizon - 24, 2.2))
    # dock
    parts.append(f'<rect x="0" y="{horizon-3}" width="70" height="3" fill="#5A3A22"/>')
    parts.append(f'<rect x="0" y="{horizon-4}" width="70" height="1" fill="#7A5230"/>')
    # cat
    catkey = {"c": "#0B141C", "b": "#5A4436", "a": "#E8DCC4", "e": "#F06A5C"}
    parts.append(scaled(CAT, catkey, 16, horizon - 24, 2))
    # rod, line, bobber
    parts.append('<path d="M40 30 L118 46" stroke="#0B141C" stroke-width="1.4" fill="none"/>')
    parts.append(f'<rect x="117" y="46" width="1" height="42" fill="#DCEFF2"/>')
    parts.append('<rect x="114" y="88" width="7" height="3" fill="#F06A5C"/>')
    parts.append('<rect x="114" y="91" width="7" height="3" fill="#DCEFF2"/>')
    # foam line along the horizon
    foam = []
    y = horizon
    for x in range(0, w, 4):
        yy = horizon + (0 if (x // 4) % 3 else -1)
        foam.append(f'<rect x="{x}" y="{yy}" width="4" height="1" fill="#DCEFF2"/>')
    parts.extend(foam)
    # drifting silhouettes, darker the deeper they are
    for (fx, fy, s, shade) in [
        (18, 66, 1.6, "#14384A"), (150, 72, 1.4, "#123244"), (86, 78, 1.8, "#0F2C3C"),
        (36, 104, 2.0, "#0D2434"), (166, 112, 1.6, "#0C2030"), (104, 126, 2.2, "#0B1C2A"),
    ]:
        parts.append(scaled(FISH_SHADOW, {"d": shade}, fx, fy, s))
    return svg(w, h, "".join(parts), 'aria-hidden="true" preserveAspectRatio="xMidYMid slice"')


write("assets/img/hero-scene.svg", hero())

catkey = {"c": "#0B141C", "b": "#5A4436", "a": "#E8DCC4", "e": "#F06A5C"}
write("assets/img/mark.svg", svg(10, 10, pixels(CAT, catkey), 'aria-hidden="true"'))
write(
    "assets/img/favicon.svg",
    svg(10, 10, '<rect width="10" height="10" fill="#0A1622"/>' + pixels(CAT, catkey)),
)
print("hero + marks written")
