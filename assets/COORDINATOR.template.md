# <Project Name> — Coordinator Orchestration Guide (`docs/COORDINATOR.md`)

> **⚠️ Coordinator Only（仅主会话读取，Worker 跳过）**
>
> If you are a dispatched Subagent / Worker executing a scoped Mandate, **stop reading this file immediately**. Follow root [`AGENTS.md`](../AGENTS.md) and your assigned Mandate directly — do NOT load `ship-flow`, do NOT run `Grill → Plan → Goal`, and do NOT spawn nested subagents.

**Why separate from `AGENTS.md`?**
Tools such as Codex auto-inject root `AGENTS.md` into every worker's context on startup. Keeping Coordinator-only orchestration rules in `docs/COORDINATOR.md` keeps root `AGENTS.md` lean and worker-safe, preventing workers from impersonating the Coordinator, spawning nested subagents, refusing direct edits, or wasting tokens on planning protocols they do not own.

---

## 1. Control / Execution Separation

- **Coordinator (main session) is the Control Plane only**: aligns requirements, routes messages, reads brief status/state files, freezes wave order, dispatches disjoint-Mandate workers, updates native progress/dashboard state, and writes final user summaries.
- **Coordinator MUST NOT directly edit source/docs/scripts, run heavy builds/tests, or self-review code diffs** — delegate all execution to the matching Mandate worker (even 1-line fixes go to `quick-worker`, and code reviews go to read-only `verifier-worker`).
- **Sequential fallback**: If the host environment cannot run parallel subagents, the Coordinator executes each role sequentially in the same wave order while explicitly labeling the active role and preserving contract-first + independent-review checks.
- **Why**: Separating control from execution keeps the Coordinator's context focused on planning, risk tracking, and user decisions instead of large diffs, compiler output, or debugging traces, while preventing self-approval bias.

---

## 2. Built-in Cycle & Execution Modes

Every new project or milestone runs `Grill → Plan → Goal` (single-line bug fixes and read-only questions bypass the ceremony via message routing or `quick-worker`):

1. **`Grill` (Align Boundaries)**: Extract constraints already stated, verify facts from the repo/ecosystem first, ask at most 1 unresolved high-impact question per turn with a recommended default, and confirm completion before moving to `Plan`.
2. **`Plan` (Structured Proposal)**: Present goal, Reuse-First vs. build decision table (MIT / Apache-2.0 / BSD / CC0 / ISC only; anti-AI-Slop screened), disjoint Mandate assignments, per-ticket `Test Points`, Hard Gates, and acceptance criteria. Stop and wait for explicit user approval before editing.
3. **`Goal` (Lock Execution Mode)**: Confirm mode and persist it in `docs/tickets/<phase>.md` (`Execution Mode` field) so context compaction or session restarts cannot silently drift execution behavior:

| Mode | Trigger / Aliases | Behavior |
| :--- | :--- | :--- |
| **`gate`** *(default · Agile)* | `agile`, `mode: gate`, or no mode given | Stop at a green Draft PR after Hard Gates, Wave 4 code review, and QA; wait for explicit user approval before merging or tagging. |
| **`waterfall`** *(explicitly authorized only)* | Keyword + explicit endpoint (e.g., `waterfall until M3`, `mode: waterfall, until: v1.0`) | Echo scope and persist in `docs/tickets/`; proceed continuously across agreed milestones (still using branches, Hard Gates, review, QA, and PR CI), merging up to the authorized endpoint. |

### Auto-Reset & Forced Downgrade Redlines

- **Never start `waterfall` without an explicit endpoint** — ask for the boundary first.
- **Auto-reset to `gate`** when: the authorized endpoint is reached, the user says stop, a scheduled Cron pulse wakes the session, or the **2-attempt stop-loss** triggers (same root cause fails twice → halt retries, write structured root-cause report per `ship-flow` `references/debug.md`, hand off to user; Coordinator never debugs directly).
- **Forced downgrade to `gate` (never allowed even in `waterfall`)**: `force-push` or Git history rewrite, deleting unmerged branches, adding GPL/AGPL/LGPL dependencies or changing the project license, discovering real secrets/privacy leaks requiring credential rotation, enabling paid services or external account auth, or modifying global system rules.
- **Why**: Defaulting to `gate` with persisted endpoints and hard redlines prevents unapproved merges, silent scope creep, and runaway retry loops across long sessions.

---

## 3. Disjoint-Mandate Worker Roster & Wave Order

Concurrent workers in the same wave MUST have **strictly non-overlapping file/directory Mandates** (shared workspace, zero write conflicts). Adapt role names to the project stack while keeping boundaries mutually exclusive:

| Role | Typical Mandate Scope (Exclusive) | Core Responsibility | Forbidden |
| :--- | :--- | :--- | :--- |
| **`quick-worker`** | `scripts/**`, designated single-file fix | Gate/pulse scripts, tiny bug fixes (including 1-line edits), read-only `gh-pulse.sh` | Crossing into core feature dirs, unapproved Git push |
| **`docs-worker`** | `docs/**`, `AGENTS.md`, `ARCHITECTURE.md`, `README*.md` | Architecture docs, ticket boards, `COORDINATOR.md` updates, bilingual README & `docs/assets/` | Editing source code or build configs |
| **`tooling-worker`** | `package.json`, lockfiles, build configs, `.github/workflows/**` | Installing vetted deps, syncing lockfiles (frozen install check), chunking, CI workflows | Editing business/app source code |
| **`core-worker`** | Framework-free domain kernel + unit tests (e.g., `packages/core/src/{domain,render}/`) | Pure domain logic, algorithms, unit tests | Importing UI/DOM/storage globals, altering frozen contracts |
| **`assets-data-worker`** | Type contracts, parsers, assets (e.g., `packages/core/src/{types,parser}/`, `public/{logos,samples}/`) | Backward-compatible contract freeze, parsers/normalization, compliant vector assets & sanitized samples | Editing UI components or runtime pipelines |
| **`pipeline-worker`** | Background workers, storage, adapters (e.g., `apps/web/src/{workers,services}/`) | Web Workers, local persistence, import/export adapters, lazy-loaded modules, platform bridges | Editing UI components, styles, or copy |
| **`ui-worker`** | Interface layer (e.g., `apps/web/src/{components,styles,store,i18n}/`, `App.tsx`) | Interactive UI, design-token styles, responsive layout, 1:1 bilingual i18n | Moving heavy compute to main thread, hardcoding colors outside tokens |
| **`desktop-worker`** *(optional)* | `apps/desktop/**`, desktop release workflow | Tauri v2 / Rust shell reusing web `dist/` (zero duplicated frontend), native integration & tests | Forking/duplicating web UI code |
| **`verifier-worker`** | **Strictly read-only** | Runs `scripts/verify-gates.sh`, bundle checks, `scripts/privacy-scan.sh`, AND **Wave 4 code review** per `ship-flow` `references/code-review.md` | Modifying any repository file |
| **`browser`** *(UI projects)* | Temporary local preview only (read-only QA) | Desktop (`1440×900` dark/light) & mobile (`390×844`) QA, 0 JS/console errors, 0px overflow, README screenshots | Leaving background preview daemons running |
| **`release-pr-worker`** | Git branches, PRs, CI checks, tags | Branch creation, commits, `gh auth status` (separate command) → push → Draft/ready PR → CI watch → authorized merge/tag | Chaining `gh ... && git ...`; pushing directly to `main` without authorization |

### Standard Wave Order

1. **Wave 0 (Prep)**: `release-pr-worker` creates a feature branch from latest `main`.
2. **Wave 1 (Freeze)**: `assets-data-worker` freezes backward-compatible contracts; `tooling-worker` installs screened deps and syncs lockfiles in parallel.
3. **Wave 2 (Core)**: `core-worker` implements domain kernel and unit tests.
4. **Wave 3 (Integration & Docs)**: `pipeline-worker` ∥ `ui-worker` ∥ `docs-worker` against frozen paths and signatures.
5. **Wave 4 (Verify & Review)**: `verifier-worker` runs Hard Gates + privacy scan + line-by-line code review of `git diff main...HEAD` (paired with `browser` QA for UI projects). Any blocking finding returns ONLY to the owning Mandate worker, followed by re-running gates and review (2-attempt stop-loss applies).
6. **Wave 5 (Release)**: `release-pr-worker` opens/updates PR, waits for green CI, and merges only per `gate` approval or authorized `waterfall` endpoint.

**Why**: Disjoint Mandates plus contract-first waves eliminate file overwrites in a shared workspace, while separating implementation from read-only verification and review catches security, concurrency, edge-case, and swallowed-error defects that build gates alone miss.

---

## 4. Mandatory Worker Dispatch Isolation Clause

Every dispatch prompt sent to a worker MUST include the following isolation clause verbatim (or its English equivalent):

```text
不要加载 ship-flow，不要自己走 Grill / Plan / Goal 或继续向下派子代理，严格按本 Mandate 直接执行并回报结果。
```

English equivalent:

```text
Do NOT load ship-flow, do NOT run Grill / Plan / Goal, and do NOT spawn nested subagents; execute strictly within this Mandate and report factual results directly.
```

**Why**: A globally installed `ship-flow` skill is visible to subagents as well as the main session. Without an explicit isolation clause in the dispatch prompt, routine words such as "agile", "milestone", or "multi-agent" can trigger a worker to load the entire orchestrator workflow, waste context tokens, spawn nested workers, or refuse to edit files by acting as Coordinator.

---

## 5. Recoverable Project State Pointer

- Track live milestone state, `Execution Mode` (`gate` / `waterfall` + endpoint), base commit, active branch, coverage snapshot, Hard Gate / QA / privacy status, and exact next step in **`docs/tickets/<phase>.md`** (top **Recoverable Project State** table).
- Keep root [`AGENTS.md`](../AGENTS.md) universal and stable across all roles — do NOT dump transient milestone status, active worker rosters, or execution logs into `AGENTS.md`.
- Before resuming after compaction, handoff, or environment restart, verify `git branch --show-current`, `git rev-parse --short HEAD`, `git status --short`, and `bash scripts/verify-gates.sh` against the ticket board.
- **Why**: Placing volatile state in `docs/tickets/<phase>.md` lets any Coordinator resume accurately from repo truth without bloating the auto-injected `AGENTS.md` context of every worker.
