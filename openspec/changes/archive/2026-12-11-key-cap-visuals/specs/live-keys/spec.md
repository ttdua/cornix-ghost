## MODIFIED Requirements

### Requirement: Held-key highlight
A key whose matrix position is pressed SHALL be drawn with a press effect: a bloom and a soft drop shadow whose intensity grows with how long the key has been held, and after release a fade-out to rest. The intensity SHALL be `0.55 + 0.45 * easeOut(min(held / 0.6 s, 1))`, so it never decreases while held and is 1.0 from 0.6 s. After release it SHALL fall from the level reached as `level * (1 - age / 0.9 s)^1.6`, reaching 0 at 0.9 s; a press during a fade restarts from the base level. A held layer key SHALL glow in its target layer's colour. A press or release MUST change the press state of that key's position only; neighbours receive nothing except ripple pulses (see "Press ripple"). A key MAY animate only while it is held, fading or rippling (a pulse waiting for its delay counts as rippling); the effect MUST stop by itself when the last of these ends, and no timer or redraw MAY run while no key is held, fading or rippling. Keys with no matrix position in the layout (e.g. unmapped) are ignored. The intensity curve, fade schedule and ripple timing SHALL be pure functions of explicit times so they can be unit-tested without a clock.

#### Scenario: One key redraws
- **WHEN** one key is pressed with Ripples off while others are idle
- **THEN** only that position's press state changes and the other positions' observers receive no change

#### Scenario: Intensity grows with hold time
- **WHEN** a key has been held 0 s, 0.3 s and 0.6 s or longer
- **THEN** its press intensity is 0.55, a value strictly between 0.55 and 1.0, and 1.0

#### Scenario: Release
- **WHEN** the key is released
- **THEN** its highlight fades and is removed when the fade ends

#### Scenario: Fade after release
- **WHEN** a key is released at intensity 1.0
- **THEN** its intensity falls monotonically from 1.0 and is 0 at 0.9 s or later

#### Scenario: Release before full intensity
- **WHEN** a key is released after 0.3 s at intensity 0.8
- **THEN** its fade starts from 0.8, not from 1.0

#### Scenario: Re-press during fade
- **WHEN** a key is pressed again while fading
- **THEN** its intensity restarts at 0.55

#### Scenario: Idle does nothing
- **WHEN** no key is held, fading or rippling
- **THEN** no key overlay is animating and no timer or redraw is scheduled

#### Scenario: Held layer key colour
- **WHEN** a `MO(1)` key is held
- **THEN** its glow uses layer 1's colour

### Requirement: Highlight reset
All highlights MUST be cleared whenever live stops (lock, pause, yield, unplug, device switch, suspension), the layer tracker MUST be reset to base at the same time, and the diff baseline MUST be empty when polling resumes. Clearing SHALL also drop every glow, fade and pulse at once, with no fade-out, so no animation keeps running after live stops.

#### Scenario: Highlights cleared on pause
- **WHEN** a key is held and the session is paused
- **THEN** that key is no longer highlighted

#### Scenario: Resume baseline
- **WHEN** polling resumes after suspension
- **THEN** keys still held are published as pressed

#### Scenario: Tracker reset on pause
- **WHEN** layer 1 is tracked and the session is paused
- **THEN** layer 0 is shown and the tracker is at base

#### Scenario: No fade after reset
- **WHEN** a key is held with a pulse in flight and the session is paused
- **THEN** its glow, fade and pulses are gone at once and no animation is running

## ADDED Requirements

### Requirement: Press ripple
When the Ripples setting is on, a press SHALL send a soft wave to keys whose centre lies within 4 key units (inclusive) of the pressed key's centre. A key at centre distance `d` SHALL start its pulse `d / 7` seconds after the press, with peak strength `0.55 * (1 - d / 4 * 0.5)`, lasting 1.2 s from its start. Keys outside the reach MUST NOT be notified, and with Ripples off no pulse is created. At most the 4 most recent pulses per key are kept.

#### Scenario: Neighbour pulse timing
- **WHEN** a key is pressed and a neighbour is 2.1 key units away
- **THEN** the neighbour's pulse starts 0.3 s after the press

#### Scenario: Pulse strength falls with distance
- **WHEN** a key is pressed and neighbours are 1 and 4 key units away
- **THEN** the nearer pulse is stronger and neither exceeds 0.55

#### Scenario: Reach boundary
- **WHEN** a key is pressed and others are exactly 4 and 5 key units away
- **THEN** the first receives a pulse and the second receives none

#### Scenario: Ripples off
- **WHEN** the Ripples setting is off and a key is pressed
- **THEN** no neighbour receives a pulse

#### Scenario: Pulse cap
- **WHEN** five presses each send a pulse to the same neighbour
- **THEN** that neighbour keeps only the four most recent
