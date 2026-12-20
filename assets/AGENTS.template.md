# <Project Name> — Agent Engineering Guide (`AGENTS.md`)

> Short single-source entry spec for AI agents & contributors. Keep this file concise; link deep details under `docs/`.

---

## 1. Product Positioning & Runtime Pipeline

<1–2 sentences describing what the project does, privacy stance, and target users.>

```text
Input -> Core Logic (framework-free) -> UI / CLI / Platform Adapter -> Output
```

## 2. Repository Layout & Dependency Boundaries

```text
<repo>/
├── .github/workflows/       # CI checks & deploy / release workflows
├── docs/tickets/            # Recoverable Project State & milestone ticket boards
├── scripts/                 # verify-gates.sh, privacy-scan.sh, gh-pulse.sh
├── packages/core/           # Pure framework-free domain kernel + unit tests
└── apps/
    ├── web/                 # Web app / UI consuming @<scope>/core
    └── desktop/             # [Optional] Tauri v2 shell reusing apps/web/dist
```

- Core packages MUST remain free of UI framework, storage, and DOM-global assumptions.

## 3. Core Technical Invariants

- Backward-compatible schema versioning (`schemaVersion: 1 | ...`) with input validation.
- Subpath-safe static asset URLs (`import.meta.env.BASE_URL`, never hardcoded `/assets/...`).
- Heavy optional modules use dynamic `import()` lazy loading; keep initial main bundle `< 500 kB`.

## 4. Reuse-First, Anti-AI-Slop & License Compliance

- **Dual-Level Reuse-First**: Scan GitHub and mainstream package/release platforms before building. Reuse vetted engines/projects and libraries; screen against license purity, real adoption, active maintenance, lean dependencies/tests, and core source review — reject overnight zero-user AI-slop wrappers.
- **Zero Copyleft Contamination**: Only **MIT / Apache-2.0 / BSD / CC0 / ISC** dependencies; preserve inspiration attribution in `README.md`.
- **Privacy**: Zero real emails, local paths, personal timezones, `.env` secrets, or unstripped media EXIF/GPS in tracked files.

## 5. Multi-Agent Working Structure (`ship-flow`)

- **Control / Execution Separation**: Coordinator (main session) NEVER directly edits source/docs or runs heavy builds/tests. Delegate to disjoint-Mandate workers.
- **Built-in Cycle & Modes**: Every milestone runs `Grill → Plan → Goal`. Default `gate` / Agile (stop at Draft PR for approval); `waterfall` only when explicitly authorized with an explicit endpoint (recorded in `docs/tickets/`), auto-resetting to `gate`.
- **Mandates**: `quick-worker` (`scripts/**`), `docs-worker` (`docs/**`, `README*.md`), `tooling-worker` (`package.json`, lockfiles, CI, build configs), `core-worker`, `pipeline-worker`, `ui-worker`, `desktop-worker` (optional), `verifier-worker` (read-only), `release-pr-worker` (branch/PR/CI/merge).

## 6. Hard Gates

```bash
bash scripts/verify-gates.sh
bash scripts/privacy-scan.sh
```
