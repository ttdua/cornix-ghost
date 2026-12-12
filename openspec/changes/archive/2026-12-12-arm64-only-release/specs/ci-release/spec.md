## MODIFIED Requirements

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
