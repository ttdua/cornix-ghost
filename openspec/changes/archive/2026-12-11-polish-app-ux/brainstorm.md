## Design Summary

Goal (issue ttdua/cornix-ghost#18): Cornix Ghost feels like a finished app, not a test bench. A user sees only user-facing items; every item has a stated purpose.

**Menu, grouped by function** (11 top-level lines; every existing item stays reachable, so no keyboard feature is removed):

```
Keyboard: USB · Layout from <date>     status lines
Show Ghost                             tap toggles, hold peeks
Reset Layer                            frequent, stays on top
-----
Display >      five modes, Show base layer ghost
Layers >       Next Layer, Previous Layer, Layer Names...
Position >     Edit Position..., Move to Pointer, anchor grid, Screen, Reset Position
Appearance >   Opacity, Size, Ripples, Colour Mode
Keyboard >     Reload Layout, Pause/Resume, Hide When Unplugged, Live keys..., Lock Keyboard on Quit
-----
Shortcuts...
Launch at Login
Check for Updates...                   opens the GitHub Releases page
About Cornix Ghost
Quit Cornix Ghost
```

**First-run welcome**: shown once on the first launch of a fresh profile, then the overlay as usual. It is a borderless, transparent-background floating card (same visual language as the ghost overlay), not a titled dialog or alert. Three short blocks: what the app is; connect the keyboard once so the layout can be read; Live keys is optional and needs a one-time hold of two keys to unlock, and the app never writes to the keymap. A "Get Started" button (and Esc) closes it. It can be reopened from About.

**Empty state**: the existing overlay placeholder ("No layout yet — connect the keyboard once") stays; the menu status area also tells the user what to do while no layout is cached.

**About**: a borderless card like the welcome: icon, name, version, project link, and the licences (Voyager Ghost MIT, Cornix Ghost MIT), plus a "Welcome" button to reopen the welcome.

**Launch at login**: already a menu item; it stays, with failures reported, and is hidden when not running from a `.app`.

**Developer/diagnostic items**: nothing in the UI mentions tests, fixtures, spikes, raw status strings or hex. The fixture import is already DEBUG-only and stays out of release builds; no visible "Advanced" menu is needed because nothing diagnostic remains in the release menu.

**Accessibility and wording**: consistent title case, no unexplained abbreviations in user-facing text, accessibility labels on the status item, the overlay and the new windows.

**Icons**: the app and menu-bar icons from `Icon.swift` are verified at all sizes (render check, no SF Symbols).

Existing specified requirements touched:
- `overlay-app-shell` "No ZSA-specific code": says the app MUST NOT check for updates. The change keeps that (no network request, no polling) and adds only a menu item that opens the Releases page in the browser; the sentence is reworded to allow exactly that link.
- `overlay-app-shell` "Keyboard-dependent features deferred" / scenario "No device UI": lists the keyboard items allowed in the menu; it is updated for the grouped layout (the same items, now inside submenus, plus Lock Keyboard on Quit which the list omits today).
- `keyboard-session` and `live-keys` menu requirements stay valid: the items keep their titles, only their parent changes. The spec tests that open the menu must follow the new grouping.

## Alternatives Considered

### Alternative A: Strictly the issue's list, rest behind a hidden Option-key "Advanced" menu
- **Approach**: top level shows only the ten issue items; everything else is hidden behind Option.
- **Pros**: shortest visible menu.
- **Cons**: Appearance, Position and Live keys become hard to discover; unlock needs the hidden menu or a hotkey; keyboard-session and live-keys specs must change.
- **Why not chosen**: hides real user features and widens the spec change.

### Alternative B: Keep the current flat menu and add the new items
- **Approach**: add Check for Updates, About and Welcome only.
- **Pros**: least work.
- **Cons**: about 25 flat lines; fails "trim menu to user-facing items".
- **Why not chosen**: does not meet the goal.

### Alternative C: Group by function (chosen)
- **Approach**: functional submenus as above.
- **Pros**: every feature stays, top level is short, grouping mirrors why the user opens the menu.
- **Cons**: one extra click for grouped items; menu tests move.
- **Why not chosen**: n/a, this is the chosen one.

## Agreed Approach

Alternative C, with a borderless transparent welcome and About cards instead of dialogs. It meets the issue's scope with the least spec churn and removes no feature.

## Key Decisions

- Menu grouped by function, 11 top-level lines, as drawn above (confirmed by the user).
- Welcome is one borderless, transparent-background card shown once, not a multi-step dialog (confirmed by the user).
- Update link only opens the Releases page; no network request by the app.
- About carries both licences and a way back to the welcome.
- No visible Advanced menu; diagnostics stay out of release builds.
- Out of scope (per issue): display modes, key visuals, legends, unlock logic, CI.

## Open Questions

None blocking. Wording of the welcome text is settled while writing the plan.
