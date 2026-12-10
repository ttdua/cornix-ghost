## ADDED Requirements

### Requirement: Layout date
`LayoutCache` SHALL report the date of a stored layout as the modification time of its `layouts/<uid>.json` file, and nothing in the cache format or `VialLayout` SHALL carry it. The date therefore means when the layout was last saved; the session saves only a changed layout (see `keyboard-session`).

#### Scenario: Date of stored layout
- **WHEN** a layout is saved
- **THEN** the cache reports a date within a second of the save

#### Scenario: No file
- **WHEN** no layout is stored for the UID
- **THEN** the date is nil
