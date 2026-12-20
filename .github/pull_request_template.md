## Summary

<!-- Briefly describe what this PR changes and why. -->

Closes #<!-- issue number if applicable -->

## Reuse-First & License Check

- [ ] Checked GitHub and mainstream package/release platforms before hand-rolling new logic
- [ ] All added dependencies are permissive (**MIT / Apache-2.0 / BSD / CC0 / ISC**) — zero GPL/AGPL/LGPL contamination
- [ ] Lockfile synced for your stack (e.g., `pnpm install --frozen-lockfile` / `cargo check --locked` / `poetry check --lock` / `go mod verify`)

## Verification Checklist

- [ ] `bash scripts/verify-gates.sh` passes (typecheck/lint, tests, build, subpath build if applicable)
- [ ] `bash scripts/privacy-scan.sh` passes (no `.env`, local paths, real emails, timezones, secrets, or unstripped EXIF/GPS)
- [ ] UI changes verified on desktop (`1440×900`) and mobile (`390×844`, `0px` horizontal overflow) with `0` console/page errors
- [ ] Docs, ticket ledger (`docs/tickets/`), and bilingual `README` / `i18n` updated if impacted
