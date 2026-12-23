#!/usr/bin/env python3
"""Contract check for the Enfoque motion sheets (design/sam-enfoque-faro/06..10).

Guards S9 (system motion tokens only), S11 (sheet convention) and the no-external-URL
rule of the gentle-design skill. Run from the repository root:

    python3 design/sam-enfoque-faro/motion-audit.py
"""
import re
import sys

SHEETS = [
    "06-motion-transiciones",
    "07-motion-microinteracciones",
    "08-motion-listas",
    "09-motion-carga",
    "10-motion-gestos",
]

# Tokens declared in design/system.md: press 140, state 180, page 420, container 480,
# stagger 60, bars/ring 700, bounce 420, sheet 420 (leave 90, enter 210, close 260),
# scrim 180, shimmer 1400, sheen 1500, beam/check 900, live dot 1000, sink 2500.
ALLOWED_MS = {60, 90, 140, 180, 210, 260, 420, 480, 520, 700, 900, 1000, 1400, 1500, 2500}
# Choreography totals: sums of tokens, same precedent as design/sam-finanzas-faro/08.
CHOREOGRAPHY_MS = {1600, 1800, 2400}

sysmd = open("design/system.md", encoding="utf-8").read()
tokens = {h.lower() for h in re.findall(r"#[0-9a-fA-F]{6}\b", sysmd)}

failed = False
for name in SHEETS:
    path = f"design/sam-enfoque-faro/{name}.html"
    text = open(path, encoding="utf-8").read()
    missing = sorted({h.lower() for h in re.findall(r"#[0-9a-fA-F]{6}\b", text)} - tokens)
    bad_ms = sorted(
        {
            int(m)
            for m in re.findall(r"(\d+)ms", text)
            if int(m) not in ALLOWED_MS and int(m) not in CHOREOGRAPHY_MS
        }
    )
    checks = {
        "tokens": not missing,
        "no-external-urls": not re.search(r"https?://|url\(|@import", text),
        f"430x932": "430px" in text and "932px" in text,
        "replay-button": "Reproducir" in text,
        "spec-row": 'class="spec-row"' in text,
        "reduced-motion": "@media (prefers-reduced-motion: reduce)" in text,
        "focus-visible": ":focus-visible" in text,
        "durations": not bad_ms,
    }
    print(f"{name}: {checks} missing={missing} bad_ms={bad_ms}")
    failed = failed or any(not ok for ok in checks.values())

sys.exit(1 if failed else 0)
