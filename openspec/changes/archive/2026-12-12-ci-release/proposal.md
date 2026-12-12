## Why

The repository has no CI and no way to hand a build to anyone: regressions are only caught by running `swift build` and `swift test` by hand, and the only app is one built locally. Pull request checks and a tag-triggered GitHub Release let changes merge with evidence and let the app be installed from a download.

## What Changes

- Add `.github/workflows/ci.yml`: build with zero warnings and run the tests on a macOS runner for pull requests and pushes to `main`, with path filters, superseded-run cancellation, an `actionlint` job and an aggregate `ci-ok` check.
- Add `.github/workflows/release.yml`: on a `v*` tag, run preflight (tag format, tag matches the app version, tests), build the universal ad-hoc-signed app with `scripts/build-app.sh`, package a zip and a dmg with SHA-256 files, and publish a GitHub Release with generated notes. `-rc` tags become pre-releases; re-running is idempotent.
- Add small scripts for the release logic so it can be tested without a runner: a tag check and a packaging script.
- Document the Gatekeeper first-launch step (release notes and README), a Homebrew cask snippet, and the release procedure with recovery.
- Leave a clearly marked, disabled hook for notarization secrets.
- Out of scope: Developer ID signing, notarization, auto-update, a Homebrew tap repository.

## Capabilities

### New Capabilities
- `ci-release`: pull request CI, the tag-triggered release pipeline, release artifacts and the first-launch and install documentation.

### Modified Capabilities

(none: `overlay-app-shell` "Build and tests" is only exercised by CI, its requirements do not change)

## Impact

- New files: `.github/workflows/ci.yml`, `.github/workflows/release.yml`, `.github/release-notes.md`, `scripts/check-release-tag.sh`, `scripts/package-release.sh`, `scripts/test-release-scripts.sh`, `docs/releasing.md`.
- Edited: `README.md` (install, Gatekeeper, cask snippet, CI notes).
- Uses third-party GitHub Actions at CI time only (`actions/checkout`, `dorny/paths-filter`, artifact upload/download); no change to the app or its dependencies.
- One-time repository setting: mark `ci-ok` as the required check.
