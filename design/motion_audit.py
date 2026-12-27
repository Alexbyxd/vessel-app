#!/usr/bin/env python3
"""Contract check for the Faro Pastel motion sheets.

Guards the motion contract of the design system (durations and easings from
`design/system.md`), the sheet convention of `gentle-design` and the
no-external-URL rule. Run from the repository root:

    python3 design/motion_audit.py

Covers every motion sheet (`NN-motion-*.html`) of the Faro Pastel designs.
"""
import re
import sys
from pathlib import Path

DESIGN_DIRS = ("sam-enfoque-faro", "sam-diario-faro", "sam-agenda-faro", "sam-ajustes-faro", "sam-onboarding-faro", "sam-splash-faro", "sam-avatar-faro")

# Tokens declared in design/system.md: press 140, state 180, page 420,
# container 480, stagger 60, bars/ring 700, bounce 420, sheet 420 (leave 90,
# enter 210, close 260), scrim 180, shimmer 1400, sheen 1500, beam/check 900,
# live dot 1000, sink 2500. `70` is the bars stagger the system table names.
ALLOWED_MS = {
    60, 70, 90, 140, 180, 210, 260, 420, 480, 520, 700, 900, 1000, 1400, 1500, 2500,
}
# Choreography totals: sums of tokens, same precedent as design/sam-finanzas-faro/08.
CHOREOGRAPHY_MS = {1600, 1800, 2400}

root = Path(__file__).resolve().parents[1]
system_md = (root / "design" / "system.md").read_text(encoding="utf-8")
tokens = {h.lower() for h in re.findall(r"#[0-9a-fA-F]{6}\b", system_md)}

sheets = sorted(
    path
    for design in DESIGN_DIRS
    for path in (root / "design" / design).glob("*-motion-*.html")
)
if not sheets:
    print("no motion sheets found")
    sys.exit(1)

failed = False
for path in sheets:
    text = path.read_text(encoding="utf-8")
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
        "430x932": "430px" in text and "932px" in text,
        "replay-button": "Reproducir" in text,
        "spec-row": 'class="spec-row"' in text,
        "reduced-motion": "@media (prefers-reduced-motion: reduce)" in text,
        "focus-visible": ":focus-visible" in text,
        "durations": not bad_ms,
    }
    label = f"{path.parent.name}/{path.name}"
    print(f"{label}: {checks} missing={missing} bad_ms={bad_ms}")
    failed = failed or any(not ok for ok in checks.values())

sys.exit(1 if failed else 0)
