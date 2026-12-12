## Install

Download `cornix-ghost-<tag>-macos-arm64.zip` or `.dmg` below and move **Cornix Ghost.app** to `/Applications`. The build runs on Apple silicon Macs only.

### First launch (Gatekeeper)

This build is **ad-hoc signed** and is **not signed with a Developer ID or notarized**, so macOS blocks the first launch. Either:

- right-click the app in `/Applications` and choose **Open**, then confirm; or
- remove the quarantine attribute:

  ```sh
  xattr -dr com.apple.quarantine "/Applications/Cornix Ghost.app"
  ```

### Verify the download

Download the asset and its `.sha256` file into the same folder, then run:

```sh
shasum -a 256 -c cornix-ghost-<tag>-macos-arm64.zip.sha256
```
