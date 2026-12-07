#!/bin/bash
set -euo pipefail
tool="${DEVELOPER_DIR:-$(xcode-select -p)}/../Applications/Icon Composer.app/Contents/Executables/ictool"
root=App/BitChord
for name in AppIconMonochrome AppIconGlassDark AppIconGlassClear AppIconGlassClearDark; do
    folder="$root/Assets.xcassets/AppIconPreviews/${name}Preview.imageset"
    # These tiles identify the chosen icon design in both Settings appearances.
    "$tool" "$root/$name.icon" --export-image --output-file "$folder/light.png" \
        --platform iOS --rendition Default --width 204 --height 204 --scale 1
    cp "$folder/light.png" "$folder/dark.png"
done
