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
├── docs/
│   ├── COORDINATOR.md       # Coordinator-only orchestration rules (workers skip)
│   └── tickets/             # Recoverable Project State & milestone ticket boards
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

## 5. Worker Execution Rules (All Roles)

- Dispatched workers MUST only modify files inside their assigned Mandate scope, run required Hard Gates, and return factual results directly — **do NOT load `ship-flow`, do NOT run `Grill → Plan → Goal`, and do NOT spawn nested subagents**.
- Coordinator-only orchestration rules (Control/Execution separation, `Grill → Plan → Goal`, `gate`/`waterfall` modes, and worker dispatch) live in [`docs/COORDINATOR.md`](./docs/COORDINATOR.md) — **Coordinator only; Workers skip it**.
- **Why separate**: Tools such as Codex auto-inject root `AGENTS.md` into every worker; moving Coordinator-only orchestration rules into `docs/COORDINATOR.md` prevents role confusion, nested subagent spawning, and wasted context tokens.

## 6. Hard Gates

```bash
bash scripts/verify-gates.sh
bash scripts/privacy-scan.sh
```
