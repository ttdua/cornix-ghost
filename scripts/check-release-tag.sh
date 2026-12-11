#!/usr/bin/env bash
# Validates a release tag against the app version and prints GitHub Actions outputs.
#
#   scripts/check-release-tag.sh <tag> <app-version>
#
# On success prints `version=<tag without v>` and `prerelease=<true|false>`, one per line.
# The tag's X.Y.Z base must equal <app-version>; any suffix after `-` marks a pre-release.
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: $0 <tag> <app-version>" >&2
  exit 1
fi

TAG="$1"
APP_VERSION="$2"

# Numeric parts: no leading zeros. No build metadata (`+`).
TAG_PATTERN='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?$'
if [[ ! "$TAG" =~ $TAG_PATTERN ]]; then
  echo "error: tag '$TAG' must match vX.Y.Z or vX.Y.Z-prerelease with no leading zeros" >&2
  exit 1
fi

VERSION="${TAG#v}"
BASE="${VERSION%%-*}"
if [[ "$BASE" != "$APP_VERSION" ]]; then
  echo "error: tag base '$BASE' does not match CFBundleShortVersionString '$APP_VERSION'" >&2
  exit 1
fi

if [[ "$VERSION" == *-* ]]; then
  PRERELEASE=true
else
  PRERELEASE=false
fi

echo "version=$VERSION"
echo "prerelease=$PRERELEASE"
