#!/usr/bin/env python3
"""Extract Rex's 41 built-in theme palettes into app/resources/themes.json."""
import json
import sys
from pathlib import Path

SRC = Path(
    sys.argv[1]
    if len(sys.argv) > 1
    else "/home/ryan/Work/little-arms-research/rex-dmg/extracted/Rex/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/Contents/Resources/themes.json"
)
DST = Path(__file__).resolve().parent.parent / "app" / "resources" / "themes.json"


def main() -> None:
    raw = json.loads(SRC.read_text(encoding="utf-8"))
    out = []
    for item in raw:
        s = item.get("source") or {}
        ansi = s.get("ansi") or []
        if len(ansi) < 16:
            continue
        out.append(
            {
                "id": item["id"],
                "name": item["name"],
                "appearance": item.get("appearance", "dark"),
                "background": s["background"],
                "foreground": s["foreground"],
                "cursor": s.get("cursor") or s["foreground"],
                "cursorText": s.get("cursorText") or s["background"],
                "selectionBackground": s.get("selectionBackground") or ansi[4],
                "selectionForeground": s.get("selectionForeground") or s["foreground"],
                "ansi": ansi[:16],
            }
        )
    # Put Merino Light / Merino Dark first in their respective modes, rest alphabetical.
    out.sort(
        key=lambda t: (
            0 if t["id"] in ("merino-light", "merino-dark") else 1,
            t["name"].lower(),
        )
    )
    DST.write_text(json.dumps(out, indent=2) + "\n", encoding="utf-8")
    light = sum(1 for t in out if t["appearance"] == "light")
    dark = sum(1 for t in out if t["appearance"] == "dark")
    print(f"Wrote {len(out)} themes ({light} light, {dark} dark) to {DST}")


if __name__ == "__main__":
    main()
