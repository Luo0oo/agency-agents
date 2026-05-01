#!/usr/bin/env bash
# Scan repo for INVISIBLE Unicode characters that are documented prompt-injection vectors.
# Visible-but-non-ASCII chars (¥, ±, ×, °, accents, CJK, etc.) are intentionally NOT flagged.
# Exits non-zero if any invisible vectors are found. Intended for CI and pre-commit hooks.
#
# Targets:
#   U+00AD       SOFT HYPHEN          (#478 vector)
#   U+200B-200D  ZERO-WIDTH SPACE/NJ/JOINER
#   U+2060       WORD JOINER
#   U+FEFF       ZERO-WIDTH NO-BREAK SPACE / BOM (mid-file only)
#   U+202A-202E  BIDI OVERRIDES
#   U+2066-2069  DIRECTIONAL ISOLATES
set -euo pipefail

ROOT="${1:-.}"

python3 - "$ROOT" <<'PY'
import os, sys

ROOT = sys.argv[1]
INVISIBLE = {
    0x00AD: "SOFT HYPHEN (U+00AD)",
    0x200B: "ZERO WIDTH SPACE (U+200B)",
    0x200C: "ZERO WIDTH NON-JOINER (U+200C)",
    0x200D: "ZERO WIDTH JOINER (U+200D)",
    0x2060: "WORD JOINER (U+2060)",
    0xFEFF: "ZERO WIDTH NO-BREAK SPACE / BOM (U+FEFF)",
    0x202A: "LEFT-TO-RIGHT EMBEDDING (U+202A)",
    0x202B: "RIGHT-TO-LEFT EMBEDDING (U+202B)",
    0x202C: "POP DIRECTIONAL FORMATTING (U+202C)",
    0x202D: "LEFT-TO-RIGHT OVERRIDE (U+202D)",
    0x202E: "RIGHT-TO-LEFT OVERRIDE (U+202E)",
    0x2066: "LEFT-TO-RIGHT ISOLATE (U+2066)",
    0x2067: "RIGHT-TO-LEFT ISOLATE (U+2067)",
    0x2068: "FIRST STRONG ISOLATE (U+2068)",
    0x2069: "POP DIRECTIONAL ISOLATE (U+2069)",
}

EXTS = (".md", ".sh", ".json", ".yaml", ".yml", ".js", ".ts", ".py")
hits = 0
for root, dirs, files in os.walk(ROOT):
    if ".git" in root.split(os.sep): continue
    for fn in files:
        if not fn.endswith(EXTS): continue
        path = os.path.join(root, fn)
        try:
            with open(path, "r", encoding="utf-8") as fh:
                text = fh.read()
        except Exception:
            continue
        for ln, line in enumerate(text.split("\n"), 1):
            for cp, name in INVISIBLE.items():
                if cp == 0xFEFF and ln == 1 and line.startswith(chr(0xFEFF)):
                    continue
                if chr(cp) in line:
                    snippet = line.replace(chr(cp), f"[{cp:04X}]")[:140]
                    print(f"{path}:{ln}  {name}  {snippet}")
                    hits += 1

if hits:
    print(f"\nFAIL: {hits} invisible-character occurrences detected.")
    sys.exit(1)
print(f"OK: no invisible Unicode injection vectors found in {ROOT}")
PY
