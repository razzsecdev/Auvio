#!/bin/bash
set -euo pipefail
ipa=${1:?IPA required}
mode=${2:-standard}
[[ "$ipa" == *-NoPlugins.ipa ]] && mode=no-plugins
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "$ipa" "$tmp"
app="$tmp/Payload/Auvio.app"
check_product() {
  local bundle="$1" expected="$2"
  local info="$bundle/Info.plist"
  [[ $(plutil -extract CFBundleExecutable raw -o - "$info") == "$expected" ]]
  [[ $(plutil -extract CFBundleName raw -o - "$info") == "$expected" ]]
  [[ -x "$bundle/$expected" ]]
  echo "Verified $(basename "$bundle") executable: $expected"
}
check_product "$app" Auvio
python3 "$(dirname "$0")/ipa-icon-fallbacks.py" "$app" --verify
if [[ "$mode" == standard ]]; then
  codesign --verify --deep --strict "$app"
  for target in AuvioWidget AuvioShare; do
    check_product "$app/PlugIns/${target}Extension.appex" "${target}Extension"
  done
  for bundle in "$app" "$app"/PlugIns/*.appex; do
    codesign -d --entitlements :- "$bundle" 2>/dev/null | python3 -c '
import plistlib, sys
assert plistlib.loads(sys.stdin.buffer.read())["com.apple.security.application-groups"] == ["group.com.music.auvio"]
'
  done
elif [[ "$mode" == no-plugins ]]; then
  [[ ! -e "$app/PlugIns" && ! -e "$app/Watch" && ! -e "$app/_CodeSignature" ]]
  [[ -z $(find "$app" \( -name "*.appex" -o -name "*.app" -o -name embedded.mobileprovision \) -mindepth 1 -print) ]]
  exe=$(plutil -extract CFBundleExecutable raw -o - "$app/Info.plist")
  ldid -e "$app/$exe" > "$tmp/entitlements.plist"
  echo "NoPlugins binary entitlements:"
  cat "$tmp/entitlements.plist"
  python3 - "$tmp/entitlements.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], 'rb') as source:
    entitlements = plistlib.load(source)
assert not entitlements.keys() & {'com.apple.security.application-groups', 'aps-environment', 'com.apple.developer.siri'}
PY
else
  exit 2
fi
