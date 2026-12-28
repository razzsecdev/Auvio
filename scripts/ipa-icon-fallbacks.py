"""Complete and check the archived app's legacy iPhone and iPad alternate icons."""
import argparse
import plistlib
import struct
import subprocess
from pathlib import Path

NAMES = ("AppIconGlassDark", "AppIconGlassClear", "AppIconGlassClearDark", "AppIconMonochrome")
PREVIEWS = Path(__file__).resolve().parents[1] / "App/Auvio/Assets.xcassets/AppIconPreviews"

# iPad has its own CFBundleIcons table. It does not inherit iPhone entries.
# Each group specifies a filename suffix and the pixels needed at each scale.
SIZES = {
    "CFBundleIcons": (("60", ((2, 120), (3, 180))),),
    "CFBundleIcons~ipad": (("76", ((2, 152),)), ("Pro", ((2, 167),))),
}


def png_size(path):
    # actool also emits optimized PNGs with a CgBI chunk before IHDR.
    with path.open("rb") as file:
        header = file.read(64)
    offset = header.find(b"IHDR")
    if not header.startswith(b"\x89PNG\r\n\x1a\n") or offset < 0:
        raise ValueError(f"Invalid icon PNG: {path.name}")
    return struct.unpack_from(">II", header, offset + 4)


def matching_file(app, files, scale, pixels, suffix):
    for base in files:
        stem = base.removesuffix(".png")
        for variant in (suffix, "") if suffix else ("",):
            path = app / f"{stem}@{scale}x{variant}.png"
            if path.is_file() and png_size(path) == (pixels, pixels):
                return path
    return None


def check_icons(app, info, *, generate):
    for key, sizes in SIZES.items():
        suffix = "~ipad" if key.endswith("~ipad") else ""
        icons = info[key]["CFBundleAlternateIcons"]
        seen = {}
        for name in NAMES:
            files = icons[name].get("CFBundleIconFiles", [])
            for label, variants in sizes:
                base = f"{name}Legacy{label}"
                for scale, pixels in variants:
                    path = matching_file(app, files, scale, pixels, suffix)
                    if path is None and generate:
                        preview = PREVIEWS / f"{name}Preview.imageset/light.png"
                        output = app / f"{base}@{scale}x{suffix}.png"
                        subprocess.run(["sips", "-z", str(pixels), str(pixels), str(preview),
                                        "--out", str(output)], check=True)
                        if base not in files:
                            files.append(base)
                        icons[name]["CFBundleIconFiles"] = files
                        path = matching_file(app, files, scale, pixels, suffix)
                    if path is None:
                        raise ValueError(f"Missing {pixels}px icon for {key} / {name}")
                    data = path.read_bytes()
                    if data in seen:
                        raise ValueError(f"Duplicate {key} alternate icons: {name} and {seen[data]}")
                    seen[data] = name
        print(f"Verified {len(seen)} distinct {key} alternate icon files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=Path)
    parser.add_argument("--verify", action="store_true", help="Check the signed archive without writing")
    args = parser.parse_args()
    plist = args.app / "Info.plist"
    info = plistlib.loads(plist.read_bytes())
    check_icons(args.app, info, generate=not args.verify)
    if not args.verify:
        plist.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY))


if __name__ == "__main__":
    main()
