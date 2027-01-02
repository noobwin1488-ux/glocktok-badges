#!/usr/bin/env python3
"""Local Linux build of the Objective-C TumanStore iOS app.

Requires the iOS SDK (Theos iPhoneOS16.5.sdk), clang-15, ld64.lld and ldid.
Produces build/Femboytt-TumanStore-<version>-iOS.ipa.
"""
from __future__ import annotations

import argparse
import io
import os
import plistlib
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path


def run(cmd):
    print("+ " + " ".join(str(x) for x in cmd), flush=True)
    result = subprocess.run([str(x) for x in cmd])
    if result.returncode != 0:
        raise RuntimeError("command failed: " + " ".join(str(x) for x in cmd))


def icon_png(source, size):
    from PIL import Image
    image = Image.open(source).convert("RGBA")
    background = Image.new("RGBA", image.size, (20, 16, 29, 255))
    background.alpha_composite(image)
    resized = background.convert("RGB").resize((size, size), Image.LANCZOS)
    buf = io.BytesIO()
    resized.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def info_plist(version):
    icons = ["Icon60", "Icon76", "Icon83.5", "Icon1024"]
    return {
        "CFBundleDevelopmentRegion": "ru",
        "CFBundleDisplayName": "TumanStore",
        "CFBundleName": "TumanStore",
        "CFBundleExecutable": "TumanStore",
        "CFBundleIdentifier": "xyz.tumanstore.ios",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundlePackageType": "APPL",
        "CFBundleShortVersionString": version,
        "CFBundleVersion": "2",
        "CFBundleSupportedPlatforms": ["iPhoneOS"],
        "LSRequiresIPhoneOS": True,
        "MinimumOSVersion": "15.0",
        "DTPlatformName": "iphoneos",
        "UIDeviceFamily": [1, 2],
        "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        "UILaunchScreen": {},
        "UIApplicationSupportsIndirectInputEvents": True,
        "ITSAppUsesNonExemptEncryption": False,
        "LSApplicationQueriesSchemes": ["snssdk1233", "tiktok", "musical_ly"],
        "CFBundleIconFiles": icons,
        "CFBundleIcons": {"CFBundlePrimaryIcon": {"CFBundleIconFiles": icons}},
    }


def write_ipa(app_dir, work_dir, ipa_path):
    tmp = ipa_path.with_name(ipa_path.name + ".part")
    with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_DEFLATED,
                         compresslevel=6, allowZip64=True) as archive:
        for file in sorted(app_dir.rglob("*")):
            if not file.is_file():
                continue
            rel = file.relative_to(work_dir).as_posix()
            info = zipfile.ZipInfo(rel, (2027, 1, 1, 0, 0, 0))
            info.create_system = 3
            if file.name == "TumanStore":
                info.compress_type = zipfile.ZIP_DEFLATED
                info.external_attr = (0o100755 << 16)
            elif file.suffix.lower() == ".png":
                info.compress_type = zipfile.ZIP_STORED
                info.external_attr = (0o100644 << 16)
            else:
                info.compress_type = zipfile.ZIP_DEFLATED
                info.external_attr = (0o100644 << 16)
            archive.writestr(info, file.read_bytes())
    os.replace(tmp, ipa_path)


def build(root, version, sdk, out_dir, clang="/usr/bin/clang-15",
          ld="/usr/bin/ld64.lld", ldid=""):
    root = Path(root).resolve()
    src = root / "ios" / "tumanstore-objc"
    out_dir = Path(out_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    work = out_dir / ("TumanStore-objc-work-" + version)
    if work.exists():
        shutil.rmtree(work)
    obj_dir = work / "obj"
    app_dir = work / "Payload" / "TumanStore.app"
    obj_dir.mkdir(parents=True)
    app_dir.mkdir(parents=True)

    sources = sorted(list(src.glob("*.m")) + list(src.glob("*.c")))
    objs = []
    for source in sources:
        obj = obj_dir / (source.stem + ".o")
        run([clang, "-target", "arm64-apple-ios15.0", "-isysroot", sdk,
             "-fobjc-arc", "-O2", "-c", "-o", obj, source])
        objs.append(obj)
    binary = app_dir / "TumanStore"
    run([ld, "-arch", "arm64", "-platform_version", "ios", "15.0", "16.5",
         "-execute", "-syslibroot", sdk, "-o", binary] + objs + [
             "-framework", "Foundation", "-framework", "UIKit",
             "-framework", "CoreGraphics", "-framework", "QuartzCore", "-lSystem"])
    os.chmod(binary, 0o755)
    if ldid:
        run([ldid, "-S", binary])

    assets = root / "ios" / "tumanstore" / "assets"
    icon_source = assets / "tikunlimited_icon.png"
    if not icon_source.exists():
        icon_source = root / "ios" / "margyt_app_icon.png"
    icons = {
        "Icon60@2x.png": 120,
        "Icon60@3x.png": 180,
        "Icon76@2x.png": 152,
        "Icon76@3x.png": 228,
        "Icon83.5@2x.png": 167,
        "Icon1024.png": 1024,
        "app_icon.png": 256,
    }
    for name, size in icons.items():
        (app_dir / name).write_bytes(icon_png(icon_source, size))
    for asset in ("frame_glock_tech1.png", "verified_badge.png"):
        source = assets / asset
        if source.exists():
            shutil.copyfile(source, app_dir / asset)
    (app_dir / "Info.plist").write_bytes(
        plistlib.dumps(info_plist(version), fmt=plistlib.FMT_BINARY, sort_keys=False))

    ipa = out_dir / ("Femboytt-TumanStore-%s-iOS.ipa" % version)
    write_ipa(app_dir, work, ipa)
    print("Wrote %s (%d bytes)" % (ipa, ipa.stat().st_size))
    return ipa


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    p.add_argument("--version", default="0.1")
    p.add_argument("--sdk", required=True)
    p.add_argument("--out-dir", default=None)
    p.add_argument("--clang", default="/usr/bin/clang-15")
    p.add_argument("--ld", default="/usr/bin/ld64.lld")
    p.add_argument("--ldid", default="")
    args = p.parse_args(argv)
    build(args.root, args.version, args.sdk,
          args.out_dir or os.path.join(args.root, "build"),
          args.clang, args.ld, args.ldid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
