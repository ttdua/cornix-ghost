# arm64-only Release Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Build and release Cornix Ghost for Apple silicon only, then republish `v0.1.0` with arm64 assets.

**Architecture:** `scripts/build-app.sh` builds one arm64 release binary; `scripts/package-release.sh` names the assets `-macos-arm64`; `.github/workflows/release.yml` rejects any architecture other than arm64 and checks the new asset set. Docs follow.

**Tech Stack:** Bash, SwiftPM, GitHub Actions, `gh`.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| Release asset names | modified | `cornix-ghost-<tag>-macos-arm64.zip`, `cornix-ghost-<tag>-macos-arm64.dmg`, and the same with `.sha256` appended (was `-macos-universal`) | yes |
| `build/Cornix Ghost.app` binary architectures | modified | `lipo -archs` prints exactly `arm64` (was `x86_64 arm64`) | yes |

---

## Task 1: arm64-only build and release — implements 1

**Covers:** 1.1, 1.2, 1.3, 1.4, 1.5
**Difficulty:** Easy
**Blocked by:** none

Files: `scripts/test-release-scripts.sh`, `scripts/package-release.sh`, `scripts/build-app.sh`, `.github/workflows/release.yml`, `.github/release-notes.md`, `README.md`, `docs/releasing.md`, `docs/design.md`, `CLAUDE.md`.

- [ ] **Step 1:** In `scripts/test-release-scripts.sh` `case_package`, set `base="cornix-ghost-$tag-macos-arm64"`. Run `bash scripts/test-release-scripts.sh`; expect FAIL (missing assets).
- [ ] **Step 2:** In `scripts/package-release.sh`, set `BASE="cornix-ghost-$TAG-macos-arm64"` and update the header comment. Re-run the script tests; expect PASS.
- [ ] **Step 3:** In `scripts/build-app.sh`, replace the per-arch loop and `lipo -create` with `swift build -c release --triple arm64-apple-macosx` and copy its `--show-bin-path` binary into the bundle; update the header comment. Run `./scripts/build-app.sh 0.1.0 1`; expect `lipo -archs` prints `arm64`; `codesign --verify --deep --strict` passes.
- [ ] **Step 4:** In `release.yml` step "Check architectures": fail unless `archs` equals `arm64` exactly; in "Verify assets" use `-macos-arm64` names. Run `actionlint`; expect clean.
- [ ] **Step 5:** Docs: README install, checksum example, cask URL and build comment; release notes download line and checksum example plus "Apple silicon Macs only"; `docs/releasing.md` "universal" → arm64; `docs/design.md` app identity line; `CLAUDE.md` build comment. `grep -rn universal` over these files (not `openspec/`, whose living specs change only at archive) returns nothing.
- [ ] **Step 6:** `swift build`, `swift test`, `shellcheck scripts/*.sh`; commit.

---

## Task 2: Merge and republish v0.1.0 — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Normal
**Blocked by:** Task 1 (tasks.md group 2 is blocked by 1)

Files: none in the repository; GitHub release and tag `v0.1.0`.

- [ ] **Step 1:** Push the branch, open the PR, wait for `ci-ok`, squash merge.
- [ ] **Step 2:** Re-check `gh api repos/ttdua/cornix-ghost/releases/tags/v0.1.0 --jq '[.assets[].download_count]|add'`; if above 0, stop and ask the user (the overwrite was approved on zero downloads). Then `gh release delete v0.1.0 --yes`; delete remote and local tag `v0.1.0`.
- [ ] **Step 3:** On updated `main`, `git tag -a v0.1.0`, push, `gh run watch` the release run.
- [ ] **Step 4:** `gh release view v0.1.0`: four `-macos-arm64` assets, not draft, not pre-release; download the zip, `shasum -a 256 -c`, `lipo -archs` prints `arm64`.

---

## Scenario → test

- Release artifacts / Asset names → `scripts/test-release-scripts.sh` `case_package` (`-macos-arm64` names); release run asset check
- Release artifacts / Checksum matches → `case_package` `shasum -c`; publish job `sha256sum -c`
- Release artifacts / Built app is universal and signed (now exactly arm64) → Task 1 Step 3 locally; `release.yml` "Check architectures" and "Verify signature"
- Release artifacts / Other architecture fails the release → `release.yml` "Check architectures" exact match (inspected; a universal binary would not equal `arm64`)
- Release artifacts / Dmg content → `case_package` dmg check
- First-launch documentation / Release notes carry the step → inspection of `.github/release-notes.md`
- First-launch documentation / README carries the step → inspection of README
- First-launch documentation / Apple silicon only is stated → inspection of README and release notes
- Build and tests / Clean build → `swift build`
- Build and tests / Tests → `swift test`
- Build and tests / App build is arm64 → Task 1 Step 3 `lipo -archs`
