#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

[[ $(uname -sm) == "Darwin arm64" ]] || { echo "Requires an Apple Silicon Mac." >&2; exit 1; }
export CARGO_TARGET_DIR="$PWD/target"
cargo build --locked --release -p rioterm --bin rio
version=$(cargo metadata --locked --no-deps --format-version 1 | jq -er '.packages[] | select(.name=="rioterm") | .version')

mkdir -p release
stage=$(mktemp -d "$PWD/release/.build.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/image/Rio.app"
mkdir -p "$stage/image"
ditto misc/osx/Rio.app "$app"
mkdir -p "$app/Contents/MacOS"
install -m 755 target/release/rio "$app/Contents/MacOS/rio"
make install-terminfo APP_EXTRAS_DIR="$app/Contents/Resources"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$version" "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ln -s /Applications "$stage/image/Applications"
name="Rio-$version-arm64.dmg"
hdiutil create -quiet -volname "Rio $version" -srcfolder "$stage/image" -format UDZO "$stage/$name"
hdiutil verify -quiet "$stage/$name"
mv "$stage/$name" "release/$name"
echo "release/$name"
