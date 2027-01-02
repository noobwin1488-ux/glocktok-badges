#!/usr/bin/env python3
"""Patch a decrypted TikTok IPA into Femboytt.

  python3 patch_ipa.py --ipa tiktok.ipa --dylib Femboytt.dylib \
      --icon margyt_app_icon.png --out Femboytt-48.3.0.ipa

What it changes:
  * adds LC_LOAD_DYLIB @executable_path/Frameworks/Femboytt.dylib to the main
    executable (uses the free padding before the first section);
  * adds Frameworks/Femboytt.dylib and the icon files;
  * renames the app to Femboytt in Info.plist and localized InfoPlist.strings;
  * points the primary icon at the new loose icon files and replaces the old
    loose icon PNGs.

Signing is not done here: the resulting IPA has to be signed with the user's
certificate (Sideloadly/AltStore/ESign) or ldid/TrollStore. The workflow does
an ad-hoc ldid/codesign pass when available.
"""
from __future__ import annotations

import argparse
import copy
import io
import os
import plistlib
import re
import struct
import sys
import zipfile

APP_PREFIX = "Payload/TikTok.app/"
DYLIB_INSTALL_PATH = "@executable_path/Frameworks/Femboytt.dylib"
DYLIB_ENTRY = APP_PREFIX + "Frameworks/Femboytt.dylib"
MAIN_ENTRY = APP_PREFIX + "TikTok"
INFO_ENTRY = APP_PREFIX + "Info.plist"


def _align8(value: int) -> int:
    return (value + 7) & ~7


def check_femboytt_dylib(data: bytes) -> None:
    if len(data) < 32:
        raise SystemExit("Femboytt.dylib is empty or truncated")
    magic = struct.unpack_from("<I", data, 0)[0]
    if magic != 0xFEEDFACF:
        raise SystemExit("Femboytt.dylib is not a 64-bit Mach-O (magic %#x)" % magic)
    cputype = struct.unpack_from("<I", data, 4)[0]
    if cputype != 0x0100000C:
        raise SystemExit("Femboytt.dylib must be arm64 (cputype %#x)" % cputype)


def inject_load_dylib(data: bytes, install_path: str) -> bytes:
    magic, cputype, cpusubtype, filetype, ncmds, sizeofcmds, flags, reserved = struct.unpack_from(
        "<IiiIIIII", data, 0
    )
    if magic != 0xFEEDFACF:
        raise SystemExit("main executable is not a 64-bit Mach-O")
    if filetype != 2:
        raise SystemExit("main executable is not MH_EXECUTE")
    header_end = 32 + sizeofcmds

    # Already injected?
    off = 32
    first_section_offset = None
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmdsize < 8 or off + cmdsize > len(data):
            raise SystemExit("broken load command table")
        if cmd in (0x0C, 0x18, 0x1F, 0x20):
            name_off = struct.unpack_from("<I", data, off + 8)[0]
            name = data[off + name_off:off + cmdsize].split(b"\0", 1)[0].decode("utf-8", "replace")
            if name == install_path or name.endswith("/Femboytt.dylib"):
                return data
        elif cmd == 0x19:  # LC_SEGMENT_64
            nsects = struct.unpack_from("<I", data, off + 64)[0]
            sec = off + 72
            for _ in range(nsects):
                sec_offset = struct.unpack_from("<I", data, sec + 48)[0]
                sec_size = struct.unpack_from("<Q", data, sec + 40)[0]
                if sec_size > 0 and sec_offset > 0:
                    if first_section_offset is None or sec_offset < first_section_offset:
                        first_section_offset = sec_offset
                sec += 80
        off += cmdsize

    path_bytes = install_path.encode("utf-8") + b"\0"
    cmdsize = _align8(24 + len(path_bytes))
    command = struct.pack(
        "<IIIIII",
        0x0C,            # LC_LOAD_DYLIB
        cmdsize,
        24,              # name offset
        2,               # timestamp
        0x00010000,      # current_version 1.0.0
        0x00010000,      # compatibility_version 1.0.0
    ) + path_bytes + b"\0" * (cmdsize - 24 - len(path_bytes))

    limit = first_section_offset if first_section_offset else len(data)
    if header_end + cmdsize > limit:
        raise SystemExit(
            "main executable has no room for another load command "
            "(need %d bytes, room %d)" % (cmdsize, max(0, limit - header_end))
        )
    if any(data[header_end:header_end + cmdsize]):
        raise SystemExit("padding after load commands is not zero; refusing to overwrite")

    out = bytearray(data)
    out[header_end:header_end + cmdsize] = command
    struct.pack_into("<II", out, 16, ncmds + 1, sizeofcmds + cmdsize)
    return bytes(out)


def resized_png(source_path: str, size: int) -> bytes:
    try:
        from PIL import Image
    except ImportError:
        raise SystemExit("Pillow is required for icon generation (pip install pillow)")
    image = Image.open(source_path).convert("RGBA")
    image = image.resize((size, size), Image.LANCZOS)
    buffer = io.BytesIO()
    image.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


ALT_ICON_NAMES = ["FemboyttAlt%02d" % i for i in range(1, 11)]


def patch_info_plist(data: bytes, alt_icons: bool = True) -> bytes:
    info = plistlib.loads(data)
    info["CFBundleDisplayName"] = "Femboytt"
    info["CFBundleName"] = "Femboytt"
    primary = {"CFBundleIconFiles": ["FemboyttIcon", "FemboyttIcon76"], "CFBundleIconName": "FemboyttIcon"}
    icons = {"CFBundlePrimaryIcon": primary}
    icons_ipad = {"CFBundlePrimaryIcon": {"CFBundleIconFiles": ["FemboyttIcon", "FemboyttIcon76"], "CFBundleIconName": "FemboyttIcon"}}
    if alt_icons:
        alternates = {}
        for name in ALT_ICON_NAMES:
            alternates[name] = {"CFBundleIconFiles": [name], "CFBundleIconName": name}
        icons["CFBundleAlternateIcons"] = alternates
        icons_ipad["CFBundleAlternateIcons"] = alternates
    info["CFBundleIcons"] = icons
    info["CFBundleIcons~ipad"] = icons_ipad
    info["CFBundleIconFiles"] = ["FemboyttIcon", "FemboyttIcon76"]
    return plistlib.dumps(info, fmt=plistlib.FMT_BINARY, sort_keys=False)


def patch_localized_strings(name: str, data: bytes) -> bytes | None:
    if "InfoPlist.strings" not in name:
        return None
    # Most are binary plists; handle those first.
    try:
        parsed = plistlib.loads(data)
        if isinstance(parsed, dict):
            changed = False
            for key in ("CFBundleDisplayName", "CFBundleName"):
                if key in parsed:
                    parsed[key] = "Femboytt"
                    changed = True
            if changed:
                return plistlib.dumps(parsed, fmt=plistlib.FMT_BINARY, sort_keys=False)
            return None
    except Exception:
        pass
    # Fallback for text .strings files, keeping the original encoding.
    text = None
    encoding = None
    for enc in ("utf-16", "utf-8"):
        try:
            decoded = data.decode(enc)
        except UnicodeDecodeError:
            continue
        if "CFBundle" in decoded:
            text = decoded
            encoding = enc
            break
    if text is None:
        return None
    changed = False
    for key in ("CFBundleDisplayName", "CFBundleName"):
        pattern = re.compile(r'(%s\s*=\s*")([^"]*)(";)' % key)
        new_text, count = pattern.subn(r"\g<1>Femboytt\g<3>", text)
        if count:
            text = new_text
            changed = True
    if not changed:
        return None
    return text.encode(encoding or "utf-8")


def write_entry(dst: zipfile.ZipFile, info: zipfile.ZipInfo, data: bytes | None = None,
                source: zipfile.ZipFile | None = None) -> None:
    out_info = zipfile.ZipInfo(info.filename, info.date_time)
    out_info.compress_type = info.compress_type
    out_info.external_attr = info.external_attr
    out_info.internal_attr = info.internal_attr
    out_info.create_system = info.create_system
    out_info.comment = info.comment
    if data is not None:
        dst.writestr(out_info, data)
    else:
        assert source is not None
        with source.open(info, "r") as src, dst.open(out_info, "w") as target:
            while True:
                chunk = src.read(1024 * 1024)
                if not chunk:
                    break
                target.write(chunk)


def new_entry(filename: str, compress_type: int = zipfile.ZIP_DEFLATED,
              executable: bool = False) -> zipfile.ZipInfo:
    info = zipfile.ZipInfo(filename, (2027, 1, 1, 0, 0, 0))
    info.compress_type = compress_type
    info.create_system = 3
    if executable:
        info.external_attr = (0o100755 << 16)
    else:
        info.external_attr = (0o100644 << 16)
    return info


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description="Patch a decrypted TikTok IPA into Femboytt")
    parser.add_argument("--ipa", required=True)
    parser.add_argument("--dylib", required=True)
    parser.add_argument("--icon", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--name", default="Femboytt")
    parser.add_argument("--alt-icons-dir", default=None,
                        help="folder with icon01.png..icon10.png alternate app icons")
    parser.add_argument("--assets-dir", default=None,
                        help="folder with social PNG assets bundled at FemboyttAssets/margyt")
    parser.add_argument("--slim", action="store_true", default=True,
                        help="drop extensions, unused languages and stale signature (default)")
    parser.add_argument("--no-slim", dest="slim", action="store_false")
    parser.add_argument("--skip-tumanstore", action="store_true",
                        help="do not build the bundled TumanStore iOS IPA")
    parser.add_argument("--tumanstore-version", default="0.1")
    args = parser.parse_args(argv)

    with open(args.dylib, "rb") as handle:
        dylib_data = handle.read()
    check_femboytt_dylib(dylib_data)

    alt_dir = args.alt_icons_dir
    if not alt_dir:
        candidate = os.path.join(os.path.dirname(os.path.abspath(__file__)), "alt_icons")
        if os.path.isdir(candidate):
            alt_dir = candidate
    alt_sources = []
    if alt_dir and os.path.isdir(alt_dir):
        for i in range(1, 11):
            path = os.path.join(alt_dir, "icon%02d.png" % i)
            if os.path.isfile(path):
                alt_sources.append((ALT_ICON_NAMES[i - 1], path))
    have_alt_icons = len(alt_sources) == 10
    if not have_alt_icons:
        print("::warning:: alternate icon files not found; building without alternate icons")

    assets_dir = args.assets_dir
    if not assets_dir:
        candidate = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets", "margyt")
        if os.path.isdir(candidate):
            assets_dir = candidate
    social_assets = {}
    if assets_dir and os.path.isdir(assets_dir):
        for filename in sorted(os.listdir(assets_dir)):
            path = os.path.join(assets_dir, filename)
            if filename.lower().endswith(".png") and os.path.isfile(path):
                with open(path, "rb") as handle:
                    social_assets[APP_PREFIX + "FemboyttAssets/margyt/" + filename] = handle.read()
    if social_assets:
        print("Bundling %d social assets" % len(social_assets))
    else:
        print("::warning:: no social assets found; badges/frames will be drawn without PNGs")

    with zipfile.ZipFile(args.ipa, "r") as src:
        names = set(src.namelist())
        for required in (MAIN_ENTRY, INFO_ENTRY):
            if required not in names:
                raise SystemExit("not a TikTok IPA: missing " + required)

        main_data = inject_load_dylib(src.read(MAIN_ENTRY), DYLIB_INSTALL_PATH)
        info_data = patch_info_plist(src.read(INFO_ENTRY), alt_icons=have_alt_icons)

        icon_cache = {}

        def icon(size: int) -> bytes:
            if size not in icon_cache:
                icon_cache[size] = resized_png(args.icon, size)
            return icon_cache[size]

        replacements = {
            MAIN_ENTRY: main_data,
            INFO_ENTRY: info_data,
            # Old loose icon names, in case something still asks for them.
            APP_PREFIX + "TikTok_AppIcon2660x60@2x.png": icon(120),
            APP_PREFIX + "TikTok_AppIcon2676x76@2x~ipad.png": icon(152),
        }
        additions = {
            DYLIB_ENTRY: dylib_data,
            APP_PREFIX + "FemboyttIcon.png": icon(60),
            APP_PREFIX + "FemboyttIcon@2x.png": icon(120),
            APP_PREFIX + "FemboyttIcon@3x.png": icon(180),
            APP_PREFIX + "FemboyttIconBig.png": icon(180),
            APP_PREFIX + "FemboyttIcon76.png": icon(76),
            APP_PREFIX + "FemboyttIcon76@2x~ipad.png": icon(152),
        }
        if have_alt_icons:
            for name, path in alt_sources:
                for suffix, size in (("", 60), ("@2x", 120), ("@3x", 180)):
                    additions[APP_PREFIX + name + suffix + ".png"] = resized_png(path, size)
        for asset_name, asset_data in social_assets.items():
            additions[asset_name] = asset_data

        # Localized display names override CFBundleDisplayName on iOS.
        localized = {}
        for entry in src.infolist():
            if not entry.filename.startswith(APP_PREFIX):
                continue
            if "/PlugIns/" in entry.filename:
                continue
            if entry.filename.endswith("/InfoPlist.strings"):
                patched = patch_localized_strings(entry.filename, src.read(entry.filename))
                if patched is not None:
                    localized[entry.filename] = patched

        keep_languages = {"en", "ru-RU", "uk-UA", "allowlist"}

        def slim_skip(name: str) -> bool:
            if not args.slim or not name.startswith(APP_PREFIX):
                return False
            rel = name[len(APP_PREFIX):]
            if rel.startswith("PlugIns/"):
                return True
            if rel.startswith("_CodeSignature/"):
                return True
            if rel.startswith("Languages/"):
                rest = rel[len("Languages/"):]
                seg = rest.split("/", 1)[0]
                if seg == "allowlist":
                    return False
                lang = seg.split(".", 1)[0]
                return lang not in keep_languages
            return False

        tmp_out = args.out + ".part"
        with zipfile.ZipFile(tmp_out, "w", compression=zipfile.ZIP_DEFLATED,
                             compresslevel=9, allowZip64=True) as dst:
            seen = set()
            removed = 0
            for entry in src.infolist():
                name = entry.filename
                if name in seen:
                    continue
                seen.add(name)
                if slim_skip(name):
                    removed += 1
                    continue
                if name in replacements:
                    data = replacements[name]
                elif name in localized:
                    data = localized[name]
                else:
                    data = None
                write_entry(dst, entry, data=data, source=src)
            for name, data in additions.items():
                if name in seen:
                    continue
                # PNGs are already compressed; storing them is faster.
                compress = zipfile.ZIP_STORED if name.endswith(".png") else zipfile.ZIP_DEFLATED
                if name in seen and slim_skip(name):
                    pass
                write_entry(dst, new_entry(name, compress, executable=name == DYLIB_ENTRY), data=data)
            print("Slimmed entries removed: %d" % removed)

        os.replace(tmp_out, args.out)

    print("Wrote %s (%d bytes)" % (args.out, os.path.getsize(args.out)))

    # The GitHub Actions workflow runs this script on a macOS runner. Build the
    # standalone TumanStore iOS app there too, in the same output folder, so the
    # existing artifact glob build/Femboytt-*-iOS.ipa picks it up automatically.
    if not args.skip_tumanstore and sys.platform == "darwin":
        try:
            from pathlib import Path
            sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
            import build_tumanstore
            build_tumanstore.build(
                project_root=Path(__file__).resolve().parent.parent,
                version=args.tumanstore_version,
                out_dir=Path(args.out).resolve().parent,
            )
        except Exception as exc:  # keep the Femboytt IPA available even if this fails
            print("::error::TumanStore iOS build failed: %s" % exc, file=sys.stderr)
            import traceback
            traceback.print_exc()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
