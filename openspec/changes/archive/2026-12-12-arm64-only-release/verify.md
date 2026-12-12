# Verification Report

**Change**: `arm64-only-release`
**Verified at**: `2026-12-12 19:05`
**Iteration**: `1`
**Verifier**: parent session (swift build/test, spot checks) + `superspec.verifier` (independent evidence, read-only)

---

## 1. Structural Validation (`openspec validate arm64-only-release --strict`)

**Result**: Pass. cwd worktree, exit 0, "Change 'arm64-only-release' is valid".

---

## 2. Task Completion (`tasks.md`)

- 1.1–1.5 ticked (5 of 8).
- 2.1–2.3 open with recorded reason: operational steps (PR, squash merge, delete and republish `v0.1.0`) that run after finalize, as `apply.md` records.

**Result**: Pass (open boxes have a recorded reason).

---

## 3. Requirement Evidence

| Requirement | Evidence | Result |
|---|---|---|
| ci-release / Release artifacts (MODIFIED) | `scripts/build-app.sh:13-15` single `arm64-apple-macosx` build, no `lipo -create`; `scripts/package-release.sh:30` `BASE="cornix-ghost-$TAG-macos-arm64"`; `.github/workflows/release.yml:47` exact `arm64` check; `release.yml:98-101` asset set | Pass |
| ci-release / First-launch documentation (MODIFIED) | `README.md:93` and `.github/release-notes.md:3` "The build runs on Apple silicon Macs only."; Gatekeeper steps and checksum verification unchanged | Pass |
| overlay-app-shell / Build and tests (MODIFIED) | `scripts/build-app.sh` arm64 build, ad-hoc `codesign --force --sign -` | Pass |

---

## 4. Scenario Coverage

**Test command**: `swift test` (cwd worktree, fresh run)
**Result**: 610 tests passed, 0 failed. `swift build`: 0 warnings.

Other fresh commands (verifier, cwd worktree):
- `bash scripts/test-release-scripts.sh`: exit 0, 10 passed, 0 failed
- `./scripts/build-app.sh 0.1.0 1`: exit 0, "Built build/Cornix Ghost.app (0.1.0, arm64)"; `lipo -archs` → `arm64`; `codesign --verify --deep --strict` exit 0
- `actionlint .github/workflows/*.yml`: exit 0; `shellcheck scripts/*.sh`: exit 0

| Scenario | Covered by | Result |
|---|---|---|
| Asset names | `test-release-scripts.sh` case_package (`-macos-arm64`) | Pass |
| Checksum matches | case_package `shasum -c` | Pass |
| Built app is universal and signed (body: exactly arm64) | build-app.sh + `lipo -archs` + `codesign --verify` | Pass |
| Other architecture fails the release | inspection of `release.yml:47` (exact string match) | Pass by inspection; no automated test |
| Dmg content | case_package dmg check | Pass |
| Release notes carry the step | inspection `.github/release-notes.md` | Pass |
| README carries the step | inspection `README.md` | Pass |
| Apple silicon only is stated | `README.md:93`, `release-notes.md:3` | Pass |
| Clean build | `swift build`, 0 warnings | Pass |
| Tests | `swift test`, 610 passed | Pass |
| App build is arm64 | `lipo -archs` → `arm64` | Pass |

---

## 5. Design and Contract Coherence (warning only)

- design.md: "No design needed"; brainstorm decisions (arm64 only, `-macos-arm64`, overwrite `v0.1.0`) match the code.
- Contract "Release asset names": matches `package-release.sh:30`, `release.yml:98-101`.
- Contract "`build/Cornix Ghost.app` binary architectures": matches, `lipo -archs` → `arm64`.
- apply.md Contract deviations: none.

**Drift warnings** (non-blocking): none.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty; `build/`, `.build/` are gitignored)

**Commit range**: `0d44cf3..f6b1b31`

---

## Issues

**CRITICAL**: none.

**WARNING**
- Scenario "Other architecture fails the release" is verified only by reading `release.yml:47`. Recommendation: accept; the first real release run exercises the check with an arm64 binary, and a universal binary cannot equal the string `arm64`.

**SUGGESTION**
- Scenario name "Built app is universal and signed" contradicts its arm64 body. `openspec validate --strict` rejects a MODIFIED block that drops a baseline scenario name, so the name stays. Recommendation: rename it in a later change with a RENAMED-style scenario edit if the tooling allows, or leave as is.

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: no CRITICAL issues, fresh tests green; one inspection-only scenario.

**Next step**:

Run `/opsx-continue` in the worktree to create `finalize`, then `/opsx-archive`; Task 2 (PR, merge, republish `v0.1.0`) follows.
