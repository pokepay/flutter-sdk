#!/usr/bin/env bash
# ios/backend/Sources を pokepay/ios-sdk の指定タグから再同期する。
#
#   ./tool/sync_ios_sdk.sh 2.4.0 [/path/to/ios-sdk]
#
# ネイティブ iOS SDK は CocoaPods trunk が read-only になったため pod ではなく
# ソース vendoring で取り込んでいる。詳細は doc/native-source-vendoring.md。
set -euo pipefail

TAG="${1:-}"
SDK_REPO="${2:-${IOS_SDK_REPO:-../ios-sdk}}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST_PARENT="$ROOT/ios/backend"
DEST="$DEST_PARENT/Sources"

if [ -z "$TAG" ]; then
  echo "usage: $0 <ios-sdk-tag> [path-to-ios-sdk-checkout]" >&2
  exit 1
fi
if [ ! -d "$SDK_REPO/.git" ]; then
  echo "error: '$SDK_REPO' is not a git checkout of pokepay/ios-sdk" >&2
  exit 1
fi
if ! git -C "$SDK_REPO" rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  echo "error: tag '$TAG' not found in $SDK_REPO (run: git -C $SDK_REPO fetch --tags)" >&2
  exit 1
fi

rm -rf "${DEST:?DEST must not be empty}"
mkdir -p "$DEST_PARENT"
git -C "$SDK_REPO" archive "$TAG" Sources | tar -x -C "$DEST_PARENT"

VERSION="$(sed -n 's/.*SDKVersion: String = "\(.*\)".*/\1/p' "$DEST/Pokepay/SDKVersion.swift")"
echo "vendored pokepay/ios-sdk $TAG (SDKVersion=$VERSION) -> ios/backend/Sources"
if [ "$VERSION" != "$TAG" ]; then
  echo "warning: tag '$TAG' but SDKVersion.swift says '$VERSION'" >&2
fi
echo "next: review the diff, then run  dart tool/check_native_links.dart"
