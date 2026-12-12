# ci-release Specification

## Purpose

Pull request CI, the tag-triggered release pipeline, the release artifacts, and the first-launch and install documentation.

## Requirements

### Requirement: Pull request CI
`.github/workflows/ci.yml` SHALL run on every pull request and on every push to `main`. For a change that touches `Sources/**`, `Tests/**`, `Package.swift`, `scripts/**`, `Resources/**` or `.github/**`, it SHALL run `swift build` with warnings treated as errors and `swift test` on a macOS runner. A newer run for the same pull request SHALL cancel the superseded run; runs for pushes to `main` SHALL NOT be cancelled.

#### Scenario: Code change runs build and tests
- **WHEN** a pull request changes a file under `Sources/`
- **THEN** the macOS job builds with warnings as errors and runs `swift test`

#### Scenario: Warning fails the build
- **WHEN** the code produces a compiler warning
- **THEN** the build step fails

#### Scenario: Docs-only change skips the macOS job
- **WHEN** a pull request changes only `README.md` or files under `docs/`
- **THEN** the macOS job is skipped and `ci-ok` still reports success

#### Scenario: Superseded run is cancelled
- **WHEN** a new commit is pushed to a pull request while its CI run is in progress
- **THEN** the earlier run is cancelled

### Requirement: Aggregate required check
The CI workflow SHALL end with a job named `ci-ok` that depends on every other job, always runs, and fails unless every one of them succeeded or was skipped (so `failure`, `cancelled` and `abandoned` all fail). A skipped job SHALL count as passing. `ci-ok` SHALL be the only check intended as a required status check.

#### Scenario: All jobs pass
- **WHEN** every job succeeded or was skipped
- **THEN** `ci-ok` succeeds

#### Scenario: A job fails
- **WHEN** the build and test job fails
- **THEN** `ci-ok` fails

#### Scenario: A job is abandoned
- **WHEN** a job ends as `abandoned` because no runner picked it up
- **THEN** `ci-ok` fails

### Requirement: Workflow and script lint
When a change touches `.github/**`, CI SHALL run `actionlint` on the workflow files; when it touches `scripts/**`, CI SHALL run `shellcheck` and the release script tests. Both SHALL run on a non-macOS runner and SHALL pass on the committed files.

#### Scenario: Workflows lint clean
- **WHEN** `actionlint` runs on `.github/workflows/`
- **THEN** it reports no errors

#### Scenario: Release script tests run in CI
- **WHEN** a pull request changes `scripts/**`
- **THEN** `scripts/test-release-scripts.sh` runs and must pass

### Requirement: Release preflight
`.github/workflows/release.yml` SHALL run only on a pushed tag matching `v*` and SHALL start with a preflight that fails the run before any build when any of these is false: the tag matches `^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$` and has no leading zero in its numeric parts; the `X.Y.Z` part of the tag equals `CFBundleShortVersionString` in `Resources/Info.plist`; `swift test` passes. The release workflow SHALL NOT have a manual trigger.

#### Scenario: Valid tag
- **WHEN** the tag is `v0.1.0-rc.1` and `Resources/Info.plist` has version `0.1.0`
- **THEN** preflight outputs version `0.1.0-rc.1` and pre-release `true`

#### Scenario: Version mismatch
- **WHEN** the tag is `v0.2.0` and `Resources/Info.plist` has version `0.1.0`
- **THEN** preflight fails and no build runs

#### Scenario: Malformed tag
- **WHEN** the tag is `v1.0`
- **THEN** preflight fails

#### Scenario: Failing tests
- **WHEN** `swift test` fails on the tagged commit
- **THEN** preflight fails and nothing is published

### Requirement: Release artifacts
After preflight, the release SHALL build `build/Cornix Ghost.app` with `scripts/build-app.sh <version> <build>`, check that its binary contains only the `arm64` architecture, has a valid ad-hoc signature and carries the release version, and SHALL produce `cornix-ghost-<tag>-macos-arm64.zip` and `cornix-ghost-<tag>-macos-arm64.dmg`, each with a `.sha256` file in the form `<hash>  <basename>` so that `shasum -a 256 -c` passes next to the asset. The zip SHALL keep the code signature of the app. Intel (x86_64) Macs are not supported.

#### Scenario: Asset names
- **WHEN** the tag is `v0.1.0-rc.1`
- **THEN** the produced files are `cornix-ghost-v0.1.0-rc.1-macos-arm64.zip`, `.dmg` and the matching `.sha256` of each

#### Scenario: Checksum matches
- **WHEN** `shasum -a 256 -c` runs on a `.sha256` file next to its asset
- **THEN** it reports OK

#### Scenario: Built app is universal and signed
- **WHEN** the built app is inspected
- **THEN** `lipo -archs` lists exactly `arm64` and `codesign --verify` succeeds

#### Scenario: Other architecture fails the release
- **WHEN** the built binary contains any architecture other than `arm64`
- **THEN** the build job fails before packaging

#### Scenario: Dmg content
- **WHEN** the dmg is mounted
- **THEN** it holds `Cornix Ghost.app` and an `Applications` link

### Requirement: Publish and pre-release
The release SHALL publish the assets to a GitHub Release for the tag with generated notes plus the first-launch notes. A tag whose version contains `-` SHALL be published as a pre-release; any other tag SHALL be a normal release. Only the publish job SHALL have write access to repository contents. Release runs for the same ref SHALL NOT be cancelled by each other.

#### Scenario: Release candidate
- **WHEN** the tag is `v0.1.0-rc.1`
- **THEN** the release is marked as a pre-release and holds the zip, dmg and both checksum files

#### Scenario: Stable tag
- **WHEN** the tag is `v0.1.0`
- **THEN** the release is not a pre-release

#### Scenario: Release never shown incomplete
- **WHEN** the release is created
- **THEN** it is a draft until every asset is uploaded, then published

### Requirement: Idempotent release re-run
Re-running the release workflow for a tag SHALL NOT fail because a release already exists and SHALL NOT create a second release. The lookup of an existing release SHALL include drafts. Existing assets are replaced in place (a short window with a stale or missing asset on an already published release is accepted), the pre-release flag is updated, the notes of an existing release are left unchanged, and a leftover draft is completed and published.

#### Scenario: Re-run after success
- **WHEN** the workflow is re-run for a tag that already has a published release
- **THEN** the run succeeds and the tag still has exactly one release with one copy of each asset

#### Scenario: Draft is found by the lookup
- **WHEN** the only release for the tag is a draft
- **THEN** the lookup finds it and the workflow does not try to create another release

#### Scenario: Re-run after a failed publish
- **WHEN** an earlier run left a draft release for the tag
- **THEN** the re-run uploads the assets and publishes that draft

### Requirement: First-launch documentation
The release notes and the README SHALL explain that the app is ad-hoc signed without a Developer ID and that macOS Gatekeeper blocks the first launch, and SHALL give both ways to open it: right-click the app and choose Open, or run `xattr -dr com.apple.quarantine "/Applications/Cornix Ghost.app"`. The README SHALL also show how to verify a download with its `.sha256` file. The release notes and the README SHALL state that the build runs on Apple silicon only.

#### Scenario: Release notes carry the step
- **WHEN** a release is published
- **THEN** its notes contain the Gatekeeper first-launch step

#### Scenario: README carries the step
- **WHEN** a reader opens the README install section
- **THEN** it explains the first-launch step with both methods

#### Scenario: Apple silicon only is stated
- **WHEN** a reader opens the release notes or the README install section
- **THEN** it states that the build runs on Apple silicon Macs only

### Requirement: Notarization hook
`release.yml` SHALL contain one clearly marked, disabled hook where notarization would be added, naming the secrets it would need, and the pipeline SHALL NOT read any signing or notarization secret now.

#### Scenario: Hook is inert
- **WHEN** a release runs
- **THEN** the notarization hook does not run and no Apple secret is referenced outside the disabled hook

### Requirement: Release procedure and Homebrew cask snippet
The repository SHALL document how to cut a release (bump `Resources/Info.plist`, merge, push the tag, recover from a failed publish) in `docs/releasing.md`, and the README SHALL include a Homebrew cask snippet for the zip asset. No tap repository is required.

#### Scenario: Procedure documented
- **WHEN** a maintainer reads `docs/releasing.md`
- **THEN** it lists the steps to tag a release and to recover a failed publish

#### Scenario: Cask snippet present
- **WHEN** a reader opens the README
- **THEN** it contains a cask with the app name, the release zip URL pattern and a SHA-256 placeholder
