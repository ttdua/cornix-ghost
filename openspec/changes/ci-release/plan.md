# CI and Release Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Add GitHub Actions CI for pull requests and a tag-triggered release that publishes the ad-hoc-signed universal app (zip, dmg, checksums) to GitHub Releases.

**Architecture:** Release logic lives in two testable shell scripts (`check-release-tag.sh`, `package-release.sh`); the workflows only orchestrate them. `ci.yml` uses a `changes` job plus path-gated jobs and an always-running `ci-ok`. `release.yml` is `preflight` → `build` → `publish`, with the publish job the only one holding `contents: write`.

**Tech Stack:** GitHub Actions, bash, `actionlint`, `shellcheck`, `hdiutil`, `ditto`, `gh`, SwiftPM (existing).

## Global Constraints

- No change to app code, `Package.swift` or dependencies; Swift 5 mode, macOS 14 minimum stay.
- macOS runners only for Swift build/test, build and packaging; everything else on `ubuntu-latest`.
- Workflow `permissions` default `contents: read`; `timeout-minutes` on every job; actions pinned by version tag (`@v4`).
- Asset names: `cornix-ghost-<tag>-macos-universal.{zip,dmg}` plus `.sha256` of each, content `<hash>  <basename>`.
- Tag regex: `^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$` with no leading zero in the numeric parts and no `+` metadata; app version source: `CFBundleShortVersionString` in `Resources/Info.plist`.
- Repository text in English; bash scripts `set -euo pipefail`, shellcheck-clean.

## Review Focus

- Tag `v0.1.0-rc.1` with plist `0.1.0`: base compared, not full string → `check-release-tag.sh` test.
- Tag with `+build` metadata, leading zeros or `v1.0` → rejected → tag script tests.
- App path contains a space (`Cornix Ghost.app`) → quoting in `package-release.sh` → packaging test uses the real name.
- Zip must keep the signature: `ditto` not `zip` → `codesign --verify` on the unzipped app in the packaging test.
- Re-run with a draft-only release → lookup via the releases API, not `gh release view` → covered by the publish step review and by the manual rc re-run in `verify.md`.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `scripts/check-release-tag.sh` | new | `check-release-tag.sh <tag> <app-version>`; exit 0 and print `version=<tag without v>` and `prerelease=<true\|false>` lines on stdout; exit 1 with an `error:` message on stderr otherwise | no |
| `scripts/package-release.sh` | new | `package-release.sh <tag> [app-path=build/Cornix Ghost.app] [out-dir=build/release]`; writes `cornix-ghost-<tag>-macos-universal.{zip,dmg}` and `<asset>.sha256` into `out-dir` | no |
| `scripts/test-release-scripts.sh` | new | no arguments; exit 0 when all cases pass; the packaging case runs only on macOS (`uname` Darwin) with an app present or built from a stub bundle | no |
| `ci.yml` job ids | new | `changes`, `build-test`, `lint-workflows`, `scripts`, `ci-ok` (`ci-ok` is the required check name) | yes |
| `release.yml` job ids and outputs | new | `preflight` (outputs `version`, `prerelease`), `build` (artifact `release-assets`), `publish` | no |
| Release assets | new | `cornix-ghost-<tag>-macos-universal.zip`, `.dmg`, and `.sha256` of each | yes |

---

## Task 1: Release scripts — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

**Files:**
- Create: `scripts/test-release-scripts.sh`, `scripts/check-release-tag.sh`, `scripts/package-release.sh`

**Interfaces:**
- Produces: `check-release-tag.sh` and `package-release.sh` per Contracts.

- [ ] **Step 1:** Write `scripts/test-release-scripts.sh` with a small `expect_ok`/`expect_fail` helper and cases for the tag script: `v0.1.0 0.1.0` ok, prerelease false; `v0.1.0-rc.1 0.1.0` ok, prerelease true, version `0.1.0-rc.1`; `v0.2.0 0.1.0` fail; `v1.0 1.0.0` fail; `0.1.0 0.1.0` fail; `v01.0.0 1.0.0` fail; `v0.1.0+b 0.1.0` fail.
- [ ] **Step 2:** Run `bash scripts/test-release-scripts.sh`; expect FAIL (script missing).
- [ ] **Step 3:** Implement `scripts/check-release-tag.sh <tag> <app-version>` with the regex from Global Constraints (disallow leading zeros in the numeric parts) and base comparison; commit when green: `git commit -m "feat(ci-release): add release tag check"`.
- [ ] **Step 4:** Add a Darwin-only packaging case to the test script: build a stub signed bundle `Cornix Ghost.app` in a temp dir (executable, `Info.plist`, `codesign --force --sign -`), run `package-release.sh v0.0.0-test <app> <out>`, then assert the four asset names exist, `shasum -a 256 -c` passes in `<out>`, the unzipped zip passes `codesign --verify`, and the mounted dmg contains `Cornix Ghost.app` and `Applications`. Run it; expect FAIL.
- [ ] **Step 5:** Implement `scripts/package-release.sh`: `ditto -c -k --keepParent`, dmg via `hdiutil create -volname "Cornix Ghost" -srcfolder <staging> -ov -format UDZO` with a staging dir holding the app and an `Applications` symlink, per-asset `.sha256` written as `(cd out && shasum -a 256 <name> > <name>.sha256)`.
- [ ] **Step 6:** Run `bash scripts/test-release-scripts.sh` and `shellcheck scripts/*.sh` (install via `brew install shellcheck` if absent); expect pass. Commit: `git commit -m "feat(ci-release): add release packaging script"`.

---

## Task 2: Pull request CI — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Normal
**Blocked by:** Task 1

**Files:**
- Create: `.github/workflows/ci.yml`

- [ ] **Step 1:** Write `ci.yml`: `on: pull_request` and `push: branches: [main]`; `concurrency` group `ci-${{ github.event.pull_request.number || github.ref }}` with `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`; `permissions: contents: read`.
- [ ] **Step 2:** Job `changes` (ubuntu, `dorny/paths-filter@v3`, job permissions `contents: read` and `pull-requests: read`) with outputs `code` (`Sources/**`, `Tests/**`, `Package.swift`, `scripts/**`, `Resources/**`, `.github/**`), `workflows` (`.github/**`), `scripts` (`scripts/**`).
- [ ] **Step 3:** Job `build-test` (`macos-latest`, `if code == 'true'`, `timeout-minutes: 30`): checkout, `swift --version`, `swift build -Xswiftc -warnings-as-errors`, `swift test -Xswiftc -warnings-as-errors`.
- [ ] **Step 4:** Job `lint-workflows` (ubuntu, `if workflows == 'true'`): install actionlint with `bash <(curl -sSL https://raw.githubusercontent.com/rhysd/actionlint/v1.7.7/scripts/download-actionlint.bash) 1.7.7` and run it. Job `scripts` (ubuntu, `if scripts == 'true'`): `shellcheck scripts/*.sh` and `bash scripts/test-release-scripts.sh` (the Darwin-only case skips itself).
- [ ] **Step 5:** Job `ci-ok` (ubuntu, `if: always()`, `needs` all four others): fail when any `needs.*.result` is `failure` or `cancelled`. Every job here has `timeout-minutes` (10 for ubuntu jobs, 30 for `build-test`).
- [ ] **Step 6:** Run `actionlint .github/workflows/ci.yml`; expect no output. Commit: `git commit -m "ci: add pull request workflow"`.

---

## Task 3: Release workflow — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Hard
**Blocked by:** Task 1

**Files:**
- Create: `.github/release-notes.md`, `.github/workflows/release.yml`

- [ ] **Step 1:** Write `.github/release-notes.md`: ad-hoc signed, no Developer ID, Gatekeeper first-launch (right-click → Open; or `xattr -dr com.apple.quarantine "/Applications/Cornix Ghost.app"`), checksum verification with `shasum -a 256 -c`.
- [ ] **Step 2:** Write `release.yml`: `on: push: tags: ['v*']` only; `permissions: contents: read`; `concurrency: group: release-${{ github.ref }}`, `cancel-in-progress: false`.
- [ ] **Step 3:** Job `preflight` (macOS, checkout first): read the plist version with `/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist`, run `scripts/check-release-tag.sh "$GITHUB_REF_NAME" "$APP_VERSION" >> "$GITHUB_OUTPUT"`, then `swift test -Xswiftc -warnings-as-errors`; job outputs `version`, `prerelease`.
- [ ] **Step 4:** Job `build` (macOS, `needs: preflight`): `scripts/build-app.sh "$VERSION" "$GITHUB_RUN_NUMBER"`; checks `lipo -archs` contains `arm64` and `x86_64`, `codesign --verify --deep --strict`, built plist version equals `$VERSION`; `scripts/package-release.sh "$GITHUB_REF_NAME"`; upload `build/release/*` as artifact `release-assets` (`retention-days: 7`). Run the packaging check `bash scripts/test-release-scripts.sh` before packaging so the zip, dmg and checksum scenarios are gated on macOS in CI. Add the disabled step `NOTARIZATION HOOK` (`if: github.ref_name == ''`, never true; actionlint rejects a constant `if: false`) with a comment naming `APPLE_DEVELOPER_ID_CERT` and `APPLE_NOTARY_*`; no secret is referenced outside comments.
- [ ] **Step 5:** Job `publish` (ubuntu, `needs: [preflight, build]`, `permissions: contents: write`): download the artifact, `shasum -a 256 -c` each `.sha256`, check the exact four-file set. Look up the release by `gh api "repos/$GITHUB_REPOSITORY/releases" --paginate --jq` filtered on `tag_name` (this includes drafts). If found: `gh release upload --clobber`, `gh release edit --prerelease=<flag>`, and publish it if draft. If not found: `gh release create --draft --verify-tag --generate-notes --notes-file .github/release-notes.md`, upload, then `gh release edit --draft=false --prerelease=<flag>`. Use `GH_TOKEN: ${{ github.token }}`. Set `timeout-minutes` on `preflight`, `build` (30) and `publish` (10).
- [ ] **Step 6:** Run `actionlint .github/workflows/release.yml`; expect no output. Commit: `git commit -m "ci: add tag-triggered release workflow"`.

---

## Task 4: Documentation — implements 4

**Covers:** 4.1, 4.2
**Difficulty:** Easy
**Blocked by:** Task 1 (the README CI note is accurate once Task 2 lands; the PR merges them together)

**Files:**
- Create: `docs/releasing.md`
- Modify: `README.md` (add an `## Install` section before `## Build and run`; add a one-line CI note under `## Build and run`)

- [ ] **Step 1:** Write `docs/releasing.md`: bump `CFBundleShortVersionString` in `Resources/Info.plist` and merge; `git tag vX.Y.Z[-rc.N] && git push origin vX.Y.Z[-rc.N]`; follow the run; recovery (re-run failed jobs; a leftover draft is completed by a re-run, or delete it); where the notarization hook is and which secrets it would need; setting `ci-ok` as the required check.
- [ ] **Step 2:** README `## Install`: download zip or dmg from Releases, move to `/Applications`, Gatekeeper first-launch with both methods, checksum verification, and the Homebrew cask snippet (`cask "cornix-ghost"` with `version`, `sha256`, `url "https://github.com/ttdua/cornix-ghost/releases/download/v#{version}/cornix-ghost-v#{version}-macos-universal.zip"`, `app "Cornix Ghost.app"`); note that it is only usable once the repository is public and a tap exists.
- [ ] **Step 3:** Commit: `git commit -m "docs: add release procedure and install notes"`.

---

## Task 5: Verification — implements 5

**Covers:** 5.1, 5.2, 5.3
**Difficulty:** Normal
**Blocked by:** Task 2, Task 3, Task 4

**Files:**
- Modify: none (results go to `verify.md` in the verify step)

- [ ] **Step 1:** Run `actionlint`, `shellcheck scripts/*.sh`, `bash scripts/test-release-scripts.sh`, `swift build`, `swift test`; all must be clean.
- [ ] **Step 2:** Run `scripts/build-app.sh 0.1.0-rc.1 1` then `scripts/package-release.sh v0.1.0-rc.1`; check the four assets, `lipo -archs`, `codesign --verify`.
- [ ] **Step 3:** Push the branch, open the PR, confirm `ci-ok` is green, and open a docs-only commit to confirm the macOS job is skipped while `ci-ok` passes. Mark `ci-ok` required.
- [ ] **Step 4:** After merge (or from a fork), push `v0.1.0-rc.1`; confirm a pre-release with zip, dmg and checksums, re-run the workflow to confirm idempotency, then force the draft path: delete the published rc release but keep the tag, make a first run fail after draft creation (for example by temporarily removing an asset upload on a throwaway branch tag) or create a draft by hand with `gh release create --draft`, re-run, and confirm the same release is published and no second one exists, and launch the app on a clean Mac using the documented Gatekeeper step. Record everything in `verify.md`.

---

## Scenario → test

- Code change runs build and tests → Task 5 step 3 (PR run shows `build-test`)
- Warning fails the build → `-warnings-as-errors` in Task 2 step 3; checked by a throwaway warning commit in Task 5 step 3
- Docs-only change skips the macOS job → Task 5 step 3 (docs-only commit)
- Superseded run is cancelled → Task 5 step 3 (push twice quickly)
- All jobs pass → Task 5 step 3 (`ci-ok` green)
- A job fails → Task 5 step 3 (the throwaway warning commit makes `ci-ok` fail)
- Workflows lint clean → Task 2 step 6, Task 3 step 6, Task 5 step 1 (`actionlint`)
- Release script tests run in CI → Task 2 step 4 (`scripts` job)
- Valid tag → `test-release-scripts.sh` cases `v0.1.0`, `v0.1.0-rc.1`
- Version mismatch → `test-release-scripts.sh` case `v0.2.0 0.1.0`
- Malformed tag → `test-release-scripts.sh` cases `v1.0`, `0.1.0`, `v01.0.0`, `v0.1.0+b`
- Failing tests → Task 3 step 3 (`swift test` gates `build` via `needs`); reviewed in workflow
- Asset names → `test-release-scripts.sh` packaging case
- Checksum matches → `test-release-scripts.sh` packaging case and `publish` verification
- Built app is universal and signed → Task 3 step 4 checks; Task 5 step 2
- Dmg content → `test-release-scripts.sh` packaging case
- Release candidate → Task 5 step 4
- Stable tag → `test-release-scripts.sh` (`prerelease=false`); publish flag reviewed in workflow
- Release never shown incomplete → Task 3 step 5 (draft then publish); reviewed in workflow
- Re-run after success → Task 5 step 4 (re-run)
- Draft is found by the lookup → Task 3 step 5 (releases API lookup); reviewed in workflow
- Re-run after a failed publish → Task 5 step 4; reviewed in workflow
- Release notes carry the step → Task 3 step 1; Task 5 step 4 (inspect notes)
- README carries the step → Task 4 step 2; checked by grep in Task 5 step 1
- Hook is inert → Task 3 step 4 (never-true condition); `grep -n "APPLE_" .github/workflows/release.yml` shows comments only
- Procedure documented → Task 4 step 1
- Cask snippet present → Task 4 step 2
