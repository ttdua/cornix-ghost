## Design Summary

Cornix Ghost today draws a cached layout but cannot talk to the keyboard: the cache is filled only by a debug fixture import. This change makes the app read the layout itself, over USB and Bluetooth, without unlock, and keep the cache fresh.

What the user sees:

- On every connect (and every reconnect) the cached layout for that keyboard appears at once; the app then re-reads the keyboard in the background and redraws only if the layout really differs.
- The menu shows the connection state (USB, Bluetooth, not connected, paused for Entropy), "Layout from <date>" when a cache exists, and a **Reload Layout** item that forces a refresh. Editing a key in the configurator and choosing Reload Layout shows the change.
- With no cache and no keyboard, the ghost says "No layout yet — connect the keyboard once".
- If several Vial boards are attached, the app follows the last-used keyboard, prefers one named "Cornix", and ignores other boards unless the Cornix is absent.
- The UI never freezes while the keyboard is read, including the roughly 2 s Bluetooth refresh.

Existing specified behaviour involved (`openspec/specs/`):

- `vial-layout-data`: the `VialLayout` model, its decode from definition JSON + keymap buffer, and `LayoutCache` (per-UID file plus last-used record). This change reuses them unchanged and only feeds them from the keyboard.
- `overlay-app-shell`: it states the app has "no keyboard communication; later capabilities add that". This change is that later capability, so that Purpose sentence is altered. It also fixes the ghost's placeholder behaviour for "no cache", which stays; only the placeholder text for "no layout and no keyboard" is added.
- `layout-view`: unchanged; it already draws whatever layout the model holds.

Scope boundaries are the issue's: no unlock, no matrix polling, no live keys.

## Alternatives Considered

### Alternative A: Follow the issue literally, no Entropy handling
- **Approach**: Open the keyboard whenever it is found; leave Entropy to a later change.
- **Pros**: Smallest change.
- **Cons**: Breaks the project rule "never touch the keyboard while Entropy runs"; Vial replies go to every reader, so replies can cross.
- **Why not chosen**: The rule is a standing constraint for every change.

### Alternative B: Full Entropy gate now
- **Approach**: Presence gate plus manual Pause/Resume, badge and lock-on-yield.
- **Pros**: Complete lifecycle in one place.
- **Cons**: Pulls in unlock-related work (lock on yield) and UI that the issue marks out of scope.
- **Why not chosen**: Larger than the issue, and the extra parts have no meaning before unlock exists.

### Alternative C: Minimal Entropy gate (chosen)
- **Approach**: While Entropy is running, do not open the device; show the cache and a "Paused — Entropy is open" status; reconnect and refresh when Entropy quits.
- **Pros**: Honours the standing rule at small cost.
- **Cons**: Slightly beyond the issue text; no manual Pause/Resume yet.
- **Why not chosen**: n/a, this is the agreed approach.

## Agreed Approach

Alternative C. The change delivers the keyboard connection, the layout read, the refresh-on-connect cache behaviour, the menu additions and a minimal Entropy gate. Manual Pause/Resume, the paused badge, unlock and polling stay for later changes.

## Key Decisions

1. **Entropy gate (minimal)**: Entropy running means the device is never opened and no HID traffic happens; the menu shows "Paused — Entropy is open" and the cache stays visible. When Entropy quits the app reconnects and re-reads the layout. This adds a requirement beyond the issue's text and is recorded as such.
2. **Hide when unplugged**: A new **Hide When Unplugged** menu toggle, stored in settings, default off. When on, the ghost is hidden while the state is "not connected" and returns on connect. "Paused for Entropy" does not count as unplugged. The user's own show/hide choice is not overwritten.
3. **"Layout from <date>"**: The date is the cache file's modification time. The file is written only when the layout changed, so the date means "when the layout last changed". The cache format and `VialLayout` stay as they are. Known consequence: a refresh that finds no change leaves the date as it was.
4. **Device choice**: last-used UID first, product "Cornix" preferred, other Vial boards ignored unless the Cornix is absent (as in the issue and design).

## Open Questions

None blocking. Timeouts, retry counts and reply-matching details are left to design.md and the builder, as docs/design.md allows.
