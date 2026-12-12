# Releasing

Releases are built by `.github/workflows/release.yml` when a `v*` tag is pushed. The workflow runs preflight,
builds an arm64-only ad-hoc signed app, packages a zip and a dmg with `.sha256` files, and publishes a GitHub Release.

## Cut a release

1. Set `CFBundleShortVersionString` in `Resources/Info.plist` to the release version, e.g. `0.1.0`. Merge to `main`
   through a pull request; `ci-ok` must pass.
2. Tag the merged commit with `v` plus the version. Use `vX.Y.Z` for a release or `vX.Y.Z-rc.N` for a pre-release:

   ```sh
   git switch main && git pull
   git tag vX.Y.Z[-rc.N]
   git push origin vX.Y.Z[-rc.N]
   ```

3. The tag's `X.Y.Z` base must equal the plist version, or preflight fails before any build. A tag with a suffix
   (`-rc.N`) is published as a pre-release.
4. Follow the run: `gh run watch` or the Actions tab. Preflight runs `swift test` with warnings as errors, then
   the build job builds, checks architectures, the signature and the built version, tests the release scripts and
   packages. The publish job checks the asset set, then creates a draft release, uploads the assets and publishes.

## Recovery

- **Run failed before publish:** fix the cause, then **Re-run failed jobs**. A draft left by an earlier run is found
  by the lookup and completed; no second release is created.
- **Already published, assets wrong:** re-run the workflow. Assets are replaced in place (`--clobber`); the
  pre-release flag is updated and the existing notes are kept. Expect a short window where an asset is stale.
- **Wrong tag:** delete the release and the tag (`gh release delete <tag> --yes`, `git push origin :refs/tags/<tag>`),
  then tag again.

## Notarization hook

`.github/workflows/release.yml`, job `build`, step `NOTARIZATION HOOK`. The step is disabled (`if: github.ref_name == ''`)
and references no secret. To enable Developer ID notarization, add the signing and notarization steps there, before
packaging, and set these repository secrets:

- `APPLE_DEVELOPER_ID_CERT`: Developer ID Application certificate (signing).
- `APPLE_NOTARY_*`: `notarytool` credentials (for example the Apple ID, team ID and app-specific password).

## Required check

In the repository branch protection for `main`, require the status check `ci-ok`. It is the only CI check
intended as required; it passes when every job succeeded or was skipped.

## Known limits

- The app is ad-hoc signed, not Developer ID signed or notarized. macOS Gatekeeper blocks the first launch; the
  release notes and the README describe the workaround.
- Downloads from a private repository need a logged-in GitHub session.

Known CI follow-ups: [#24](https://github.com/ttdua/cornix-ghost/issues/24), [#25](https://github.com/ttdua/cornix-ghost/issues/25), [#26](https://github.com/ttdua/cornix-ghost/issues/26).
