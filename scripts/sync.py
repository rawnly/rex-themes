#!/usr/bin/env python3
"""Regenerate the plugin from Rex's themes.json.

Rex ships its themes as a design-token bundle; every variant carries an
appearance, a set of terminal colors and 16 ANSI slots. This script keeps a slim
snapshot of that data in data/rex-themes.json and derives from it:

    lua/rex-themes/palettes.lua   the base16 palettes Neovim renders with
    colors/rex-<id>.lua           one file per variant (`:colorscheme rex-<id>`)
    colors/rex/<id>.lua           alias for the older `rex/<id>` spelling
    doc/rex-themes.txt            the variant list inside the help file

    python3 scripts/sync.py                       # from data/rex-themes.json
    python3 scripts/sync.py --themes-json PATH    # refresh the snapshot first

The full themes.json lives at

    /Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/
        Contents/Resources/themes.json

Derivation, matching Rex's own rendering:

  dark   base00 = background          base08..0F = ansi1 ansi11 ansi3 ansi2
         base01 = ansi0               ansi6 ansi4 ansi5 ansi9
         base02 = selectionBackground
         base03 = ansi8
         base04 = ansi7
         base05 = foreground
         base06 = selectionForeground
         base07 = ansi15

  light  ansi0/7/15 are text colors, so the surfaces are blended from bg/fg:
         base01 = mix(bg, fg, .06)    base06 = mix(fg, black, .25)
         base04 = mix(bg, fg, .7)     base07 = mix(fg, black, .4)
         the rest as above.
"""

import argparse
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "data", "rex-themes.json")
BUNDLED = (
    "/Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle"
    "/Contents/Resources/themes.json"
)
BASE16_KEYS = ["base0" + k for k in "0123456789ABCDEF"]
# base16 slots in order, as (kind, value) per appearance.
DARK_MAP = ["background", "ansi0", "selectionBackground", "ansi8", "ansi7", "foreground",
            "selectionForeground", "ansi15", "ansi1", "ansi11", "ansi3", "ansi2",
            "ansi6", "ansi4", "ansi5", "ansi9"]
LIGHT_MAP = ["background", "mix:bg:fg:.06", "selectionBackground", "ansi8", "mix:bg:fg:.7",
             "foreground", "mix:fg:#000000:.25", "mix:fg:#000000:.4", "ansi1", "ansi11",
             "ansi3", "ansi2", "ansi6", "ansi4", "ansi5", "ansi9"]


def mix(x, y, t):
    a = [int(x[i : i + 2], 16) for i in (1, 3, 5)]
    b = [int(y[i : i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(p + (q - p) * t):02x}" for p, q in zip(a, b))


def resolve(spec, source, appearance):
    if spec.startswith("mix:"):
        _, left, right, amount = spec.split(":")
        left = source["background"] if left == "bg" else source["foreground"]
        right = source["background"] if right == "bg" else source["foreground"]
        return mix(left, right, float(amount)).lower()
    if spec.startswith("ansi"):
        return source["ansi"][int(spec[4:])].lower()
    return source[spec].lower()


def base16(theme):
    source = theme["source"]
    mapping = LIGHT_MAP if theme["appearance"] == "light" else DARK_MAP
    return {
        key: resolve(spec, source, theme["appearance"])
        for key, spec in zip(BASE16_KEYS, mapping)
    }


def read_snapshot():
    with open(SNAPSHOT) as fh:
        return json.load(fh)


def snapshot_from_bundle(path):
    """Strip a full Rex themes.json down to what this plugin needs."""
    themes = []
    for theme in json.load(open(path)):
        source = theme["source"]
        themes.append(
            {
                "id": theme["id"],
                "name": theme["name"],
                "appearance": theme["appearance"],
                "source": {
                    "background": source["background"],
                    "foreground": source["foreground"],
                    "cursor": source["cursor"],
                    "cursorText": source["cursorText"],
                    "selectionBackground": source["selectionBackground"],
                    "selectionForeground": source["selectionForeground"],
                    "ansi": source["ansi"],
                },
            }
        )
    themes.sort(key=lambda theme: theme["id"])
    os.makedirs(os.path.dirname(SNAPSHOT), exist_ok=True)
    with open(SNAPSHOT, "w") as fh:
        json.dump(themes, fh, indent=2)
        fh.write("\n")
    return themes


def write_palettes(themes):
    lines = [
        "-- Rex theme palettes, derived from Rex's themes.json by scripts/sync.py.",
        "-- `colors` holds the base16 slots Neovim renders with; `ansi`, `cursor` and",
        "-- `selection` are Rex's own terminal colors, for statuslines and terminals.",
        "-- Generated file: edit scripts/sync.py instead of editing this by hand.",
        "return {",
    ]
    for theme in themes:
        colors = base16(theme)
        source = theme["source"]
        lines += [
            f'  ["{theme["id"]}"] = {{',
            f'    title = "{theme["name"]}",',
            f'    background = "{theme["appearance"]}",',
            f'    cursor = "{source["cursor"].lower()}",',
            f'    cursorText = "{source["cursorText"].lower()}",',
            f'    selection = {{ fg = "{source["selectionForeground"].lower()}",'
            f' bg = "{source["selectionBackground"].lower()}" }},',
            "    ansi = {",
        ]
        ansi = [f'"{c.lower()}"' for c in source["ansi"]]
        for i in range(0, 16, 4):
            lines.append("      " + ", ".join(ansi[i : i + 4]) + ",")
        lines += ["    },", "    colors = {"]
        for i in range(0, 16, 4):
            chunk = ", ".join(f"{k} = \"{colors[k]}\"" for k in BASE16_KEYS[i : i + 4])
            lines.append(f"      {chunk},")
        lines += ["    },", "  },"]
    lines.append("}")
    write("lua/rex-themes/palettes.lua", "\n".join(lines) + "\n")


def write_colors(themes):
    for theme in themes:
        theme_id, name = theme["id"], theme["name"]
        write(
            f"colors/rex-{theme_id}.lua",
            f'-- {name} ({theme["appearance"]}). See :help rex-themes.\n'
            f'require("rex-themes").load("{theme_id}")\n',
        )
        write(
            f"colors/rex/{theme_id}.lua",
            f'-- Alias for `:colorscheme rex-{theme_id}`.\n'
            f'require("rex-themes").load("{theme_id}", "rex/{theme_id}")\n',
        )


def write_doc(themes):
    """Refresh the variant list inside doc/rex-themes.txt."""
    path = os.path.join(ROOT, "doc", "rex-themes.txt")
    if not os.path.exists(path):
        return
    rows = [f"    rex-{t['id']}".ljust(34) + t["name"] for t in sorted(themes, key=lambda t: t["id"])]
    text = open(path).read()
    text = re.sub(
        r"(Rex ships \d+ variants[^\n]*\n\n).*?(\n\n)",
        lambda m: m.group(1) + "\n".join(rows) + m.group(2),
        text,
        flags=re.S,
    )
    write("doc/rex-themes.txt", text)


def write(rel, text):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as fh:
        fh.write(text)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument(
        "--themes-json",
        help=f"refresh data/rex-themes.json from a full Rex themes.json (default: {BUNDLED})",
        nargs="?",
        const=BUNDLED,
    )
    args = parser.parse_args()

    themes = snapshot_from_bundle(args.themes_json or BUNDLED) if args.themes_json is not None else read_snapshot()
    write_palettes(themes)
    write_colors(themes)
    write_doc(themes)

    light = sum(1 for theme in themes if theme["appearance"] == "light")
    print(f"{len(themes)} themes ({light} light, {len(themes) - light} dark)")


if __name__ == "__main__":
    main()
