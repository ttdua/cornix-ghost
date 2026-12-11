# vial-protocol Specification

## Purpose

Raw HID transport to a Vial keyboard (discovery, non-exclusive open, one request in flight, timeouts) and the read-only Vial client that reads the keyboard UID, definition and keymap without unlock.

## Requirements

### Requirement: Raw HID transport
`VialTransport` SHALL find raw HID devices with usage page `0xFF60` and usage `0x61`, open them non-exclusively, exchange 32-byte reports, report the transport (USB or Bluetooth) and report plug and unplug events. All HID I/O MUST run off the main thread. At most one request SHALL be in flight; `exchange` MUST fail with a timeout error if no reply arrives within its timeout, and a later request MUST still work afterwards.

#### Scenario: One request at a time
- **WHEN** two exchanges are started at once on a fake device
- **THEN** the second request is sent only after the first reply (or timeout)

#### Scenario: Timeout
- **WHEN** the device does not reply within the timeout passed to `exchange`
- **THEN** `exchange` throws a timeout error and the next exchange is sent normally

#### Scenario: Stale reply discarded
- **WHEN** a reply arrives after its request timed out and a new exchange is in flight
- **THEN** that stale report is not returned as the new exchange's answer; the new exchange returns the report that follows its own send

#### Scenario: Discovery filter and transport
- **WHEN** devices are enumerated
- **THEN** only devices with usage page `0xFF60` and usage `0x61` are listed, each opened non-exclusively and tagged USB or Bluetooth from the IOKit transport property

#### Scenario: Unplug
- **WHEN** the device disappears
- **THEN** a pending exchange fails and an unplug event is reported

#### Scenario: Main thread free
- **WHEN** an exchange runs
- **THEN** device callbacks and writes happen on the transport's own queue, not the main thread

### Requirement: Vial command encoding
`VialProtocol` SHALL encode, as pure functions, the commands keyboard ID (`FE 00`), definition size (`FE 01`), definition block n (`FE 02` plus n as little-endian `UInt32`), layer count (`11`) and keymap read (`12`, big-endian offset, length at most 28), each padded to 32 bytes.

#### Scenario: Definition block
- **WHEN** block 258 is encoded
- **THEN** the bytes are `FE 02 02 01 00 00` followed by zeros to 32 bytes

#### Scenario: Keymap read
- **WHEN** offset 56, length 28 is encoded
- **THEN** the bytes are `12 00 38 1C` followed by zeros to 32 bytes

### Requirement: Keyboard ID and UID parsing
`VialProtocol` SHALL parse the `FE 00` reply into the Vial protocol version (little-endian `UInt32` at bytes 0–3) and the UID as lowercase hex of bytes 4–11 in reverse order. A reply shorter than 12 bytes MUST fail with an error.

#### Scenario: Cornix UID
- **WHEN** a reply is `06 00 00 00 b9 bc 09 b2 9d 37 4c ea` followed by zeros
- **THEN** the parsed version is 6 and the UID is `ea4c379db209bcb9`

#### Scenario: Short reply
- **WHEN** the reply has 11 bytes
- **THEN** parsing throws

### Requirement: Definition read and decode
`VialClient` SHALL read the definition size, fetch 32-byte blocks until the size is reached, truncate the last block to the size, and decode the LZMA data with `Compression` into definition JSON. Bad compressed data MUST fail with an error, not produce partial output.

#### Scenario: Captured definition
- **WHEN** the captured compressed definition is reassembled from 32-byte blocks and decoded
- **THEN** the result equals `spike/fixtures/cornix-vial-definition.json`

#### Scenario: Corrupt data
- **WHEN** the compressed bytes are garbage
- **THEN** decoding throws

### Requirement: Keymap read
`VialProtocol` SHALL parse the layer count from the `11` reply (byte 1) and the matrix rows and columns from the definition JSON. `VialClient` SHALL read the layer count with `11`, then the keymap buffer (`layers × rows × cols × 2` bytes) in chunks of at most 28 bytes with `12`, and pass it to `VialLayout.decode`, giving `[layer][row][col]`.

#### Scenario: Fixture keymap
- **WHEN** a fake device serves `spike/fixtures/cornix-keymap.bin` in 28-byte chunks
- **THEN** the client's keymap equals the fixture decoded to `[layer][row][col]`

#### Scenario: Failed chunk
- **WHEN** one chunk read times out
- **THEN** the client throws and returns no partial layout

### Requirement: No writes to the keymap
The app MUST NOT send any command that writes the keymap. Besides the read commands above it MAY send only the unlock commands (`FE 05`, `FE 06`, `FE 07`, `FE 08`) and the matrix read (`02 03`); a full layout read MUST send only read commands.

#### Scenario: Command set
- **WHEN** a full layout read runs against a fake device
- **THEN** every sent report begins with `FE 00`, `FE 01`, `FE 02`, `11` or `12`

#### Scenario: Live commands
- **WHEN** unlock, polling and lock run against a fake device
- **THEN** every sent report begins with `FE 05`, `FE 06`, `FE 07`, `FE 08` or `02 03`, and none begins with a keymap write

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
