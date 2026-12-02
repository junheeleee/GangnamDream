#!/usr/bin/env python3
"""Print only the three gangnam_demo desktop export presets for an isolated RC stage."""
from pathlib import Path
import re
import sys

DEMO_PRESETS = ("Windows Demo", "macOS Demo", "Linux / Steam Deck Demo")


def demo_presets(source: str) -> str:
    blocks = re.split(r"(?=^\[preset\.\d+\]\s*$)", source, flags=re.M)
    selected = {}
    for block in blocks:
        name = re.search(r'^name="([^"]+)"$', block, re.M)
        if not name or name[1] not in DEMO_PRESETS:
            continue
        label = name[1]
        if label in selected or re.findall(r'^custom_features="([^"]*)"$', block, re.M) != ["gangnam_demo"]:
            raise ValueError(f"duplicate or incorrect feature set for {label}")
        old_id = re.match(r"\[preset\.(\d+)\]", block)[1]
        index = DEMO_PRESETS.index(label)
        block, headings = re.subn(rf"(?m)^\[preset\.{old_id}(\.options)?\]$",
                                  lambda m: f"[preset.{index}{m[1] or ''}]", block)
        if headings != 2:
            raise ValueError(f"expected preset and options for {label}")
        selected[label] = block.strip() + "\n"
    if set(selected) != set(DEMO_PRESETS):
        raise ValueError("missing desktop gangnam_demo preset")
    return "\n".join(selected[label] for label in DEMO_PRESETS)


if __name__ == "__main__":
    print(demo_presets((Path(__file__).resolve().parents[1] / "export_presets.cfg").read_text()), end="")
