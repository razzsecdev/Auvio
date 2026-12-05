"""Supply legacy iPhone icon files when actool emits only a named icon."""
import plistlib
import subprocess
import sys
from pathlib import Path

app = Path(sys.argv[1])
plist = app / "Info.plist"
info = plistlib.loads(plist.read_bytes())
icons = info.setdefault("CFBundleIcons", {}).setdefault("CFBundleAlternateIcons", {})
previews = Path("App/BitChord/Assets.xcassets/AppIconPreviews")
for name in ("AppIconGlassDark", "AppIconGlassClear", "AppIconGlassClearDark", "AppIconMonochrome"):
    icon = icons.setdefault(name, {})
    files = icon.setdefault("CFBundleIconFiles", [])
    if any(all((app / f"{Path(base).stem}@{scale}x.png").is_file() for scale in (2, 3)) for base in files):
        continue
    base = f"{name}Legacy60"
    for scale in (2, 3):
        size = str(60 * scale)
        subprocess.run(["sips", "-z", size, size, str(previews / f"{name}Preview.imageset/light.png"),
                        "--out", str(app / f"{base}@{scale}x.png")], check=True)
    files.append(base)
plist.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY))
