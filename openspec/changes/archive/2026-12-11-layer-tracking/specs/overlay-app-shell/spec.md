## MODIFIED Requirements

### Requirement: Idle performance budget
With the ghost idle, with or without a cached layout shown, the app SHALL use under 30 MiB physical footprint and about 0 % CPU, and MUST run no timer, polling or animation while nothing changes. The only timer is the one-shot hold timer of a held layer-tap key (see `layer-tracking`), which exists solely while such a key awaits its threshold and so never while idle. Live mode with no key moving counts as idle for the main thread: it MUST stay at about 0 % CPU and publish nothing; the cost of the off-main polling thread is measured and reported, not budgeted to zero.

#### Scenario: No timers or animation when idle
- **WHEN** the ghost is idle and nothing changes
- **THEN** no `Timer`, `TimelineView` or running animation exists in the app (key-press effects and trackball code are removed)

#### Scenario: Idle footprint
- **WHEN** the built app idles for a minute with the ghost visible
- **THEN** `footprint <pid>` reports under 30 MiB and CPU is about 0 %

#### Scenario: Live idle footprint
- **WHEN** the app is live with no key moving for a minute
- **THEN** `footprint <pid>` reports under 30 MiB and the main thread is about 0 % CPU
