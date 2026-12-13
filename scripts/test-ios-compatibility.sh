#!/bin/bash
# Launch a simulator product without XCTest injection. Only delete the device we created.
set -euo pipefail
if [[ $# -lt 4 || $# -gt 5 ]]; then
    echo "Usage: $0 /path/to/Auvio.app 16.4 'iPhone 8 Plus' output-directory [--download]" >&2
    exit 2
fi
app=$1
version=$2
device=$3
output=$4
[[ -x "$app/Auvio" && "$version" =~ ^[0-9]+\.[0-9]+$ ]] || exit 2
bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
[[ "$bundle" == com.music.auvio ]] || exit 2
runtime="com.apple.CoreSimulator.SimRuntime.iOS-${version//./-}"
xcodebuild -version
xcrun simctl list runtimes
available() {
    xcrun simctl list runtimes -j | python3 -c '
import json, sys
sys.exit(not any(r["identifier"] == sys.argv[1] and r["isAvailable"]
                 for r in json.load(sys.stdin)["runtimes"]))
' "$runtime"
}
if ! available && [[ "${5:-}" == --download ]]; then
    xcodebuild -downloadPlatform iOS -buildVersion "$version" || echo "Checking installed runtimes again"
fi
if ! available; then
    echo "Cannot run the launch check. iOS $version is unavailable on this Mac." >&2
    exit 1
fi
type=$(xcrun simctl list devicetypes -j | python3 -c '
import json, sys
print(next(d["identifier"] for d in json.load(sys.stdin)["devicetypes"] if d["name"] == sys.argv[1]))
' "$device")
mkdir -p "$output"
udid=$(xcrun simctl create "Auvio $device $version" "$type" "$runtime")
cleanup() {
    xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
    xcrun simctl delete "$udid"
}
trap cleanup EXIT
echo "Launching Auvio on $device with iOS $version"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl install "$udid" "$app"
launch=$(xcrun simctl launch "$udid" "$bundle")
echo "$launch"
pid=${launch##*: }
[[ "$pid" =~ ^[0-9]+$ ]] || exit 1
sleep 12
if ! kill -0 "$pid" 2>/dev/null; then
    echo "Auvio exited during startup on iOS $version" >&2
    xcrun simctl spawn "$udid" log show --last 30s --predicate 'process == "Auvio"' --style compact | tail -100 || true
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
        find "$HOME/Library/Logs/DiagnosticReports" -name 'Auvio*.ips' -mmin -2 -exec cp {} "$output/" \;
    fi
    exit 1
fi
xcrun simctl io "$udid" screenshot "$output/iOS-$version.png"
kill -0 "$pid"
echo "Auvio is running on $device with iOS $version"
