## 1. Legends and symbols

Blocked by: none

- [ ] 1.1 Update `KeycodeLegendsTests` and `KeycodeGoldenTests` first: Del/Home/End/PgUp/PgDn text, `MO` empty face, `Tgl/To/Def/1x/Tap` text faces (specs: keycode-legends)
- [ ] 1.2 Make `KeycodeLegends` and `KeycodeTables` produce the new faces; drop the nav and delete entries from `systemIcons`; change the `0x4C` text to `Del`
- [ ] 1.3 Remove the eleven unused `KeyIcon` cases, their labels and `KeyIconSymbol` names; update `LayerResolverTests.iconSymbolsExist`

## 2. Resolver and prompt

Blocked by: 1

- [ ] 2.1 Test and implement: `LayerResolver` gives no caption to `MO`; the other layer ops keep the layer-name caption
- [ ] 2.2 Check `UnlockPromptTests` still describes real behaviour (an `MO` key falls back to `row,col`); adjust expectations

## 3. Verification on the fixture

Blocked by: 2

- [ ] 3.1 Render all fixture layers at scales 0.6 and 1.0 and confirm `PgUp`, `PgDn`, `Home`, `End`, `Del` and the layer words are readable without hitting the minimum scale
- [ ] 3.2 Run `swift build` (zero warnings) and `swift test`
