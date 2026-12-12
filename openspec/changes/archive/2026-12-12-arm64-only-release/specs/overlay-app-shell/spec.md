## MODIFIED Requirements

### Requirement: Build and tests
`swift build` SHALL finish with zero warnings and `swift test` SHALL pass. `./scripts/build-app.sh` SHALL produce an arm64 `build/Cornix Ghost.app`, signed ad-hoc by `codesign --sign -` inside `build-app.sh` (no separate signing script). The tests SHALL include the placement and shortcut tests.

#### Scenario: Clean build
- **WHEN** `swift build` runs on a clean checkout
- **THEN** it succeeds with zero warnings

#### Scenario: Tests
- **WHEN** `swift test` runs
- **THEN** it passes and includes placement and shortcut tests

#### Scenario: App build is arm64
- **WHEN** `./scripts/build-app.sh` finishes
- **THEN** `lipo -archs` on the app binary prints `arm64`
