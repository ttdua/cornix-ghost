# Verification Report

**Change**: `polish-app-ux`
**Verified at**: `2026-12-11 19:35`
**Iteration**: `1`
**Verifier**: `parent session (inline checks, fresh runs in the worktree)`

---

## 1. Structural Validation (`openspec validate polish-app-ux`)

- [x] The command passes for this change

**Result**:

```text
Change 'polish-app-ux' is valid (exit 0)
2 warnings: "Grouped menu" and "First-run welcome" requirement text over 500 characters
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked

15 of 15 boxes `[x]`, 0 open (`grep -c '^- \[ \]'` = 0; apply instruction reports 15/15).

| Open task | Reason | Blocks archive? |
|---|---|---|
| — | — | — |

---

## 3. Requirement Evidence

- [x] ADDED / MODIFIED: implementation evidence
- [x] REMOVED: none in this change
- [x] RENAMED: none in this change

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| Grouped menu | ADDED | Pass | `MenuLayout.swift:54` (`topLevel`), rendered by `StatusMenuBuilder.swift` `populate`; purposes on every row |
| First-run welcome | ADDED | Pass | `Settings.swift:86` (`hasSeenWelcome`), `AppDelegate.swift:63` (show while not seen), `Welcome.swift:8` (flag on close), `CardWindow.swift:9-25` (borderless, non-opaque, `canBecomeKey`, Esc) |
| Empty state | ADDED | Pass | `MenuLayout.swift:47,57` (`connectOnceLine`, disabled info row); keyed on layout presence in `StatusMenuBuilder.populate` |
| About window | ADDED | Pass | `AboutView.swift:8-27` (icon, name, version, project link, both licence notices, Show Welcome, Close); `AppInfo.swift:11` |
| Update link | ADDED | Pass | `AppDelegate.swift:155` (`NSWorkspace.shared.open(AppInfo.releasesURL)`); `rg 'URLSession\|URLRequest' Sources` = 0 hits |
| Launch at Login | ADDED | Pass (toggle by reading) | `AppDelegate.swift:161-168` (register/unregister, `NSAlert(error:)`); `MenuLayout.swift:50` (`.app` only). Enable/Failure not exercised: see section 4 |
| Accessibility labels | ADDED | Pass (constants) | `AppDelegate.swift:55` (status item), `WelcomeView.swift:10,39,43`, `AboutView.swift:13,21,24` |
| No ZSA-specific code | MODIFIED | Pass | `rg -i 'voyager' Sources` hits only `main.swift:3` (credit) and `AppInfo.swift:12` (About notice); no URLSession |
| Keyboard-dependent features deferred | MODIFIED | Pass | `LiveMenuTests.keyboardItemsAreExactlyTheAllowedOnes`, `MenuLayoutTests.submenuContents` |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test or a recorded manual check (two are Not verified, below)
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (cwd: worktree)
**Result**: exit 0, `Test run with 516 tests passed`; `swift build` 0 warnings

| Scenario | Test / evidence |
|---|---|
| Top level | `MenuLayoutTests.topLevelOrder`, `topLevelSeparators` |
| Submenu contents | `MenuLayoutTests.submenuContents` |
| Every item has a purpose | `MenuLayoutTests.everyItemHasPurpose` |
| No developer items | `MenuLayoutTests.noDeveloperWording`, `CardTests.textMentionsOnlyPlainWords` |
| Fresh profile | `CardTests.welcomeShowsOnlyUntilSeen`; screenshot of a fresh-profile launch showing the welcome (apply run) |
| Closed once | `CardTests.closingStoresTheFlag`, `everyClosePathStoresTheFlag` |
| Not a dialog | `CardTests.cardWindowIsBorderlessAndClear` |
| Reopen from About | `CardTests.reopeningFromAboutLeavesTheFlagAlone` |
| No layout yet / Layout cached | `MenuLayoutTests.connectOnceLine` |
| About content | `AppInfoTests.licenceNoticesNameBothHolders`, `CardTests.textMentionsOnlyPlainWords`; **view itself not visually checked** |
| About closes | `CardTests.everyClosePathStoresTheFlag` (`cancelOperation`) |
| Open releases | `AppInfoTests.releasesURL`; click not exercised |
| Update link only opens the browser / No network from the app | `rg 'URLSession\|URLRequest' Sources` = 0 |
| Source grep, No network or HID | `rg -i voyager Sources`: credit comment + About notice only |
| Launch at Login: Enable, Failure | **Not verified**: `SMAppService` needs a signed `.app` run by hand; not exercised |
| Status item label, Card controls | `CardTests.accessibilityLabelsExist` (constants only); **VoiceOver not verified** |
| No device UI | `LiveMenuTests.keyboardItemsAreExactlyTheAllowedOnes` |
| Idle footprint (issue acceptance) | fresh run, built `.app`, welcome closed: `footprint` phys_footprint 21 MB; CPU time 0.46 s to 1.45 s over 30 s (about 3 % average, from the keyboard thread with a Cornix attached; main thread idle in `mach_msg` in a 5 s sample) |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the deviations in apply.md, match the code

Compared: `MenuLayout` (enum `Entry`, typed `ItemID`; matches the updated plan row and the deviation), `AppInfo.releasesURL`/`licenceNotices` (matches), `Settings.hasSeenWelcome` (matches), `CardWindow` (matches), `WelcomeView`/`AboutView` (signature differs from the plan row: `showWelcome`/`close` closures instead of `onWelcome`/`onClose`; this is not listed in apply.md).

**Drift warnings** (non-blocking):

- `plan.md` Contracts: `WelcomeView(onDone:)` and `AboutView(onWelcome:onClose:)` do not match the code (`AboutView(showWelcome:close:)`); only the first is in apply.md's deviations. Update the plan row or the deviation list.
- design.md says the About card shows both licences from `AppInfo` constants: matches. design.md says the welcome "shows once after the status item exists": matches (`AppDelegate.swift:63`).

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty before this receipt)

**Commit range**: `61ad4c3..0708ce8`

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: two scenarios are not verified (Launch at Login enable/failure, VoiceOver output); no CRITICAL issue
- [ ] FAIL

### CRITICAL

None.

### WARNING

1. **Launch at Login enable and failure not exercised** (spec "Launch at Login"). Recommendation: from the built `.app`, choose it, check it shows a check and appears in System Settings, then unregister; a failing path needs a sandboxed attempt or a code read only.
2. **VoiceOver and the visual About card not checked** (spec "Accessibility labels", "About window"). Recommendation: open About and the welcome with VoiceOver on and read the focus order; `.accessibilityLabel` on the card root may mask child labels.
3. **Idle CPU is not exactly 0 %** with the keyboard attached: about 1 s of CPU in 30 s, in the `VialTransport` thread (live polling is specified as measured, not budgeted to zero). The main thread was idle. Footprint 21 MB is within 30 MiB.
4. **Contracts drift** in `plan.md` for the card view signatures (section 5).

### SUGGESTION

1. `Show Ghost (…: tap toggles, hold peeks)` uses informal "peeks"; consider "peek" wording in a later change (not spec-pinned).
2. The two long requirement texts flagged by `openspec validate` could be split during archive.

---

## Next step

Run `/opsx-continue` with the worktree as the working directory to create the finalize artifact, then `/opsx-archive`. Optionally clear warnings 1 and 2 by hand first.
