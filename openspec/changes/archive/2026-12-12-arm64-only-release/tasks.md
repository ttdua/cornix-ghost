## 1. arm64-only build and release

Blocked by: none

- [x] 1.1 Change the asset name in `scripts/test-release-scripts.sh` to `-macos-arm64` and see the packaging case fail
- [x] 1.2 Rename the asset base in `scripts/package-release.sh` to `-macos-arm64`; the release script tests pass
- [x] 1.3 Build only arm64 in `scripts/build-app.sh` (no `lipo -create`); `lipo -archs` prints `arm64`
- [x] 1.4 In `.github/workflows/release.yml`, require the architectures to be exactly `arm64` and use the `-macos-arm64` names in the asset check; `actionlint` passes
- [x] 1.5 Update `README.md`, `.github/release-notes.md`, `docs/releasing.md`, `docs/design.md` and `CLAUDE.md`: arm64 build, new asset names, Apple silicon only

## 2. Merge and republish v0.1.0

Blocked by: 1

- [ ] 2.1 Open the PR, wait for `ci-ok`, squash merge
- [ ] 2.2 Delete release and tag `v0.1.0` (remote and local), tag `v0.1.0` on the new `main`, push, follow the release run
- [ ] 2.3 Confirm the release holds exactly the four `-macos-arm64` assets and is not a pre-release
