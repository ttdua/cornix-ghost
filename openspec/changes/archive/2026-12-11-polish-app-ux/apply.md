# Apply Receipt

**Change**: `polish-app-ux`
**Iteration**: `1`
**Applied at**: `2026-12-11 19:28`
**Executor**: `subagent-driven-development`

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.polish-app-ux`
- **Worktree branch**: `polish-app-ux`
- **Feature branch**: `feat/polish-app-ux`
- **Base branch**: `main`

---

## Commits

- **Range**: `61ad4c3..e3a6283` (before the receipt commit)
- **Count**: `10`

---

## Tasks

- **Completed**: `15 of 15` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- `AppInfo`: moved from `AppDelegate.swift` to its own `AppInfo.swift` (internal, allowed by the plan).
- `MenuLayout`: `Kind` removed; `Entry` is an enum with `.info` (disabled status line), `.item`, `.submenu`, `.separator`; string ids replaced by typed `ItemID`. Review asked for type safety and an explicit disabled state. Plan contract updated.
- `MenuLayout.showsLaunchAtLogin(bundleExtension:)`: added so the `.app`-only rule is testable.
- `CardText` (in `Welcome.swift`) holds the welcome and About text instead of a type named `AboutText`.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `61ad4c3..b7da088` | approve after one fix round | n/a |
| Task 2 | sequential | `b7da088..ca46d78` | approve | n/a |
| Task 3 | sequential | `a8d3024..5bce54c` | approve with notes, fixed | n/a |
| Task 4 | sequential | `f8386a9..39b430d` | covered by the whole-branch review | n/a |

Final whole-branch review: approve with notes; minor 1 (stale plan test names) and minor 4 (connect-once line keyed on the date instead of the layout) were fixed in the last commit.

---

## Manual evidence (task 4.4)

- `swift build`: zero warnings. `swift test`: 516 passed.
- `./scripts/build-app.sh` built a universal `Cornix Ghost.app`.
- Fresh profile launch showed the borderless, blurred welcome card (screenshot checked); with the welcome closed the app idles at **20 MB** physical footprint and about 0 % CPU (1.0 s CPU time over 30 s idle, including the keyboard polling thread). While the welcome card is open the footprint is 41 MB; that is transient and is released when the card closes.
- No `URLSession`/`URLRequest` in `Sources/`; the `voyager` grep hits only the credit comment and the About notice.
- Not verified: VoiceOver output, Esc in the running card, Launch at Login registration, About card by eye.

## Menu item and purpose checklist (for verify)

Source of truth: `MenuLayout.topLevel` and its purpose lines.

- Status lines: connection state; layout date or connect-once hint.
- Show Ghost: show or hide the overlay (hold to peek). Reset Layer: back to the base layer.
- Display: five modes plus Show base layer ghost, each with a purpose line.
- Layers: Next Layer, Previous Layer, Layer Names….
- Position: Edit Position…, Move to Pointer, Anchor Grid, Screen, Reset Position.
- Appearance: Opacity, Size, Ripples, Colour Mode.
- Keyboard: Reload Layout, Pause or Resume, Hide When Unplugged, Live keys, Lock Keyboard on Quit.
- Shortcuts…, Launch at Login, Check for Updates…, About Cornix Ghost, Quit Cornix Ghost.

---

## Next step

Run `/opsx-verify`.
