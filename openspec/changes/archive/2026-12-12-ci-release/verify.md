# Verification Report

**Change**: `ci-release`
**Verified at**: `2026-12-11 15:46`
**Iteration**: `1`
**Verifier**: parent session (inline checks, fresh commands in the worktree)

---

## 1. Structural Validation (`openspec validate ci-release`)

- [x] The command passes for this change

```text
Change 'ci-release' is valid
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked, or each open box has a recorded reason (11 of 13 ticked; `openspec instructions apply` reports total 13, complete 11)

| Open task | Reason | Blocks archive? |
|---|---|---|
| 5.2 Open the PR, confirm `ci-ok` is green, mark it required | Needs a GitHub PR and repository settings; cannot run from the worktree. Done at finalize. | Yes: record result here before archive |
| 5.3 Push an `-rc` tag, confirm the pre-release, launch on a clean Mac | Needs GitHub Actions and a clean Mac. Manual, per the issue's acceptance. | Yes: record result here before archive |

---

## 3. Requirement Evidence

- [x] ADDED: implementation evidence (file / line); REMOVED and RENAMED: not applicable (no such operations)

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| Pull request CI | ADDED | Pass (static) | `.github/workflows/ci.yml` triggers, paths filter at `changes`, `swift build/test -Xswiftc -warnings-as-errors` at lines 56-58, `cancel-in-progress` line 10 |
| Aggregate required check | ADDED | Pass (static) | `ci-ok` with `if: always()` at ci.yml:86-89, fails on `failure`/`cancelled` |
| Workflow and script lint | ADDED | Pass | jobs `lint-workflows` and `scripts` in ci.yml; local `actionlint` and `shellcheck` exit 0 |
| Release preflight | ADDED | Pass | release.yml:5 (tags only, no `workflow_dispatch`), :15-30 preflight; `scripts/check-release-tag.sh:19-26` |
| Release artifacts | ADDED | Pass | `build-app.sh` call and checks at release.yml:45-50, packaging in `scripts/package-release.sh:37-50`; real build produced universal signed app and 4 assets that verify |
| Publish and pre-release | ADDED | Not verified (workflow not run) | release.yml:82 (`contents: write` only in publish), :112-125 create draft, upload, publish, `--prerelease` flag; needs the rc run (task 5.3) |
| Idempotent release re-run | ADDED | Not verified (workflow not run) | release.yml:112-119 releases API lookup (includes drafts), `--clobber`; needs rc re-run and a hand-made draft |
| First-launch documentation | ADDED | Pass | `.github/release-notes.md:13`, `README.md:79` (xattr), checksum verification in both |
| Notarization hook | ADDED | Pass | release.yml:58-64 inert step; `grep APPLE_` shows a comment only; no `secrets.` reference in either workflow |
| Release procedure and Homebrew cask snippet | ADDED | Pass | `docs/releasing.md`, `README.md:91` (cask) |

---

## 4. Scenario Coverage

- [x] The project test command was run fresh in this step
- [ ] Every scenario maps to a test that ran: scenarios needing GitHub Actions are **Not verified** (no run possible from the worktree)

**Test commands** (fresh, in the worktree): `swift build -Xswiftc -warnings-as-errors` exit 0; `swift test -Xswiftc -warnings-as-errors` → 407 tests passed; `bash scripts/test-release-scripts.sh` → 10 passed, 0 failed; `shellcheck scripts/*.sh` exit 0; `actionlint` exit 0.

| Scenario | Test | Status |
|---|---|---|
| Valid tag, Version mismatch, Malformed tag | `test-release-scripts.sh` tag cases | Pass |
| Asset names, Checksum matches, Dmg content | `test-release-scripts.sh` `case_package` | Pass |
| Built app is universal and signed | local `build-app.sh 0.1.0-rc.1 1`: archs `x86_64 arm64`, `codesign --verify` OK; CI step in release.yml | Pass locally, CI not run |
| Workflows lint clean | `actionlint` | Pass |
| Release script tests run in CI | `scripts` job in ci.yml | Not verified (CI not run) |
| Code change runs build and tests; Warning fails the build; Docs-only change skips the macOS job; Superseded run is cancelled; All jobs pass; A job fails | PR run on GitHub | Not verified (task 5.2) |
| Failing tests | `needs: preflight` gating | Not verified (needs run) |
| Release candidate; Stable tag; Release never shown incomplete; Re-run after success; Draft is found by the lookup; Re-run after a failed publish | rc tag run, re-run, hand-made draft | Not verified (task 5.3) |
| Release notes carry the step; README carries the step | file check (release-notes.md, README.md) | Pass |
| Hook is inert | grep, step condition never true | Pass |
| Procedure documented; Cask snippet present | file check | Pass |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations in apply.md, match the code

Compared: `check-release-tag.sh` and `package-release.sh` match their Contracts (arguments, outputs, asset names); `ci.yml` job ids `changes`, `build-test`, `lint-workflows`, `scripts`, `ci-ok` match; `release.yml` jobs `preflight` (outputs `version`, `prerelease`), `build` (artifact `release-assets`), `publish` match. Deviations recorded in apply.md (hook condition, `sha256sum`, paths-filter permission and concurrency group, `--title`) are reflected in the files and in design.md and plan.md.

**Drift warnings** (non-blocking):

- `gh release create --generate-notes` with `--notes-file`, and `gh release upload/edit <tag>` on a draft, are assumptions that only a real run confirms (also listed as a design risk).
- If the notarization hook is enabled later, move the "Verify signature" step after it.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty before this receipt)

**Commit range**: `85835c0..b7c67c8` (9 commits; scripts have mode 100755)

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting: the code, scripts, docs and workflow lint are verified fresh; every scenario that needs GitHub Actions (PR run, rc tag, re-run, draft path, clean-Mac launch) is **Not verified** and is covered by open tasks 5.2 and 5.3. Record those results in this file, as the issue requires, before archive.

**Next step**:

Run `/opsx-continue` in the worktree to create `finalize`; open the PR, then complete 5.2 and 5.3 and append the results here.

---

## Manual results (task 5.2, PR run)

**PR**: https://github.com/ttdua/cornix-ghost/pull/23 — run: https://github.com/ttdua/cornix-ghost/actions/runs/48753250189

- First run failed (`ci-ok` red, correctly): `Build and test` hit two compile errors that already existed on `main` and only show on the `macos-latest` runner (Swift 6.3.3, macOS 26) with warnings as errors:
  - `Sources/CornixGhost/VialProtocol.swift` (`parseUnlockStatus`): "unable to type-check this expression in reasonable time". Fixed by splitting the closure, behaviour unchanged.
  - `Tests/CornixGhostTests/GhostModelLiveTests.swift` lines 181 and 194: `try? #require(...)` reported as redundant. Fixed by dropping the macro.
- Final run: `Build and test` pass (42 s), `Detect changes`, `Lint workflows`, `Lint and test scripts` pass, `ci-ok` pass. Local: 449 tests pass with `-warnings-as-errors` after merging `main`.
- Scenarios now confirmed on GitHub: code change runs build and tests, warning fails the build (the real compile errors failed the job), a job fails → `ci-ok` fails, all jobs pass → `ci-ok` passes, workflows lint clean, release script tests run in CI.
- Still open: docs-only skip check, superseded-run cancel, `ci-ok` as required check (needs repo settings), and all of 5.3.

- Run 48755392800: `Build and test` was never picked up (GitHub hosted macOS arm64 capacity) and ended `cancelled`, with job result `abandoned`. The old `ci-ok` only matched `failure|cancelled` and passed. Fixed in `ci.yml` with an allow-list (`success` or `skipped` only); spec requirement and scenario "A job is abandoned" added.
- Next failure on the runner: `ExchangeGateTests.lateVialReplyQuarantined` (timing race, passes locally; filed as #27). Quarantine window widened in the test (60 ms → 250 ms timeout), production code unchanged.
- Latest PR run: `Build and test` pass (2m28s), `ci-ok` pass.

## Manual results (task 5.3, superseded by the v0.1.0 release)

- No `-rc` tag was cut. The first real release took its place: tag `v0.1.0` on `d890a83` (`ci-ok` green), run https://github.com/ttdua/cornix-ghost/actions/runs/48969703694. Preflight, build and publish passed; the release was published, not a pre-release, with the four expected assets.
- That release built the universal app. The user asked for arm64-only artifacts; change `arm64-only-release` replaces the build and asset names, then `v0.1.0` is deleted and tagged again.
- Not verified: draft-recovery path, pre-release path, launch on a clean Mac. `ci-ok` is not a required check yet (branch `main` has no protection).
