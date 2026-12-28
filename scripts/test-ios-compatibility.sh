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
xcrun simctl ui "$udid" appearance light
# The 18.5 simulator has the Swift WebKit overlay in its OS cryptex.
# https://bugs.webkit.org/show_bug.cgi?id=293831
# Set the fallback on this simulated process only. Other runtimes use normal lookup.
# Fresh installs use the Dark preference. Exercise System appearance in this
# process only, so the two screenshots reflect the live change made below.
launch_app() {
    local args=("$udid" "$bundle" -theme_mode SYSTEM)
    if [[ "$version" == 18.5 ]]; then
        local root overlay
        root=$(xcrun simctl list runtimes -j | python3 -c '
import json, os, sys
r = next(r for r in json.load(sys.stdin)["runtimes"] if r["identifier"] == sys.argv[1])
print(r.get("runtimeRoot") or os.path.join(r["bundlePath"], "Contents/Resources/RuntimeRoot"))
' "$runtime")
        overlay="$root/System/Cryptexes/OS/usr/lib/swift"
        if [[ ! -f "$root/usr/lib/swift/libswiftWebKit.dylib" && -f "$overlay/libswiftWebKit.dylib" ]]; then
            echo "Using the iOS 18.5 simulator WebKit overlay at $overlay" >&2
            SIMCTL_CHILD_DYLD_FALLBACK_LIBRARY_PATH="$overlay" xcrun simctl launch "${args[@]}"
            return
        fi
    fi
    xcrun simctl launch "${args[@]}"
}
launch=$(launch_app)
echo "$launch"
pid=${launch##*: }
[[ "$pid" =~ ^[0-9]+$ ]] || exit 1
check_running() {
    if ! kill -0 "$pid" 2>/dev/null; then
        echo "Auvio exited on iOS $version ($1)" >&2
        xcrun simctl spawn "$udid" log show --last 30s --predicate 'process == "Auvio"' --style compact | tail -100 || true
        if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
            # ReportCrash may finish after the process has gone away.
            for attempt in {1..10}; do
                find "$HOME/Library/Logs/DiagnosticReports" -name 'Auvio*.ips' -mmin -2 -exec cp {} "$output/" \;
                if compgen -G "$output/Auvio*.ips" >/dev/null; then break; fi
                sleep 2
            done
        fi
        exit 1
    fi
}

sleep 12
check_running "light launch"
xcrun simctl io "$udid" screenshot "$output/iOS-$version.png"
# Switch system appearance on the running app, keeping the same process and
# the original light screenshot name for existing release tooling.
xcrun simctl ui "$udid" appearance dark
light="$output/iOS-$version.png"
dark="$output/iOS-$version-dark.png"
# On a busy simulator the previous frame can still be visible after the switch.
for delay in 3 3 6; do
    sleep "$delay"
    check_running "dark appearance"
    xcrun simctl io "$udid" screenshot "$dark"
    if [[ -s "$light" && -s "$dark" ]] && ! cmp -s "$light" "$dark"; then
        check_running "after capture"
        break
    fi
done
if [[ ! -s "$light" || ! -s "$dark" ]] || cmp -s "$light" "$dark"; then
    echo "Missing or identical light and dark frames on iOS $version" >&2
    exit 1
fi
echo "Auvio stayed running on $device with iOS $version through the appearance change"
