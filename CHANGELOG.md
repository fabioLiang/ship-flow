# Changelog — ship-flow

All notable changes to `ship-flow` are documented in this file following Semantic Versioning.

## [1.3.0] — 2026-12-28

### Added
- **Claude Code Plugin & Marketplace Manifests** (`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`):
  - **Why**: lets others install with `/plugin marketplace add fabioLiang/ship-flow` and `/plugin install ship-flow@ship-flow` instead of cloning by hand.
  - The repository root is the plugin (root `SKILL.md`, no `skills/` directory), so no existing file moved. The version lives only in `plugin.json`; the marketplace entry omits it so the two cannot disagree.
- **CI**: manifest and version-sync check (`plugin.json`, `SKILL.md`, `check-update.sh`, `CHANGELOG.md`, both READMEs) and updater tests for plugin installs.

### Changed
- **Built-in updater disabled in plugin installs** (`scripts/check-update.sh`, `SKILL.md`, `references/personalization.md`):
  - **Why**: overwriting files inside the plugin cache would leave them out of step with the version the plugin system has recorded.
  - Detection uses the plugin cache / marketplace directory layout, not the presence of `plugin.json`, because git clones under `skills/` now contain that file too and must keep the updater.
  - The default check exits silently, `--force` / `--skip` print the plugin update command, and `--apply` refuses, including when another copy targets a plugin directory.
- `--apply` now also replaces `.claude-plugin/`, so upgraded git-clone installs do not keep a stale plugin version.

## [1.2.0] — 2026-12-25

### Added
- **Tiered 9-Step Competitor Research Funnel & Safe Evaluation Protocol** (`references/competitor-research.md`):
  - **Why**: `reuse-and-screening.md` covered picking libraries, not comparing competing products end-to-end or preventing third-party software from mutating user configs during trials.
  - Adds 3 sizing tiers (small tool: 5–8 searched / 2–3 inspected / no live trial; regular product: 10–15 / 2–3 live trials; crowded long-term product: full 9-step funnel with 5–7 live trials).
  - Standardizes source review by the Coordinator for ranking-critical conclusions (preventing uneven Worker scoring), issue/community discussion status differentiation (shipped / unresolved / proposed), 4-mode component-level adoption (requiring a standalone trial run before claiming code can be copied directly), and positioning ("why choose us" + explicit non-goals).
  - Adds 7 third-party software evaluation safety redlines backed by real lessons (pre-launch source audit, pre/post/final global config hash fingerprints, isolated data dir / stripped API keys / no telemetry / localhost-only / minimal permissions, package hash/signature + scan + disabled install scripts, command review, process/port cleanup, and immediate stop-and-report on boundary violations).
- **Structured 6-Part `Grill` Format & Process Management** (`references/grill.md`):
  - **Why**: Prevents impression-based recommendations that shift once competitors are checked, stops mid-Grill research detours from losing agenda progress, and forces differentiation and measurable acceptance bars before `Plan`.
  - Defines the fixed 6-part single-question format (question + example, initial lean, competitor evidence with explicit tested vs. source-only labels and skipping personal-preference items, 2–4 option trade-offs, final recommendation with change rationale, standalone 1-line confirmation), `concise` 1–3 line compression, a real reference example, and 7 process rules (agenda, immediate provenance logging, detour progress recap, new-idea triage, two mandatory product positioning questions, pre-`Plan` spike verification, unchanged closing prompt).
- **Product Brief & Grill Log Template** (`assets/brief.template.md`):
  - **Why**: Separates Coordinator/user discovery notes, decision provenance (`用户提出` / `Coordinator 补充`), positioning/acceptance bars, and pre-`Plan` spikes into `docs/brief.md` so Worker contexts reading `docs/tickets/` stay lean.

### Changed
- **`SKILL.md` (minimal growth)**: Concisely references `grill.md`, `competitor-research.md`, and `docs/brief.md` in Step 2 `Grill` and the P0 routing row while keeping Iron Rules 1–6, Coordinator-only guard/description, and dual-mode state machine untouched.
- **`references/reuse-and-screening.md`**: Links `competitor-research.md` and adds the 4-mode component-level adoption table with the standalone trial-run requirement for direct code reuse.
- **`assets/tickets.template.md`**: Adds `Brief` header pointer to `docs/brief.md` (`../brief.md`) only (`Recoverable Project State` and ticket table untouched).
- **Version & Docs Sync**: Bumps `SKILL.md`, `scripts/check-update.sh`, and bilingual READMEs to `v1.2.0` (29 skill files).

## [1.1.2] — 2026-12-24

### Fixed
- **Cross-Platform Python 3 Detection, `grep`/`sed` JSON Fallback & Explicit `--force` Errors** (`scripts/check-update.sh`, `.github/workflows/ci.yml`):
  - **Root Cause (Why)**: On Windows 11 Git Bash and minimal shells without `jq` or `python3` — where Python 3 is installed as `python` or `py -3`, or `python3` is a non-functional Microsoft Store App Execution Alias stub — `scripts/check-update.sh` previously exited silently on default and `--force` checks, aborted `--apply` with `failed to parse latest release JSON`, and skipped two-layer diff analysis.
  - **Unified Python 3 Detection**: Added `detect_python3()` probing `python3` → `python` → `py -3` with a live Python 3 check (`sys.version_info[0] == 3`), routing JSON parsing, `OLD_VERSION` extraction, and two-layer diff/guardrail analysis through the detected interpreter with UTF-8 env settings and positional `sys.argv` path arguments (MSYS2 Git Bash safe).
  - **Zero-Dependency JSON Fallback**: Added a pure `grep`/`sed` fallback extracting `tag_name` and release `html_url` when neither `jq` nor Python 3 is available so `--force` and online `--apply` keep working.
  - **Explicit `--force` Failure Reporting**: `--force` now prints an explicit check-failure error and reason (non-zero exit) when JSON parsing still fails or yields an empty tag, while default 7-day background checks remain silent.
  - **CI Regression Tests**: Added tests covering `python`-only (with a failing `python3` stub), `py -3`, no-`jq`/no-Python fallback, and parse-error reporting.

## [1.1.1] — 2026-12-24

### Fixed
- **External Update Backups Outside `skills/`** (`scripts/check-update.sh`, `.github/workflows/ci.yml`, `SKILL.md`, `references/personalization.md`, `README*.md`):
  - **Root Cause (Why)**: Previously, `scripts/check-update.sh --apply` saved backups as sibling directories (`skills/ship-flow.bak-<ver>/`) containing a full `SKILL.md`. Claude Code and Codex scan every subdirectory inside `skills/`, causing duplicate skills to appear, accumulating old copies on every upgrade, and risking accidental loading of stale pre-`v1.1.0` backups lacking Coordinator-only guards.
  - **Fix**: Backups now move outside `skills/` to `${XDG_CACHE_HOME:-~/.cache}/ship-flow/backups/<version>/` (overridable via `SHIP_FLOW_BACKUP_DIR`). Guardrails reject backup destinations placed inside the skill directory or its immediate `skills/` parent directory, and rollback restores cleanly from the external backup path.
  - **Legacy Warning & Version Parsing**: `--apply` emits a non-destructive warning when leftover sibling `ship-flow.bak-*` folders are detected (never auto-deletes user files), and `OLD_VERSION` parsing now also supports `# ship-flow vX.Y.Z` headers.
  - **CI Verification**: Added CI checks confirming only a single `SKILL.md` exists inside `skills/` after both upgrade and rollback.
  - **Upgrade Cleanup Reminder**: Users upgrading from `v1.0.0` or `v1.1.0` should manually remove any leftover `skills/ship-flow.bak-*` directories from their global skills folder so older duplicate copies are not discovered.

## [1.1.0] — 2026-12-24

### Added
- **Wave 4 Diff Code Review** (`references/code-review.md`, integrated into `references/agent-roles.md`, `references/ticket-and-gates.md §3.5`, and `SKILL.md` Iron Rule 5 / P2):
  - **Why**: Hard Gates only prove code compiles and existing tests pass—not that code is free of security flaws, race conditions, missing edge cases, or swallowed errors.
  - Strictly executed by read-only `verifier-worker` after Hard Gates (`git diff main...HEAD`); Coordinator is explicitly barred from reviewing code directly even if asked (protects decision context and Iron Rule 1).
- **4-Step Structured Debugging on Stop-Loss** (`references/debug.md`, integrated into `references/ticket-and-gates.md §5` and `SKILL.md` auto-reset / P2):
  - **Why**: Requiring ad-hoc notes on stop-loss often invites blind retries or symptom-only patches. A fixed Reproduce → Isolate → Diagnose → Fix & Prevention flow forces root-cause evidence (or honest `未定位`) and feeds regression tests + guards back into `scripts/verify-gates.sh`.
  - Owned Mandate Worker executes debugging and writes the 4-section stop-loss report; `verifier-worker` read-only verifies root cause; Coordinator is barred from debugging directly.
- **Testing Strategy in Step 3 `Plan`** (`references/testing-strategy.md`, integrated into `SKILL.md §2 Step 3`, `references/ticket-and-gates.md`, and `assets/tickets.template.md`):
  - **Why**: A command in `Hard Gate` (e.g., `pnpm test`) does not define *what* must be verified. Defining concrete `测试要点` / `Test Points` during `Plan` prevents shrinking coverage later and aligns acceptance criteria before coding starts.
  - Only lens allowed directly by Coordinator during `Plan` (no code reading; coverage-gap audits go to read-only `verifier-worker`). Adds explicit prohibition against deleting/skipping/weakening planned tests.
- **Two-Layer Personalization & Safe Update Merging** (`references/personalization.md`, `SKILL.md §0`, `scripts/check-update.sh`, `.github/workflows/ci.yml`):
  - **Why**: Separating core trunk updates from user tweaks (`${XDG_CONFIG_HOME:-~/.config}/ship-flow/my-changes.md`, overridable via `SHIP_FLOW_USER_LAYER`) prevents upgrades from wiping habits or leaking preferences into public repos, and eliminates guessing during conflict resolution.
  - Enforces non-relaxable safety guardrails (hard-reject even if marked `已采纳`), `观察中`/`已采纳` gating, default 5-count / 14-day batch reminders, section-level conflict diff checks in `--apply` without modifying `my-changes.md`, and CI self-tests for the updater.
- **Apache-2.0 Third-Party Compliance Foundation** (`LICENSES/Apache-2.0.txt`, `THIRD_PARTY_NOTICES.md`):
  - **Why**: Properly fulfill Apache-2.0 §4 & §6 obligations and keep MIT core boundaries distinct from derivative checklists.
  - Adapted `code-review.md`, `debug.md`, and `testing-strategy.md` from `anthropics/knowledge-work-plugins` (`engineering` plugin `v1.2.1`, Original Author: Anthropic, Apache-2.0). Upstream had no `NOTICE` file as of `2026-12-20`; no Anthropic endorsement is implied.

### Changed
- **Updated `SKILL.md` §6 Acknowledgments & Release Docs**: Replaced the former "zero copied code" statement with accurate MIT core vs. Apache-2.0 adapted checklist disclosures across `SKILL.md`, `README.md`, and `README.zh-CN.md`.
- **Field Feedback Hardening (`#1–#3`)**:
  - **Codex Global Install Path (`#1`)**: Recommended `~/.agents/skills/ship-flow` in `README.md` and `README.zh-CN.md` (verified on `codex-cli 0.177.4`; avoids touching `~/.codex` auth/config while keeping `~/.codex/skills/ship-flow` as an alternative).
  - **Coordinator-Only Scope & Dispatch Isolation (`#2`)**: Shortened `SKILL.md` frontmatter `description` to remove broad false-positive triggers, added an early-exit guard banner right under the title, and added a mandatory isolation clause in `references/agent-roles.md` §1 so globally installed Workers do not waste ~16 KB context or impersonate the Coordinator.
  - **Split `AGENTS.template.md` / `COORDINATOR.template.md` (`#3`)**: Separated Coordinator-only orchestration rules into `assets/COORDINATOR.template.md` (copied to `docs/COORDINATOR.md`, skipped by Workers), keeping root `AGENTS.md` lean for tools like Codex that auto-inject it into every Worker (`references/ticket-and-gates.md` §1, `references/adopt-existing.md` Step 3, `SKILL.md` P0).
- **Unchanged by design**: `assets/dashboard.template.html` and all `Recoverable Project State` table fields remain intentionally untouched in `v1.1.0`.

## [1.0.0] — 2026-12-20

### Added
- **Adaptive Onboarding (`guided` / `concise`)**: Friendly 4-step plain-language checklist for newcomers (even on empty/vague cold starts) and ultra-lean mode for veterans to save tokens; switchable anytime.
- **Built-in `Grill → Plan → Goal` Protocol**: Cross-platform native workflow (Antigravity / Claude Code / Codex) with zero dependency on platform-specific slash commands.
- **Dual-Level Reuse-First & 5-Point Anti-AI-Slop Screening** (`references/reuse-and-screening.md`): Scans GitHub and mainstream package/release platforms before coding; prioritizes mature permissive open-source packages and whole-engine/component composition while rejecting overnight zero-user AI-slop wrappers.
- **Brownfield 5-Step Adoption Guide** (`references/adopt-existing.md`): Non-destructive onboarding for halfway/existing repositories with `known baseline` safety nets.
- **Control / Execution Separation & Disjoint Mandates** (`references/agent-roles.md`): Multi-wave parallel orchestration, message router discipline, cross-platform sequential fallback, and field-tested pitfalls.
- **Dual Execution Mode State Machine (`gate` / Agile vs `waterfall`)**: Persisted in `docs/tickets/` Recoverable Project State with plain aliases (`agile`, `敏捷`, `waterfall`), explicit-endpoint guardrail, auto-reset, and forced downgrade on high-risk actions.
- **0→1 Vertical-Slice Discipline, Hard Gates & Independent QA** (`references/ticket-and-gates.md`): Showcase harness proof before complex UI, design token lock before main UI, vector/asset integrity checks, desktop + mobile zero-overflow QA, and 2-attempt stop-loss.
- **Privacy Audit, Two-Stage Aesthetics & Gallery Bilingual README** (`references/readme-and-privacy.md`): Full-repo privacy/compliance checklist, kickoff style directions + baseline + optional Visual Craft Pass, dual-theme SVG heroes, metadata-stripped showcases, Recent Updates, collapsible appendix, and Star CTA.
- **Full Git / GitHub Governance, Optional Tauri v2 & Cron Pulse** (`references/release-and-pulse.md`): `users.noreply.github.com` hygiene, Conventional Commits, safe `git revert` PR rollback, Beta → Stable promotion, zero-duplication Tauri v2 cross-platform release workflow, and read-only weekly pulse.
- **Interactive Snapshot Dashboard & Safe Update Checker**:
  - `assets/dashboard.template.html`: Dual-view dashboard (`运行总览` | `指令速查`) with stage stepper (`Grill → Plan → Goal → Build → QA → Release`), dynamic `activeNode` topology, `running / done / total` subagent counters, refresh trigger reason, one-click copy `ship-flow` native commands, and a default-collapsed optional platform commands section (`Antigravity` / `Claude Code` / `Codex`).
  - `scripts/check-update.sh`: 7-day quiet check pointing to `fabioLiang/ship-flow`, `--force`, `--skip <version>`, and user-confirmed `--apply` (backup + `SKILL.md` verification + automatic rollback).
- **Reusable Templates**: `scripts/{verify-gates,privacy-scan,gh-pulse}.template.sh` (with `.env*` & optional image EXIF/GPS checks), `assets/{AGENTS,tickets}.template.md`, and stack-agnostic `assets/github/{ci.template.yml,pull_request_template.md,bug_report.md,feature_request.md}`.
