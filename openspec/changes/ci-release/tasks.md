## 1. Release scripts

Blocked by: none

- [x] 1.1 Write `scripts/test-release-scripts.sh` with failing cases for the tag check
- [x] 1.2 Add `scripts/check-release-tag.sh` (tag format, version base match, outputs)
- [x] 1.3 Add `scripts/package-release.sh` (zip, dmg, per-asset `.sha256`) and test it against a built app

## 2. Pull request CI

Blocked by: 1

- [x] 2.1 Add `.github/workflows/ci.yml` with `changes`, `build-test` (macOS, warnings as errors), `lint-workflows`, `scripts` and `ci-ok`
- [x] 2.2 Run `actionlint` and fix findings

## 3. Release workflow

Blocked by: 1

- [x] 3.1 Add `.github/release-notes.md` with the Gatekeeper first-launch text
- [x] 3.2 Add `.github/workflows/release.yml` with `preflight`, `build` (with the disabled notarization hook) and idempotent `publish`
- [x] 3.3 Run `actionlint` and fix findings

## 4. Documentation

Blocked by: 1

- [x] 4.1 Add `docs/releasing.md` (procedure, recovery, notarization hook, required check setup)
- [x] 4.2 Update `README.md`: install, Gatekeeper first launch, checksum verification, Homebrew cask snippet, CI note

## 5. Verification

Blocked by: 2, 3, 4

- [x] 5.1 Run `actionlint`, `shellcheck` and `scripts/test-release-scripts.sh`; run `scripts/build-app.sh` then `package-release.sh` locally and check the outputs
- [ ] 5.2 Open the PR, confirm `ci-ok` is green, and mark it as required check
- [ ] 5.3 Push a `-rc` tag on the branch or a fork, confirm the pre-release, and record the manual launch check in `verify.md`
