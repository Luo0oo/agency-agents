# Maintenance Log — Luo's Fork

This is Luo0oo's personal-pack fork of [msitarzewski/agency-agents](https://github.com/msitarzewski/agency-agents).

## Why this fork exists

- Upstream is healthy (89k stars, MIT, actively pushed) but has a single
  maintainer and a backlog of unmerged fixes — including two CRITICAL
  security issues that have been open for weeks.
- This fork carries those security fixes ahead of upstream and adds CI
  gates so equivalent regressions can't reappear.
- The fork is intended to be installed as a personal agent pack
  alongside Luo's PAI (`~/.claude/agents/`), not as a competing project.

## Upstream tracking

| Field | Value |
| --- | --- |
| Upstream | https://github.com/msitarzewski/agency-agents |
| Upstream branch | `main` |
| Local remote name | `upstream` |
| Sync command | `git fetch upstream && git merge upstream/main` |

## Fix log

| Date       | Branch                         | Upstream issue | Summary |
| ---------- | ------------------------------ | -------------- | ------- |
| 2026-05-01 | `security/fixes-batch-1`       | #478           | Strip U+00AD soft hyphen from app-store-optimizer + mobile-app-builder; add `scripts/check-invisible-chars.sh` CI gate |
| 2026-05-01 | `security/fixes-batch-1`       | #477           | Replace hardcoded `'secure_password'` / `'password123'` literals with env-var refs in api-tester + performance-benchmarker |
| 2026-05-01 | `security/fixes-batch-1`       | #473           | Quote zk-steward frontmatter to satisfy YAML parser; add `scripts/check-frontmatter.sh` CI gate |
| 2026-05-01 | `security/fixes-batch-1`       | (novel)        | Replace bypassable substring filter with AST whitelist `_compile_safe_lambda` in `engineering/engineering-ai-data-remediation-engineer.md` — original `eval()` gate could be defeated by string-prefix tricks like `getattr(__builtins__, '__imp'+'ort__')` |
| 2026-05-01 | `security/fixes-batch-1`       | (PAI tooling)  | Add `scripts/normalize-for-pai.py` and `scripts/sync-to-pai.sh` for curated import into PAI's `~/.claude/agents/` (drops `vibe`/`tools`/`author`/`services`/`emoji`, strips dead `Instructions Reference` footers, adds `model:` field) |

## CI gates

Both gate scripts live in `scripts/` and exit non-zero on detection.
Run them locally before opening a branch for merge:

```bash
bash scripts/check-invisible-chars.sh .
bash scripts/check-frontmatter.sh .
```

Wire into pre-commit, GitHub Actions, or PAI verification hooks as
appropriate. They are dependency-light (only PyYAML for the
frontmatter check).

## Sync cadence

Recommended: pull from `upstream/main` monthly. After every sync:

1. `bash scripts/check-invisible-chars.sh .`
2. `bash scripts/check-frontmatter.sh .`
3. If either fails, fix on a `security/sync-YYYYMM` branch before merging
   forward.

## Out of scope (intentionally NOT in this fork)

- New agents from upstream PRs (#495 email-marketing, #485 lead-gen, etc.)
  — these can be cherry-picked deliberately if useful, not bulk-merged.
- Tooling integrations beyond the CI gates above.
- Renaming, restructuring, or repackaging upstream files. Keeps merge
  conflicts minimal.

## Reporting issues back upstream

If a fix here would benefit the wider community, open an upstream PR
**from a fresh branch off `upstream/main`** rather than from this fork's
`main`, so the upstream diff stays clean. Reference the corresponding
upstream issue number in the PR description.
