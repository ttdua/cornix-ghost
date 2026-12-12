## 1. Lighting rows and goldens

Blocked by: none

- [x] 1.1 Add `LightingLegendTests` with the 40-code golden list from the spec, the family scenarios, the non-fallback and non-destructive checks and the between-family fallbacks; see it fail
- [x] 1.2 Add `lightingRows` (four `family` calls) to `LegendTable.rows`
- [x] 1.3 Remove the 40 lighting codes from `pendingCodes` in `EntropyKeycodeCoverageTests`

## 2. Real fit check and PNG dump

Blocked by: 1

- [x] 2.1 Add a fit test over the 40 lighting codes using `KeyView.legendFits` at scales 0.6 and 1.0 (not truncated, own text, at most 4 characters per line)
- [x] 2.2 Factor the PNG dump into a shared helper and add `dumpLightingRow` writing `/tmp/lighting-legends/lighting-{0.6,1.0}.png`
- [x] 2.3 Run `swift build` (zero warnings) and `swift test`; render the lighting row with `CORNIX_DUMP_KEYS=1` and check every legend by eye at 0.6 and 1.0
