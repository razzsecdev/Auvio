#!/bin/bash
set -euo pipefail
tool="${DEVELOPER_DIR:-$(xcode-select -p)}/../Applications/Icon Composer.app/Contents/Executables/ictool"
root=App/BitChord
for name in AppIconMonochrome AppIconGlassDark AppIconGlassClear AppIconGlassClearDark; do
    folder="$root/Assets.xcassets/AppIconPreviews/${name}Preview.imageset"
    for style in light dark; do
        rendition=Default
        if [[ "$style" == dark ]]; then rendition=Dark; fi
        "$tool" "$root/$name.icon" --export-image --output-file "$folder/$style.png" \
            --platform iOS --rendition "$rendition" --width 204 --height 204 --scale 1
    done
done
