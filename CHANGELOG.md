# Changelog — ship-flow

All notable changes to `ship-flow` are documented in this file following Semantic Versioning.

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
