## ADDED Requirements

### Requirement: Lighting keycode legends
The 40 QMK lighting keycodes `0x7800-0x7806` (backlight), `0x7820-0x7833` (underglow and its presets) and `0x7840-0x784C` (RGB Matrix) SHALL have a legend whose face names the light and whose caption names the action, never as hex. The face SHALL be `BL` for backlight, `RGB` for underglow and its presets, and `RM` for RGB Matrix. The caption SHALL be `On`, `Off` and `Tog` for on, off and toggle; `-` and `+` for backlight brightness down and up; `Step` for `BL_STEP` and `Brth` for `BL_BRTG`; `Next` and `Prev` for the next and previous mode (`RGB_MOD`, `RGB_RMOD`, `RM_NEXT`, `RM_PREV`); `H+`, `H-`, `S+`, `S-`, `V+`, `V-` for hue, saturation and value up and down; `Sp+` and `Sp-` for speed up and down; and, for the presets `RGB_M_P` to `RGB_M_T`, the preset name `Pln`, `Brth`, `Rain`, `Swrl`, `Snak`, `Knit`, `Xms`, `Grad`, `Test`. Every text line SHALL be at most 4 characters and the view SHALL draw each face line and caption of these legends whole, without truncation and without a short form, at scale 0.6 and 1.0. Lighting keys SHALL NOT be flagged destructive. Codes between the families (`0x7807-0x781F`, `0x7834-0x783F`) and `0x784D-0x7BFF` SHALL keep the hex fallback. The golden list of all 40 codes below is normative.

| Code | Face | Caption | Code | Face | Caption |
|---|---|---|---|---|---|
| `0x7800` | `BL` | `On` | `0x782E` | `RGB` | `Swrl` |
| `0x7801` | `BL` | `Off` | `0x782F` | `RGB` | `Snak` |
| `0x7802` | `BL` | `Tog` | `0x7830` | `RGB` | `Knit` |
| `0x7803` | `BL` | `-` | `0x7831` | `RGB` | `Xms` |
| `0x7804` | `BL` | `+` | `0x7832` | `RGB` | `Grad` |
| `0x7805` | `BL` | `Step` | `0x7833` | `RGB` | `Test` |
| `0x7806` | `BL` | `Brth` | `0x7840` | `RM` | `On` |
| `0x7820` | `RGB` | `Tog` | `0x7841` | `RM` | `Off` |
| `0x7821` | `RGB` | `Next` | `0x7842` | `RM` | `Tog` |
| `0x7822` | `RGB` | `Prev` | `0x7843` | `RM` | `Next` |
| `0x7823` | `RGB` | `H+` | `0x7844` | `RM` | `Prev` |
| `0x7824` | `RGB` | `H-` | `0x7845` | `RM` | `H+` |
| `0x7825` | `RGB` | `S+` | `0x7846` | `RM` | `H-` |
| `0x7826` | `RGB` | `S-` | `0x7847` | `RM` | `S+` |
| `0x7827` | `RGB` | `V+` | `0x7848` | `RM` | `S-` |
| `0x7828` | `RGB` | `V-` | `0x7849` | `RM` | `V+` |
| `0x7829` | `RGB` | `Sp+` | `0x784A` | `RM` | `V-` |
| `0x782A` | `RGB` | `Sp-` | `0x784B` | `RM` | `Sp+` |
| `0x782B` | `RGB` | `Pln` | `0x784C` | `RM` | `Sp-` |
| `0x782C` | `RGB` | `Brth` | | | |
| `0x782D` | `RGB` | `Rain` | | | |

#### Scenario: Backlight legends
- **WHEN** `0x7800` to `0x7806` are mapped
- **THEN** the face is `BL` and the captions are `On`, `Off`, `Tog`, `-`, `+`, `Step` and `Brth`

#### Scenario: Underglow controls
- **WHEN** `0x7820`, `0x7821`, `0x7822`, `0x7829` and `0x782A` are mapped
- **THEN** the face is `RGB` and the captions are `Tog`, `Next`, `Prev`, `Sp+` and `Sp-`

#### Scenario: Underglow presets
- **WHEN** `0x782B` to `0x7833` are mapped
- **THEN** the face is `RGB` and the captions are `Pln`, `Brth`, `Rain`, `Swrl`, `Snak`, `Knit`, `Xms`, `Grad` and `Test`

#### Scenario: RGB Matrix legends
- **WHEN** `0x7840`, `0x7843`, `0x7845` and `0x784C` are mapped
- **THEN** the face is `RM` and the captions are `On`, `Next`, `H+` and `Sp-`

#### Scenario: Every lighting code has its legend
- **WHEN** each of the 40 lighting codes is mapped
- **THEN** its face and caption equal the entry of a checked-in golden list of all 40 codes that follows the requirement text, and none is a fallback or has `isDestructive` set

#### Scenario: Codes between the families
- **WHEN** `0x7807`, `0x781F`, `0x7834`, `0x783F` and `0x784D` are mapped
- **THEN** each legend is its hex form flagged as fallback

#### Scenario: Lighting legends drawn whole
- **WHEN** each lighting legend is fitted to a 1u key at scale 0.6 and at scale 1.0 the way the view fits it (`KeyView.legendFits`, `unit = round(34 * scale)`)
- **THEN** every face line and the caption have at most 4 characters, are not truncated, and keep their own text rather than a short form

#### Scenario: Lighting codes leave the pending list
- **WHEN** the Entropy coverage test runs
- **THEN** no lighting code is in its pending list and none of the 40 resolves to the hex fallback
