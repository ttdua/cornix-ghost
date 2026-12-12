## Design Summary

Release and local builds target Apple silicon only. `scripts/build-app.sh` builds a single arm64 binary, the release workflow requires exactly `arm64`, and the assets are named `cornix-ghost-<tag>-macos-arm64.{zip,dmg}` with their `.sha256` files. README, release notes, `docs/releasing.md` and `docs/design.md` say Intel Macs are not supported.

This alters two specified requirements: `ci-release` "Release artifacts" (universal, arm64 and x86_64, `-macos-universal` names) and `overlay-app-shell` "Build and tests" (`build-app.sh` produces a universal app).

The already published `v0.1.0` (universal, zero downloads) is overwritten: after the merge, the release and tag `v0.1.0` are deleted and `v0.1.0` is tagged again on the new `main`, following the "Wrong tag" recovery in `docs/releasing.md`.

## Alternatives Considered

### Alternative A: Keep universal, add an arm64-only asset
- **Approach**: Publish both a universal and an arm64 zip/dmg.
- **Pros**: Intel users still served.
- **Cons**: Build time unchanged, twice the assets, more checks.
- **Why not chosen**: The goal is a lighter build; the user asked for arm64 only.

### Alternative B: Release a new version (v0.1.1) instead of overwriting
- **Approach**: Bump `Info.plist` to 0.1.1 and tag `v0.1.1`, leaving `v0.1.0` universal.
- **Pros**: Never rewrites a published tag.
- **Cons**: The first public version would not be the arm64 build; an extra bump.
- **Why not chosen**: The user chose to overwrite; `v0.1.0` has no downloads.

## Agreed Approach

arm64 only everywhere, asset suffix `-macos-arm64`, overwrite `v0.1.0`. Chosen by the user in chat.

## Key Decisions

- Intel (x86_64) Macs are not supported by released builds.
- Asset suffix changes from `macos-universal` to `macos-arm64`.
- `v0.1.0` is deleted and tagged again; no version bump.
- The open `ci-release` change was archived first so its spec is the baseline for this change.

## Open Questions

None.
