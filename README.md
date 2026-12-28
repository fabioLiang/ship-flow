<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./docs/assets/hero-dark.svg" />
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/hero-light.svg" />
  <img src="./docs/assets/hero-dark.svg" alt="ship-flow — Universal Multi-Agent Development & Release Workflow Skill" width="100%" />
</picture>

<br />

[![Version](https://img.shields.io/badge/release-v1.3.0-0969DA?style=flat-square)](https://github.com/fabioLiang/ship-flow/releases)
[![CI](https://img.shields.io/github/actions/workflow/status/fabioLiang/ship-flow/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/fabioLiang/ship-flow/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-1A7F37?style=flat-square)](./LICENSE)
[![Platforms](https://img.shields.io/badge/works_with-Antigravity%20%C2%B7%20Claude%20Code%20%C2%B7%20Codex-6E40C9?style=flat-square)](#quick-install-and-deployment)
[![Zero Deps](https://img.shields.io/badge/external_deps-zero-57606A?style=flat-square)](#core-pillars)
[![GitHub Stars](https://img.shields.io/github/stars/fabioLiang/ship-flow?style=social)](https://github.com/fabioLiang/ship-flow)

**A self-contained, cross-platform AI development workflow skill that takes any project from zero (or halfway) to clean, verified, gallery-grade release.**

[Quick Install & Deploy](#quick-install-and-deployment) · [How It Works](#how-it-works) · [Core Pillars](#core-pillars) · [Dashboard & Commands](#dashboard-and-commands) · [Updates](#update-check-and-safe-pull) · [Recent Updates](#recent-updates) · **English** | [简体中文](./README.zh-CN.md)

</div>

---

## Quick Install and Deployment

`ship-flow` ships as a **zero-dependency, self-contained Agent Skill** (`SKILL.md` + `references/` + `scripts/` + `assets/`).

### 1. Claude Code Plugin (Recommended for Claude Code)

Run inside Claude Code:

```text
/plugin marketplace add fabioLiang/ship-flow
/plugin install ship-flow@ship-flow
```

Invoke it by asking for `ship-flow` or with `/ship-flow:ship-flow`. Updates go through the plugin system, and the bundled `check-update.sh` turns itself off:

```bash
claude plugin marketplace update ship-flow
claude plugin update ship-flow@ship-flow   # then restart Claude Code
```

Auto-update is off by default for third-party marketplaces; enable it under `/plugin` → **Marketplaces**. If you previously cloned into `~/.claude/skills/ship-flow`, remove that folder first so the skill is not listed twice (your `my-changes.md` lives elsewhere and is kept).

### 2. Global Install via Git Clone (all platforms)

```bash
# Antigravity (local config; Cloud/App users can also import via Skills / save_skill once)
git clone https://github.com/fabioLiang/ship-flow.git ~/.gemini/config/skills/ship-flow

# Claude Code (alternative to the plugin; keeps the check-update.sh updater)
git clone https://github.com/fabioLiang/ship-flow.git ~/.claude/skills/ship-flow

# Codex / Agent Skills CLI (recommended: avoids touching ~/.codex auth/config; verified on codex-cli 0.177.4; ~/.codex/skills/ship-flow remains supported as an alternative)
git clone https://github.com/fabioLiang/ship-flow.git ~/.agents/skills/ship-flow
```

### 3. Deploy into a Specific Project (New Repo or Halfway / Existing Repo)

Run from the **target project root** (strips nested `.git` so it never conflicts with your repository):

```bash
# Antigravity / Codex (.agents/skills/)
mkdir -p .agents/skills && git clone --depth 1 https://github.com/fabioLiang/ship-flow.git .agents/skills/ship-flow && rm -rf .agents/skills/ship-flow/.git

# Claude Code (.claude/skills/)
mkdir -p .claude/skills && git clone --depth 1 https://github.com/fabioLiang/ship-flow.git .claude/skills/ship-flow && rm -rf .claude/skills/ship-flow/.git
```

### 4. Activate in Chat (0→1 vs. Halfway Project)

- **Brand-new project (0→1)**: `Use ship-flow to build <your idea> from scratch`
- **Halfway / existing project**: `Use ship-flow to adopt this existing repo` *(runs the non-destructive 5-step brownfield onboarding in `references/adopt-existing.md` without rewriting business code)*

---

## How It Works

```mermaid
flowchart LR
    Start["Cold Start\nguided vs concise"] --> Grill["1. Grill\nClarify boundaries\n(skip known answers)"]
    Grill --> Reuse["Reuse-First Scan\nGitHub & registries\n(5-point anti-AI-slop)"]
    Reuse --> Plan["2. Plan\nDecisions, mandates\n& Hard Gates"]
    Plan --> Goal["3. Goal & Mode\ngate/Agile vs waterfall"]
    Goal --> Waves["4. Parallel Waves\nContract freeze +\ndisjoint Mandates"]
    Waves --> QA["5. Verify & QA\nRead-only gates +\nprivacy & browser QA"]
    QA --> Ship["6. Ship\nPR / CI / Deploy\n& optional Tauri v2"]
```

### Adaptive Onboarding & Dual Modes (No Slash Commands Required)

| Dimension | Option A (Default) | Option B |
| :--- | :--- | :--- |
| **Onboarding Style** | **`guided` (Newcomer)**: 4-step plain-language checklist + step-by-step prompts | **`concise` (Veteran)**: zero fluff, only asks real gaps, minimum tokens |
| **Execution Mode** | **`gate` / Agile**: stops at a **Draft PR** after green CI so you approve every merge | **`waterfall`**: runs autonomously **only** when given keyword + explicit endpoint; auto-resets to `gate` |

> **Hard Safety Guardrails** — Even in `waterfall` mode, `force-push`, history rewrites, deleting unmerged branches, GPL/AGPL/LGPL deps, credential rotation, paid/external auth, and global rule changes **always downgrade back to `gate`**.

### Super-Agent Architecture (Control / Execution Separation)

`ship-flow` directly encodes a two-plane multi-agent architecture (full playbook in [`references/agent-roles.md`](./references/agent-roles.md)):

- **Control Plane (`Coordinator` — main session)**: sole user entry point; handles `Grill → Plan → Goal`, Message Router (consult / status / scope change / new task), contract freeze, wave dispatch, and dashboard updates — **never** directly edits business code/docs or runs heavy builds.
- **Execution Plane (Disjoint-Mandate Subagents)**: parallel specialized workers with non-overlapping directory scopes (`quick-worker`, `docs-worker`, `tooling-worker`, `core-worker`, `assets-data-worker`, `pipeline-worker`, `ui-worker`, `desktop-worker`, read-only `verifier-worker`, `browser`, `release-pr-worker`), with graceful sequential fallback when a host CLI lacks subagents.

---

## Core Pillars

| Pillar | What It Enforces |
| :--- | :--- |
| **🧭 Built-in `Grill → Plan → Goal`** | Works identically on Antigravity, Claude Code, and Codex — zero reliance on platform-only slash commands. |
| **♻️ Dual-Level Reuse & Anti-AI-Slop** | Scans GitHub and major package/release platforms before coding; maximizes vetted package & engine reuse while filtering out overnight zero-user AI-slop wrappers. |
| **🧩 Control / Execution Separation** | Main session plans, routes, and verifies — workers execute inside strictly disjoint directory Mandates for zero write conflicts. |
| **🩹 Brownfield 5-Step Adoption** | Drop `ship-flow` into a halfway project without rewriting business code: audit → safety-net gates → additive skeleton → first small PR → retire conflicting rules. |
| **🔒 Privacy, README & Craft Pass** | Scans paths, `.env*`, tokens, emails, git authors, and media EXIF/GPS; pairs gallery-grade bilingual README baselines with an optional Visual Craft Pass. |
| **🚀 Full Git Governance & Desktop** | `noreply` emails, Conventional Commits, `git revert` PR rollbacks, Beta → Stable releases, optional Tauri v2 packaging & weekly read-only Cron pulse. |

---

## Dashboard and Commands

`assets/dashboard.template.html` renders a **dual-view, theme-aware interactive snapshot dashboard** updated automatically at key transitions (and whenever you say `看看板` / `show dashboard`):

1. **`📊 运行总览` (Overview)** — workflow stage stepper (`Grill → Plan → Goal → Build → QA → Release`), dynamic `activeNode` topology, `running / done / total` subagent counters, refresh trigger reason, Hard Gate status cards, filterable Mandate roster, and milestone progress bar.
2. **`⌘ 指令速查` (Command Center)** — displays **all `ship-flow` native commands** up front with `Recommended` tags and one-click copy buttons; tucks **optional platform-native commands** (`Antigravity`, `Claude Code`, `Codex`) inside a **default-collapsed** section underneath so the interface stays uncluttered.

*(Honest note: the dashboard is a single-file milestone snapshot overwritten at key transitions; use your host tool's native task/subagent view for second-by-second live state.)*

---

## Update Check and Safe Pull

`scripts/check-update.sh` checks `fabioLiang/ship-flow` GitHub Releases **at most once every 7 days**, stays silent offline, and **never overwrites files without your approval**:

```bash
bash <skill_dir>/scripts/check-update.sh           # Quiet 7-day check (respects skipped versions)
bash <skill_dir>/scripts/check-update.sh --force   # Check right now
bash <skill_dir>/scripts/check-update.sh --skip 1.1.0  # Ignore a specific release
bash <skill_dir>/scripts/check-update.sh --apply <skill_dir>  # Pull, verify SKILL.md, back up outside skills/ (${XDG_CACHE_HOME:-~/.cache}/ship-flow/backups/<version>/) & swap (rollback on failure)
```

*Claude Code plugin installs*: this script is disabled automatically; use the plugin update commands [above](#1-claude-code-plugin-recommended-for-claude-code) instead.

Set `SHIP_FLOW_NO_UPDATE_CHECK=1` to disable checks completely, or `SHIP_FLOW_REPO=<owner>/<repo>` to point at your own fork.

**Why two-layer updates matter**: `--apply` upgrades core trunk files and license notices while preserving your external user layer (`${XDG_CONFIG_HOME:-~/.config}/ship-flow/my-changes.md`, see [`references/personalization.md`](./references/personalization.md)), flagging only customized sections whose upstream text changed and hard-rejecting any rule that weakens safety guardrails.

**Upgrading from `v1.0.0` / `v1.1.0`?**: Manually delete any leftover `skills/ship-flow.bak-*` folders — they contain a full `SKILL.md`, so Claude Code and Codex can detect them as duplicate (and older) skills. `--apply` warns if found and never auto-deletes them.

---

## Recent Updates

### v1.3.0 (Latest)
- **Release Date**: `2026-12-28`
- **What's New**:
  - **Installable Claude Code Plugin** (`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`): `/plugin marketplace add fabioLiang/ship-flow` + `/plugin install ship-flow@ship-flow`. No existing files moved; git-clone installs keep working.
  - **Updater Off in Plugin Installs** (`scripts/check-update.sh`, `SKILL.md`): the plugin system owns updates there, and CI now fails if version numbers drift apart.

### v1.2.0
- **Release Date**: `2026-12-25`
- **What's New**:
  - **Competitor Research Funnel & Safe Evaluation** (`references/competitor-research.md`, `references/reuse-and-screening.md`): adds 3 sizing tiers (avoiding overkill on small tools), a 9-step funnel with Coordinator source verification, 4-mode component-level adoption (requiring standalone trial runs before direct code copy), and 7 safety redlines for trying third-party software (source audit, config hash fingerprints, isolated data/keys, process cleanup, immediate stop-on-breach).
  - **Structured 6-Part `Grill` & Brief Template** (`references/grill.md`, `assets/brief.template.md`, `SKILL.md`, `assets/tickets.template.md`): fixes each single `Grill` question into a 6-part evidence-backed structure (`concise` compresses competitor notes to 1–3 lines; personal preferences skip competitors), tracks agenda/provenance/spikes in `docs/brief.md` with detour progress recaps, and adds "why choose us" + measurable acceptance bars while keeping `SKILL.md` lean.

### v1.1.2
- **Release Date**: `2026-12-24`
- **Fixed**:
  - **Cross-Platform Python 3 Detection & JSON Fallback** (`scripts/check-update.sh`): on Windows 11 Git Bash and minimal shells where `jq`/`python3` are absent (or `python3` is a Microsoft Store alias stub), `detect_python3()` probes `python3` → `python` → `py -3` with UTF-8 env settings and `sys.argv` paths (fixing silent update failures and skipped two-layer diffs), backed by a pure `grep`/`sed` fallback for `tag_name` and `html_url` when neither `jq` nor Python 3 is installed.
  - **Explicit `--force` Errors & CI Tests**: `--force` now prints the parse-failure reason and exits non-zero on invalid/empty release JSON (default 7-day checks stay silent), with CI regression tests covering `python`-only (failing `python3` stub), `py -3`, no-`jq`/no-Python fallback, and parse-error reporting.

### v1.1.1
- **Release Date**: `2026-12-24`
- **Fixed**:
  - **External Update Backups** (`scripts/check-update.sh`): moves backups outside `skills/` to `${XDG_CACHE_HOME:-~/.cache}/ship-flow/backups/<version>/` (overridable via `SHIP_FLOW_BACKUP_DIR`) with path guardrails and rollback, because sibling `skills/ship-flow.bak-*` folders contain a full `SKILL.md` and get discovered by Claude Code / Codex as duplicate older skills lacking Coordinator-only guards.
  - **Legacy Cleanup Notice, Version Parsing & CI**: `--apply` warns (never auto-deletes) when leftover `skills/ship-flow.bak-*` folders remain, `OLD_VERSION` parsing supports `# ship-flow vX.Y.Z` headers, and CI asserts only one `SKILL.md` exists under `skills/` after upgrade and rollback.

### v1.1.0
- **Release Date**: `2026-12-24`
- **What's New**:
  - **Wave 4 Diff Code Review** (`references/code-review.md`): read-only `verifier-worker` reviews `git diff main...HEAD` after Hard Gates (security, correctness, performance, maintainability) because green builds/tests alone miss semantic bugs; Coordinator is prohibited from reviewing directly.
  - **Structured 4-Step Stop-Loss Debugging** (`references/debug.md`): Mandate Worker runs Reproduce → Isolate → Diagnose → Fix & Prevention on 2-attempt stop-loss (honest `未定位` when unproven, prevention guard added to `scripts/verify-gates.sh`), reviewed read-only by `verifier-worker`.
  - **Testing Strategy in Step 3 `Plan`** (`references/testing-strategy.md`): adds `测试要点` / `Test Points` before `Hard Gate` in ticket tables so acceptance coverage is agreed upfront and Workers cannot delete, skip, or weaken planned tests.
  - **Two-Layer Personalization & Apache-2.0 Compliance** (`references/personalization.md`, `LICENSES/Apache-2.0.txt`, `THIRD_PARTY_NOTICES.md`): separates core trunk from external `my-changes.md` with non-relaxable safety guardrails, updater conflict checks + CI tests, and full Apache-2.0 notices for the 3 adapted checklists.
  - **Coordinator-Only Guard, Lean Routing & Codex Path** (`SKILL.md`, `references/agent-roles.md`, `assets/COORDINATOR.template.md`): trims `description` triggers, adds early-exit & dispatch isolation clauses, splits Coordinator-only orchestration out of `AGENTS.template.md` into `docs/COORDINATOR.md` (so auto-injected workers stop wasting tokens or impersonating the Coordinator), and recommends `~/.agents/skills/ship-flow` for Codex.

### v1.0.0
- **Release Date**: `2026-12-20`
- **What's New**:
  - **Initial Public Release**: standalone 19-file cross-platform skill (`SKILL.md`, `CHANGELOG.md`, 6 on-demand `references/`, 4 `scripts/`, 7 `assets/`).
  - **Adaptive Onboarding & Built-in `Grill → Plan → Goal`**: supports both `guided` (newcomer) and `concise` (veteran) entry with zero slash-command dependency.
  - **Dual-Level Reuse-First & 5-Point Anti-AI-Slop Gate**: maximizes vetted reuse across GitHub and mainstream registries/release platforms.
  - **Brownfield Adoption, Dual Modes & Full Git Governance**: 5-step halfway-repo adoption, persisted `gate`/`waterfall` state machine, `.env*` + optional EXIF privacy scan, Tauri v2 & Cron pulse modules.
  - **Dual-View Dashboard & 4-Mode Safe Updater**: interactive Overview + Command Center (with collapsed Antigravity / Claude Code / Codex hints) and `check-update.sh` (`check`, `--force`, `--skip`, `--apply`).

---

<details>
<summary><strong>📦 Technical Appendix — Complete Package Structure (31 Skill Files + Repo Files)</strong></summary>

<br />

```text
ship-flow/
├── .claude-plugin/                       # Claude Code plugin.json & marketplace.json
├── SKILL.md                              # Master router, core ironclad rules, dual modes & built-in Grill→Plan→Goal
├── CHANGELOG.md                          # Semantic version release notes
├── THIRD_PARTY_NOTICES.md                # Apache-2.0 attribution, modification & non-endorsement notices
├── LICENSES/Apache-2.0.txt               # Full Apache License 2.0 text for adapted engineering checklists
├── references/                           # On-demand modular playbooks (token-efficient)
│   ├── competitor-research.md            # Tiered 9-step competitor funnel, 4-mode adoption & 7 eval safety redlines
│   ├── grill.md                          # Fixed 6-part Grill question format, concise mode & process management
│   ├── reuse-and-screening.md            # Dual-level reuse scan, 4-mode adoption & 5-point anti-AI-slop gate
│   ├── adopt-existing.md                 # 5-step non-destructive brownfield adoption
│   ├── agent-roles.md                    # Control/Execution separation, mandates, waves & pitfalls
│   ├── ticket-and-gates.md               # 0→1 vertical slice, Recoverable State, Hard Gates, review & stop-loss
│   ├── testing-strategy.md               # Step 3 Plan testing pyramid, module matrix & ticket test points (Apache-2.0 adapted)
│   ├── code-review.md                    # Wave 4 read-only verifier-worker 4D diff review (Apache-2.0 adapted)
│   ├── debug.md                          # Stop-loss 4-step debugging & 4-section report (Apache-2.0 adapted)
│   ├── personalization.md                # Two-layer user tweaks, guardrails, reminders & conflict merging
│   ├── readme-and-privacy.md             # Privacy/EXIF/license audit, README spec & Visual Craft Pass
│   └── release-and-pulse.md              # Git/GitHub governance, Tauri v2 desktop & weekly Cron pulse
├── scripts/
│   ├── check-update.sh                   # 7-day quiet update check, --force, --skip & safe --apply
│   ├── verify-gates.template.sh          # Multi-stack Hard Gates template (Node/Python/Rust/Go)
│   ├── privacy-scan.template.sh          # Paths, .env*, secrets, emails, git authors & optional EXIF scan
│   └── gh-pulse.template.sh              # Read-only GitHub + competitor pulse template
├── assets/
│   ├── AGENTS.template.md                # Ready-to-copy concise AGENTS.md template (all roles)
│   ├── COORDINATOR.template.md           # Coordinator-only orchestration rules (copied to docs/COORDINATOR.md; workers skip)
│   ├── brief.template.md                 # Product brief, Grill agenda, decision provenance & pre-Plan spike log
│   ├── tickets.template.md               # Recoverable Project State (with Execution Mode) + tickets
│   ├── dashboard.template.html           # Dual-view interactive snapshot dashboard & Command Center
│   └── github/                           # Stack-agnostic ci.template.yml, PR & Issue templates
├── docs/assets/hero-{dark,light}.svg     # Dual-theme repository hero banners
├── .github/workflows/ci.yml              # Self-validation CI (bash, YAML, SVG XML, privacy scan)
├── README.md & README.zh-CN.md           # Mirrored bilingual documentation
└── LICENSE                               # MIT License
```

</details>

---

## Acknowledgments

Conceptual inspiration for brainstorming, spec-driven planning, and engineering review checklists is gratefully credited to these open-source **MIT** projects: [obra/superpowers](https://github.com/obra/superpowers), [github/spec-kit](https://github.com/github/spec-kit), [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills), and [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec). The core `ship-flow` workflow is independently authored; three engineering checklists (`references/code-review.md`, `references/debug.md`, and `references/testing-strategy.md`) are adapted to `ship-flow` structure from [anthropics/knowledge-work-plugins](https://github.com/anthropics/knowledge-work-plugins) (`engineering` plugin `v1.2.1`, **Apache-2.0**, Original Author: Anthropic) — see [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md). No endorsement by Anthropic is implied.

## License

Core workflow: [MIT](./LICENSE) © 2026 fabioLiang. Three adapted checklists (`code-review.md`, `debug.md`, `testing-strategy.md`): [Apache-2.0](./LICENSES/Apache-2.0.txt) (see [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md)).

---

<div align="center">

### Support `ship-flow` ⭐

If **ship-flow** helps you ship cleaner projects with fewer AI headaches, please give it a **⭐ Star** on GitHub!

[![GitHub Stars](https://img.shields.io/github/stars/fabioLiang/ship-flow?style=social)](https://github.com/fabioLiang/ship-flow)

</div>
