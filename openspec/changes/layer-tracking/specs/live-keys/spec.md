## MODIFIED Requirements

### Requirement: Highlight reset
All highlights MUST be cleared whenever live stops (lock, pause, yield, unplug, device switch, suspension), the layer tracker MUST be reset to base at the same time, and the diff baseline MUST be empty when polling resumes.

#### Scenario: Highlights cleared on pause
- **WHEN** a key is held and the session is paused
- **THEN** that key is no longer highlighted

#### Scenario: Resume baseline
- **WHEN** polling resumes after suspension
- **THEN** keys still held are published as pressed

#### Scenario: Tracker reset on pause
- **WHEN** layer 1 is tracked and the session is paused
- **THEN** layer 0 is shown and the tracker is at base
