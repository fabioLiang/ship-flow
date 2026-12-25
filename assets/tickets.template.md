# <Project Name> Milestones M1 – MN Ticket Board

> **Architecture**: [AGENTS.md](../../AGENTS.md) · **Brief**: [brief.md](../brief.md) · **Prior Ledger**: *(link if any)*

---

## Recoverable Project State（可恢复项目现场表）

> Any Coordinator or Worker resuming work MUST verify `git branch --show-current`, `git rev-parse --short HEAD`, `git status --short`, and `bash scripts/verify-gates.sh` before acting.

| Field | Current Verified State |
| :--- | :--- |
| **Project / Release Line** | `<owner>/<repo>` · `<v0.1.0 / M1>` |
| **Execution Mode** | `gate` *(default / Agile; switch to `waterfall (until: <target>, auto-reset: gate)` only with explicit user authorization)* |
| **Base Commit (`main`)** | `<short-sha>` |
| **Active Branch / Phase** | `<branch>` · `<phase status>` |
| **Coverage Snapshot** | `<tests>`, `<bundle size>`, `<i18n keys>`, `<assets>` |
| **Hard Gate Status** | `<pending / X/X PASS>` · QA: `<pending / PASS>` · Privacy: `<pending / 0 hits>` |
| **Safety Boundaries** | Control/Execution separation; Reuse-First (MIT/Apache-2.0/BSD/CC0); no direct push to `main` |
| **Next Step** | `<single unambiguous next action>` |

---

## Milestone 1 (M1): <Theme>

| Ticket | Title | Owner | Mandate Scope | Test Points（测试要点） | Hard Gate | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| T1.1 | Contract freeze & repo scaffold | `tooling-worker` + `assets-data-worker` | Root configs, `packages/core/src/types/` | Schema/type backward-compat check + frozen lockfile install smoke check (zero drift) | `pnpm -r typecheck` | Pending |
| T1.2 | Core domain engine & unit tests | `core-worker` | `packages/core/src/`, `packages/core/tests/` | Parser/core: happy path, empty input, oversized input, invalid encoding, error propagation (unit tests) | `pnpm test` | Pending |
| T1.3 | UI / pipeline integration | `pipeline-worker` + `ui-worker` | `apps/web/src/` (split disjointly) | Pipeline idempotency + key interaction/empty-state UI tests + desktop (`1440×900`) & mobile (`390×844`) 0 error / 0 overflow QA | Web build + browser QA | Pending |
| T1.4 | Privacy audit, README & PR | `docs-worker` + `verifier-worker` + `release-pr-worker` | `docs/**`, `README*.md`, PR | Privacy scan 0 hits (paths/emails/secrets/EXIF) + relative links valid + Wave 4 code review (`0 Blocking`) | `verify-gates.sh` + `privacy-scan.sh` + CI green | Pending |

> **Why `Test Points（测试要点）`**: A command in `Hard Gate` (e.g., `pnpm test`) only proves existing tests passed, not that critical paths and edge cases were covered. Defining concrete test points during Plan prevents shrinking test scope later and aligns acceptance criteria before coding starts. (See `ship-flow` `references/testing-strategy.md`; Workers must not delete/skip/weaken planned tests to turn gates green.)
