#!/usr/bin/env bash
# Validate YAML frontmatter in every .md file with a leading `---` block.
# Catches the class of bug from upstream #473 (unquoted values containing
# colons, which YAML interprets as mapping starts).
# Exits non-zero on the first parse error.
set -euo pipefail

ROOT="${1:-.}"

python3 - "$ROOT" <<'PY'
import os, re, sys
try:
    import yaml
except ImportError:
    print("ERROR: PyYAML not installed. Run: pip install pyyaml", file=sys.stderr)
    sys.exit(2)

ROOT = sys.argv[1]
errs = 0
for root, dirs, files in os.walk(ROOT):
    if ".git" in root.split(os.sep): continue
    for fn in files:
        if not fn.endswith(".md"): continue
        path = os.path.join(root, fn)
        try:
            with open(path, encoding="utf-8") as f: t = f.read()
        except Exception:
            continue
        m = re.match(r"^---\n(.*?)\n---", t, re.DOTALL)
        if not m: continue
        try:
            yaml.safe_load(m.group(1))
        except yaml.YAMLError as e:
            print(f"YAML ERROR: {path}")
            print(f"  {str(e).splitlines()[0]}")
            errs += 1

if errs:
    print(f"\nFAIL: {errs} files with frontmatter parse errors.")
    sys.exit(1)
print(f"OK: all frontmatter parses cleanly in {ROOT}")
PY
