#!/usr/bin/env python3
"""Build the standalone TumanStore iOS app and package it as an IPA.

Called from patch_ipa.py on macOS runners (or manually):

  python3 ios/build_tumanstore.py --root . --version 0.1 --out-dir build

Output: build/Femboytt-TumanStore-<version>-iOS.ipa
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


def _run(cmd: list[str]) -> None:
    print("+ " + " ".join(cmd), flush=True)
    result = subprocess.run(cmd, check=False)
    if result.returncode != 0:
        raise RuntimeError("command failed (%d): %s" % (result.returncode, " ".join(cmd)))


def _icon_png(source: Path, size: int) -> bytes:
    from PIL import Image

    image = Image.open(source).convert("RGBA")
    background = Image.new("RGBA", image.size, (20, 16, 29, 255))
    background.alpha_composite(image)
    resized = background.convert("RGB").resize((size, size), Image.LANCZOS)
    buffer = io.BytesIO()
    resized.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def _info_plist(version: str) -> dict:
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
        "CFBundleVersion": "1",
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
        "CFBundleIcons": {
            "CFBundlePrimaryIcon": {
                "CFBundleIconFiles": icons,
            }
        },
    }


def _write_ipa(app_dir: Path, work_dir: Path, ipa_path: Path) -> None:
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


def build(project_root: Path, version: str = "0.1", out_dir: Path | None = None) -> Path:
    project_root = Path(project_root).resolve()
    src_dir = project_root / "ios" / "tumanstore"
    swift_files = sorted(src_dir.glob("*.swift"))
    if not swift_files:
        raise RuntimeError("no Swift sources found in %s" % src_dir)

    out_dir = Path(out_dir or (project_root / "build")).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    work_dir = out_dir / ("TumanStore-work-" + version)
    if work_dir.exists():
        shutil.rmtree(work_dir)
    app_dir = work_dir / "Payload" / "TumanStore.app"
    app_dir.mkdir(parents=True)

    sdk = subprocess.check_output(
        ["xcrun", "--sdk", "iphoneos", "--show-sdk-path"], text=True
    ).strip()
    binary = app_dir / "TumanStore"
    cmd = [
        "xcrun", "swiftc",
        "-sdk", sdk,
        "-target", "arm64-apple-ios15.0",
        "-parse-as-library",
        "-O",
        "-module-name", "TumanStore",
        "-framework", "UIKit",
        "-framework", "Foundation",
        "-framework", "CryptoKit",
        "-Xlinker", "-rpath", "-Xlinker", "@executable_path/Frameworks",
        "-o", str(binary),
    ] + [str(path) for path in swift_files]
    _run(cmd)
    os.chmod(binary, 0o755)

    assets = src_dir / "assets"
    if not assets.exists():
        assets = project_root / "tumanstore" / "assets"
    icon_source = assets / "tikunlimited_icon.png"
    if not icon_source.exists():
        icon_source = project_root / "ios" / "margyt_app_icon.png"
    icon_sizes = {
        "Icon60@2x.png": 120,
        "Icon60@3x.png": 180,
        "Icon76@2x.png": 152,
        "Icon76@3x.png": 228,
        "Icon83.5@2x.png": 167,
        "Icon1024.png": 1024,
        "app_icon.png": 256,
    }
    for name, size in icon_sizes.items():
        (app_dir / name).write_bytes(_icon_png(icon_source, size))
    frame_source = assets / "frame_glock_tech1.png"
    badge_source = assets / "verified_badge.png"
    if frame_source.exists():
        shutil.copyfile(frame_source, app_dir / "frame_glock_tech1.png")
    if badge_source.exists():
        shutil.copyfile(badge_source, app_dir / "verified_badge.png")
    (app_dir / "Info.plist").write_bytes(
        plistlib.dumps(_info_plist(version), fmt=plistlib.FMT_BINARY, sort_keys=False)
    )

    _run(["codesign", "--force", "--sign", "-", str(app_dir)])

    ipa_path = out_dir / ("Femboytt-TumanStore-%s-iOS.ipa" % version)
    _write_ipa(app_dir, work_dir, ipa_path)
    print("Wrote %s (%d bytes)" % (ipa_path, ipa_path.stat().st_size), flush=True)
    return ipa_path


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description="Build TumanStore iOS IPA")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    parser.add_argument("--version", default="0.1")
    parser.add_argument("--out-dir", default=None)
    args = parser.parse_args(argv)
    build(Path(args.root), args.version, Path(args.out_dir) if args.out_dir else None)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
