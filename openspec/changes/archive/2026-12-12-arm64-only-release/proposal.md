## Why

Released builds are universal (arm64 and x86_64), which doubles build time and app size. Cornix Ghost targets Apple silicon Macs, so the user asked for arm64-only builds and to replace the published universal `v0.1.0` with an arm64 one.

## What Changes

**Release artifacts**
- From: universal app (arm64 and x86_64), assets `cornix-ghost-<tag>-macos-universal.{zip,dmg}`
- To: arm64-only app, assets `cornix-ghost-<tag>-macos-arm64.{zip,dmg}`; the release fails if the binary is not exactly arm64
- Reason: smaller, faster builds; the target hardware is Apple silicon
- Impact: breaking for Intel Macs, which are no longer supported; asset URLs change

**Local app build**
- From: `scripts/build-app.sh` produces a universal app
- To: it produces an arm64 app
- Reason: same build path as the release
- Impact: none for Apple silicon developers

- README, release notes, `docs/releasing.md`, `docs/design.md` and `CLAUDE.md` describe the arm64 build and state that Intel Macs are not supported; the Homebrew cask snippet uses the new asset name.
- After merge, `v0.1.0` is deleted and published again from the new `main`.

## Capabilities

### New Capabilities

### Modified Capabilities
- `ci-release`: "Release artifacts" requires an arm64-only app and `-macos-arm64` asset names; "First-launch documentation" states that Intel Macs are not supported. The scenario "Built app is universal and signed" keeps its name (a MODIFIED block must keep every scenario name) but now checks for exactly `arm64`.
- `overlay-app-shell`: "Build and tests" requires `build-app.sh` to produce an arm64 app.

## Impact

- `scripts/build-app.sh`, `scripts/package-release.sh`, `scripts/test-release-scripts.sh`
- `.github/workflows/release.yml`, `.github/release-notes.md`
- `README.md`, `docs/releasing.md`, `docs/design.md`, `CLAUDE.md`
- GitHub release and tag `v0.1.0` (deleted and recreated)
