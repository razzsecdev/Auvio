#!/bin/bash
set -euo pipefail
app=${1:?compiled app required}
output=${2:?output directory required}
command -v ldid >/dev/null || { echo "Install ldid with brew install ldid" >&2; exit 1; }
version=$(plutil -extract CFBundleShortVersionString raw -o - "$app/Info.plist")
[[ "$version" =~ ^[0-9]+(\.[0-9]+)*$ ]]
[[ $(plutil -extract MinimumOSVersion raw -o - "$app/Info.plist") == 16.0 ]]
mkdir -p "$output"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
bundle="$stage/Payload/Auvio.app"
ditto "$app" "$bundle"
python3 scripts/ipa-icon-fallbacks.py "$bundle"

while IFS= read -r -d '' fw; do
  codesign --force --sign - --timestamp=none "$fw"
done < <(find "$bundle" -depth -type d -name '*.framework' -print0)
for target in BitChordWidget BitChordShare; do
  codesign --force --sign - --timestamp=none --entitlements "App/Config/$target.entitlements" "$bundle/PlugIns/${target}Extension.appex"
done
codesign --force --sign - --timestamp=none --entitlements App/Config/BitChord.entitlements "$bundle"

package() {
  local file="$output/Auvio-$version$1.ipa"
  (cd "$stage" && zip -q -r -y - Payload) > "$stage/archive.ipa"
  bash scripts/verify-ipa.sh "$stage/archive.ipa" "$2"
  mv "$stage/archive.ipa" "$file"
  echo "$file ($(wc -c < "$file") bytes)"
}

package "" standard
exe="$bundle/$(plutil -extract CFBundleExecutable raw -o - "$bundle/Info.plist")"
ldid -e "$exe" > "$stage/original.plist"
python3 - "$stage/original.plist" "$stage/clean.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], 'rb') as source:
    entitlements = plistlib.load(source)
for key in ('com.apple.security.application-groups', 'aps-environment', 'com.apple.developer.siri'):
    entitlements.pop(key, None)
with open(sys.argv[2], 'wb') as dest:
    plistlib.dump(entitlements, dest)
PY
echo "Removing embedded extensions and Watch apps:"
for embedded in "$bundle/PlugIns" "$bundle/Watch"; do
  if [[ -d "$embedded" ]]; then
    find "$embedded" -mindepth 1 -maxdepth 1 -print
    rm -rf "$embedded"
  fi
done
rm -rf "$bundle/_CodeSignature"
find "$bundle" -name embedded.mobileprovision -delete
ldid -S"$stage/clean.plist" "$exe"
package "-NoPlugins" no-plugins
