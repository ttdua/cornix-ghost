## Design Summary

Cornix Ghost has no CI and no way to hand a build to anyone. This change adds two GitHub Actions workflows (GitHub issue ttdua/cornix-ghost#17):

- **Pull request CI**: every PR and every push to `main` builds with zero warnings and runs the tests on a macOS runner. A single aggregate check, `ci-ok`, is the one required check. Changes that touch no code (docs only) skip the heavy job but still pass `ci-ok`. Workflow files are linted with `actionlint`.
- **Tag release**: pushing a tag `v*` verifies the tag, runs the tests, builds the universal ad-hoc-signed app with `scripts/build-app.sh`, and publishes a GitHub Release with a zip, a dmg and SHA-256 checksums. A tag with a pre-release suffix (`-rc.N`) becomes a GitHub pre-release. Re-running the workflow on the same tag repairs or re-uploads instead of failing or duplicating.
- **First launch**: there is no Developer ID, so the app is ad-hoc signed and Gatekeeper blocks the first launch. The release notes and the README explain the one-time step (right-click Open, or `xattr -dr com.apple.quarantine`). A clearly marked, disabled placeholder shows where notarization would plug in later.
- **Homebrew**: the README gets a cask snippet for a future tap. No tap repository is created.

Existing specified requirements involved: `overlay-app-shell` "Build and tests" (zero-warning build, passing tests, universal ad-hoc build from `build-app.sh`) is **not altered**. CI and release only run it. "Licensing and credit" is untouched. The new behaviour is a new capability, not a change to an existing one.

## Alternatives Considered

### Alternative A: Release re-runs tests (chosen)
- **Approach**: the release preflight runs `swift test` itself, as the issue asks.
- **Pros**: release is independent of branch protection and of CI having run on the tagged commit; matches the issue.
- **Cons**: one extra macOS test run per release.
- **Why not chosen**: chosen.

### Alternative B: Release trusts a green `ci-ok` on the commit
- **Approach**: preflight asks the GitHub API for a successful `ci-ok` on the tagged commit and that the commit is on `main`.
- **Pros**: faster, no duplicated work, in line with the `release-pipeline` house style.
- **Cons**: needs CI to have run on that exact commit; fails for a test tag on a fork or throwaway branch, which the acceptance criteria require.
- **Why not chosen**: the acceptance test (an `-rc` tag on a fork or branch) would not work.

### Alternative C: One workflow with `if:` steps for PR and tag
- **Approach**: a single `ci.yml` handling both events.
- **Pros**: one file.
- **Cons**: the god-workflow anti-pattern from `ci-pipeline-design`; mixes permissions (release needs `contents: write`).
- **Why not chosen**: separate files give each stage its own permissions and trigger.

## Agreed Approach

Alternative A, with two files: `ci.yml` and `release.yml`. The tag must match the app version in `Resources/Info.plist`: the tag `vX.Y.Z[-suffix]` has base `X.Y.Z` equal to the plist short version, so `-rc.N` tags share the base of the coming stable release. The built app carries the full tag version. A zip and a dmg are both published, named `cornix-ghost-<tag>-macos-universal.{zip,dmg}`, each with a `.sha256` file.

## Key Decisions

- Preflight checks the tag format and the Info.plist version, then runs `swift test`; no dependency on a prior CI run.
- Both a zip and a dmg are shipped; the dmg is built with `hdiutil` from the same signed app.
- Release is idempotent: an existing release for the tag is updated (assets replaced), not an error.
- Pre-release is decided by a `-` in the tag.
- Notarization is a documented placeholder, not implemented. Developer ID signing, notarization and auto-update stay out of scope.
- No Taskfile is introduced: build and test are two `swift` commands and the repo has no task runner.
- Verification of the release itself is manual (one `-rc` tag, launch on a clean Mac) and is recorded in `verify.md`; it cannot be done from a PR.

## Open Questions

- The repository is currently private. A private repository's release assets need a login to download; the Homebrew cask snippet is only usable once the repo is public. Noted in the README, not solved here.
