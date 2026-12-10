## ADDED Requirements

### Requirement: Unlock and matrix command encoding
`VialProtocol` SHALL encode, as pure functions padded to 32 bytes, unlock status (`FE 05`), unlock start (`FE 06`), unlock poll (`FE 07`), lock (`FE 08`) and matrix state (`02 03`).

#### Scenario: Unlock status, start and poll
- **WHEN** `FE 05`, `FE 06` and `FE 07` are encoded
- **THEN** each is `FE` and its second byte followed by zeros to 32 bytes

#### Scenario: Lock command
- **WHEN** the lock command is encoded
- **THEN** the bytes are `FE 08` followed by zeros to 32 bytes

#### Scenario: Matrix reply matching
- **WHEN** a stale `FE xx` report arrives while a matrix request is in flight
- **THEN** it is not accepted as the matrix reply; only a report starting `02 03` is

#### Scenario: Matrix command
- **WHEN** the matrix command is encoded
- **THEN** the bytes are `02 03` followed by zeros to 32 bytes

## MODIFIED Requirements

### Requirement: No writes to the keymap
The app MUST NOT send any command that writes the keymap. Besides the read commands above it MAY send only the unlock commands (`FE 05`, `FE 06`, `FE 07`, `FE 08`) and the matrix read (`02 03`); a full layout read MUST send only read commands.

#### Scenario: Command set
- **WHEN** a full layout read runs against a fake device
- **THEN** every sent report begins with `FE 00`, `FE 01`, `FE 02`, `11` or `12`

#### Scenario: Live commands
- **WHEN** unlock, polling and lock run against a fake device
- **THEN** every sent report begins with `FE 05`, `FE 06`, `FE 07`, `FE 08` or `02 03`, and none begins with a keymap write
