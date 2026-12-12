## Context

No `.github/` exists. `scripts/build-app.sh [version] [build]` already builds a universal ad-hoc-signed `build/Cornix Ghost.app` and writes the version into the bundle's Info.plist; the source `Resources/Info.plist` holds `0.1.0`. The repository is private and has no Taskfile; build and test are `swift build` and `swift test`. The brainstorm fixes the approach (two workflows, release re-runs tests, zip and dmg); this document records only the technical choices.

## Goals / Non-Goals

**Goals:**
- PR checks that are fast on docs-only changes and report one stable required check.
- A release that is safe to re-run and whose release logic is testable off-runner.
- Pipeline structure that notarization can later join without rework.

**Non-Goals:**
- Developer ID signing, notarization, auto-update, a Homebrew tap, e2e tests.

## Decisions

- **Path filter by `dorny/paths-filter`, not `on.paths`.** A workflow skipped by `on.paths` never reports `ci-ok`, so a required check would hang on docs-only PRs. A `changes` job always runs; heavy jobs are skipped; `ci-ok` (`if: always()`, fails on `failure` or `cancelled`) always reports. Filter set: `Sources/**`, `Tests/**`, `Package.swift`, `scripts/**`, `Resources/**`, `.github/**`.
- **Zero warnings via `-Xswiftc -warnings-as-errors`**, not log grepping: the build fails on the first warning and needs no output parsing.
- **Workflow lint is part of `ci.yml`** (`actionlint` on ubuntu, runs only when `.github/**` changes), plus a `scripts` job on ubuntu that runs `shellcheck` and the shell tests of the release scripts. macOS runners are used only for the Swift build and test, per the expensive-runner rule.
- **Release logic lives in scripts, not inline YAML.** `scripts/check-release-tag.sh <tag> <app-version>` validates the tag against `^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$`, compares the `X.Y.Z` base with the app version, and prints `version=` and `prerelease=` lines for `$GITHUB_OUTPUT`. It takes the app version as an argument so it runs on ubuntu in CI; the workflow reads the plist with `PlistBuddy` on the macOS runner. `scripts/package-release.sh <tag>` turns `build/Cornix Ghost.app` into the zip (`ditto -c -k --keepParent`, which preserves the signature), the dmg (`hdiutil create -srcfolder` from a staging folder with the app and an `/Applications` symlink) and a `.sha256` file for each. Asset names: `cornix-ghost-<tag>-macos-universal.{zip,dmg}` and the same with `.sha256` appended.
- **Release job chain** `preflight` (macOS: tag check, `swift test`) → `build` (macOS: `build-app.sh <version> <run_number>`, package, smoke `lipo -archs`, `codesign --verify`, version in the built plist) → `publish` (ubuntu: only job with `contents: write`). The built files travel as an artifact (retention 7 days), so a failed publish can use "Re-run failed jobs" without rebuilding.
- **Idempotent publish.** `publish` verifies `sha256` files, then: if a release for the tag exists, found with `gh api repos/{repo}/releases --paginate` filtered on `tag_name` because `gh release view` does not return drafts, `gh release upload --clobber` the assets and `gh release edit` the pre-release flag (existing notes stay; a draft is then published); otherwise `gh release create --draft --verify-tag` with generated notes, upload, then `gh release edit --draft=false`. A draft left by an earlier failure is completed the same way. This differs from the house rule "existing release → fail" on purpose: the issue requires idempotent re-runs.
- **Release notes** are `.github/release-notes.md` (static Gatekeeper first-launch text and checksum verification) combined with `--generate-notes`.
- **Notarization hook** is a commented `build` step guarded by a condition that is never true (`if: github.ref_name == ''`, because actionlint rejects a constant `if: false`), naming the secrets it would use (`APPLE_DEVELOPER_ID_CERT`, `APPLE_NOTARY_*`) and marked `NOTARIZATION HOOK`; nothing reads those secrets now.
- **Actions pinned by version tag** (`@v4`), not SHA: the repository is private. Re-pin by SHA when it goes public.
- **Concurrency**: CI `group: ci-${{ github.event.pull_request.number || github.ref }}` (a fork PR from a branch named `main` cannot share the `main` push group) with `cancel-in-progress: ${{ github.event_name == 'pull_request' }}` so a `main` push is never cancelled before `ci-ok` reports; release `group: release-${{ github.ref }}`, never cancel.

## Risks / Trade-offs

- [Release re-runs tests, duplicating CI] → one extra macOS run per release is the price of working on any fork or branch tag, as the acceptance test needs.
- [Pre-release version such as `0.1.0-rc.1` is not a strict numeric `CFBundleShortVersionString`] → accepted for ad-hoc distribution; macOS does not reject it.
- [`macos-latest` image changes Xcode or Swift] → record `swift --version` in the job log; pin the image (`macos-14`) if drift breaks the build.
- [Ad-hoc signature changes with each build, so Gatekeeper treats each download as new] → documented first-launch step; solved only by notarization (out of scope).
- [`gh release create --generate-notes` combined with `--notes-file`] → verify the combined behaviour on the first `-rc` tag; fall back to notes file only.
- [Private repository: release assets need a login, the cask cannot download] → noted in the README; cask snippet is for use after the repo is public.

## Migration Plan

Merge, then mark `ci-ok` as the required check in repository settings. Cut `v0.1.0-rc.1` once by hand, launch the dmg on a clean Mac and record the result in `verify.md`. Rollback is reverting the merge; a bad release is superseded by a newer tag, never edited in place.
