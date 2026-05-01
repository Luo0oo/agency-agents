#!/usr/bin/env python3
"""Normalize an agency-agents file for installation into ~/.claude/agents/.

Strips non-PAI frontmatter keys (vibe, tools, author, services, emoji),
removes the dead "Instructions Reference" footer that links to ai/agents/*,
adds the PAI-required `model` field, and renames to `agency-<base>.md`.

Usage:
  python3 scripts/normalize-for-pai.py <source.md> <output.md> [--model sonnet]

Used by sync-to-pai.sh to bulk-import a curated set of agents into PAI.
Pure stdlib — no PyYAML dependency, since we hand-parse the simple
frontmatter shape used by this repo.
"""
import argparse
import os
import re
import sys
from pathlib import Path

DROP_KEYS = {"vibe", "tools", "author", "services", "emoji"}
DEAD_FOOTER_RE = re.compile(
    r"\n+\*\*Instructions Reference\*\*.*?$",
    re.DOTALL,
)
TRAILING_INSTRUCTIONS_HEADER_RE = re.compile(
    r"\n+##+ +Instructions Reference\b.*?$",
    re.DOTALL,
)


def parse_frontmatter(text: str):
    """Split a document into (frontmatter_dict, ordered_keys, body).
    Hand-parses key: value lines (one-line scalars only — this repo
    doesn't use multi-line YAML in frontmatter)."""
    if not text.startswith("---\n"):
        return None, None, text
    end = text.find("\n---\n", 4)
    if end == -1:
        return None, None, text
    block = text[4:end]
    body = text[end + 5 :]
    fm = {}
    order = []
    for line in block.split("\n"):
        if not line.strip() or line.startswith("#"):
            continue
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_-]*)\s*:\s*(.*)$", line)
        if not m:
            continue
        k, v = m.group(1), m.group(2).rstrip()
        fm[k] = v
        order.append(k)
    return fm, order, body


def emit_frontmatter(fm: dict, order: list[str]) -> str:
    lines = ["---"]
    for k in order:
        lines.append(f"{k}: {fm[k]}")
    lines.append("---")
    return "\n".join(lines)


def normalize(src_text: str, model: str) -> str:
    fm, order, body = parse_frontmatter(src_text)
    if fm is None:
        raise ValueError("Source file has no YAML frontmatter — refusing to normalize")

    # 1. Drop non-PAI keys
    new_order = [k for k in order if k not in DROP_KEYS]
    new_fm = {k: fm[k] for k in new_order}

    # 2. Ensure required PAI keys
    if "name" not in new_fm:
        raise ValueError("Source missing required `name` frontmatter key")
    if "description" not in new_fm:
        raise ValueError("Source missing required `description` frontmatter key")
    if "color" not in new_fm:
        new_fm["color"] = "blue"
        new_order.append("color")

    # 3. Add `model` (override if already set — the caller decides)
    if "model" in new_fm:
        new_fm["model"] = model
    else:
        new_fm["model"] = model
        new_order.append("model")

    # 4. Strip dead footer + trailing Instructions Reference section
    body = DEAD_FOOTER_RE.sub("\n", body)
    body = TRAILING_INSTRUCTIONS_HEADER_RE.sub("\n", body)
    body = body.rstrip() + "\n"

    return emit_frontmatter(new_fm, new_order) + "\n" + body


def main():
    p = argparse.ArgumentParser()
    p.add_argument("source", help="Path to upstream agent .md file")
    p.add_argument("output", help="Path to write normalized file (in ~/.claude/agents/)")
    p.add_argument("--model", default="sonnet", choices=["opus", "sonnet", "haiku"])
    p.add_argument("--dry-run", action="store_true", help="Print to stdout, don't write")
    args = p.parse_args()

    src = Path(args.source).read_text(encoding="utf-8")
    out = normalize(src, args.model)

    if args.dry_run:
        sys.stdout.write(out)
        return

    Path(args.output).write_text(out, encoding="utf-8")
    print(f"OK  {args.source}  ->  {args.output}  (model={args.model})")


if __name__ == "__main__":
    main()
