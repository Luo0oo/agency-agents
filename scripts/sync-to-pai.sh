#!/usr/bin/env bash
# Sync curated agency-agents into Luo's PAI install at ~/.claude/agents/.
#
# - Reads the IMPORT_LIST below (source path + filename + model assignment)
# - Runs scripts/normalize-for-pai.py on each
# - Writes to ~/.claude/agents/agency-<base>.md (idempotent overwrite)
# - Diffs against the previous install and prints a summary
#
# Usage:
#   bash scripts/sync-to-pai.sh           # apply
#   bash scripts/sync-to-pai.sh --dry-run # preview only
#
# Re-run after `git pull upstream main` to re-import with latest upstream
# content. Existing PAI agents NOT in the import list are never touched.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PAI_AGENTS_DIR="${HOME}/.claude/agents"
DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

# Format: "<source-relative-path>|<output-basename>|<model>"
# Output filename will be agency-<output-basename>.md
IMPORT_LIST=(
  "engineering/engineering-data-engineer.md|data-engineer|sonnet"
  "engineering/engineering-database-optimizer.md|database-optimizer|sonnet"
  "engineering/engineering-rapid-prototyper.md|rapid-prototyper|sonnet"
  "engineering/engineering-minimal-change-engineer.md|minimal-change-engineer|sonnet"
  "engineering/engineering-codebase-onboarding-engineer.md|codebase-onboarding-engineer|sonnet"
  "engineering/engineering-ai-data-remediation-engineer.md|ai-data-remediation-engineer|sonnet"
  "engineering/engineering-incident-response-commander.md|incident-response-commander|sonnet"
  "engineering/engineering-technical-writer.md|technical-writer|sonnet"
  "specialized/specialized-mcp-builder.md|mcp-builder|sonnet"
  "specialized/zk-steward.md|zk-steward|opus"
  "specialized/specialized-workflow-architect.md|workflow-architect|opus"
  "product/product-feedback-synthesizer.md|feedback-synthesizer|sonnet"
  "sales/sales-discovery-coach.md|sales-discovery-coach|sonnet"
  "marketing/marketing-linkedin-content-creator.md|linkedin-content-creator|sonnet"
  "testing/testing-reality-checker.md|reality-checker|sonnet"
  "finance/finance-bookkeeper-controller.md|bookkeeper-controller|sonnet"
  "finance/finance-financial-analyst.md|financial-analyst|opus"
  "finance/finance-fpa-analyst.md|fpa-analyst|sonnet"
  "finance/finance-investment-researcher.md|investment-researcher|opus"
  "finance/finance-tax-strategist.md|tax-strategist|opus"
)

ok=0
fail=0
new=0
updated=0
unchanged=0

mkdir -p "$PAI_AGENTS_DIR"

for entry in "${IMPORT_LIST[@]}"; do
  IFS='|' read -r src base model <<< "$entry"
  src_path="$REPO_DIR/$src"
  out_path="$PAI_AGENTS_DIR/agency-${base}.md"

  if [[ ! -f "$src_path" ]]; then
    echo "MISSING  $src"
    fail=$((fail + 1))
    continue
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    if [[ -f "$out_path" ]]; then
      tmp="$(mktemp)"
      python3 "$REPO_DIR/scripts/normalize-for-pai.py" "$src_path" "$tmp" --model "$model" >/dev/null
      if cmp -s "$tmp" "$out_path"; then
        echo "UNCHANGED $base"
        unchanged=$((unchanged + 1))
      else
        echo "WOULD-UPDATE $base ($(diff "$out_path" "$tmp" | grep -c '^[<>]') changed lines)"
        updated=$((updated + 1))
      fi
      rm -f "$tmp"
    else
      echo "WOULD-CREATE $base (model=$model)"
      new=$((new + 1))
    fi
    continue
  fi

  prev_existed=0
  prev_hash=""
  if [[ -f "$out_path" ]]; then
    prev_existed=1
    prev_hash="$(sha256sum "$out_path" | awk '{print $1}')"
  fi

  if python3 "$REPO_DIR/scripts/normalize-for-pai.py" "$src_path" "$out_path" --model "$model"; then
    ok=$((ok + 1))
    if [[ "$prev_existed" -eq 0 ]]; then
      new=$((new + 1))
    else
      new_hash="$(sha256sum "$out_path" | awk '{print $1}')"
      if [[ "$prev_hash" != "$new_hash" ]]; then
        updated=$((updated + 1))
      else
        unchanged=$((unchanged + 1))
      fi
    fi
  else
    fail=$((fail + 1))
  fi
done

echo ""
echo "──────────────────────────────────────"
echo "Sync summary:"
echo "  imported OK : $ok"
echo "  failed      : $fail"
echo "  new files   : $new"
echo "  updated     : $updated"
echo "  unchanged   : $unchanged"
echo "  output dir  : $PAI_AGENTS_DIR"
echo "──────────────────────────────────────"

if [[ "$fail" -gt 0 ]]; then
  exit 1
fi
