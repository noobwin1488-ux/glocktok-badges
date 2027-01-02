#!/usr/bin/env python3
"""Local ad-hoc ldid signing + level-9 repack for a patched Femboytt IPA.

Usage:
  python3 ios/sign_ipa_local.py --in build/Femboytt-0.2-iOS.ipa \
      --out build/Femboytt-0.2-iOS-signed.ipa \
      --ldid /path/to/ldid --entitlements build/build_signed_ent.plist
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import tempfile
import zipfile


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="input", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--ldid", required=True)
    parser.add_argument("--entitlements", required=True)
    parser.add_argument("--keep-work", action="store_true")
    args = parser.parse_args(argv)

    work = tempfile.mkdtemp(prefix="fb-sign-", dir=os.path.dirname(os.path.abspath(args.out)))
    tmp_out = args.out + ".part"
    try:
        subprocess.run(["unzip", "-q", args.input, "-d", work], check=True)
        app = os.path.join(work, "Payload", "TikTok.app")
        main_exe = os.path.join(app, "TikTok")
        dylib = os.path.join(app, "Frameworks", "Femboytt.dylib")
        subprocess.run([args.ldid, "-S" + args.entitlements, main_exe], check=True)
        if os.path.exists(dylib):
            subprocess.run([args.ldid, "-S", dylib], check=True)
        code_sig = os.path.join(app, "_CodeSignature")
        if os.path.isdir(code_sig):
            shutil.rmtree(code_sig)

        entries = []
        for root, dirs, files in os.walk(work):
            dirs.sort()
            files.sort()
            for filename in files:
                full = os.path.join(root, filename)
                rel = os.path.relpath(full, work).replace(os.sep, "/")
                entries.append((rel, full))
        entries.sort(key=lambda item: item[0])

        with zipfile.ZipFile(tmp_out, "w", compression=zipfile.ZIP_DEFLATED,
                             compresslevel=9, allowZip64=True) as dst:
            for rel, full in entries:
                info = zipfile.ZipInfo(rel, (2027, 1, 1, 0, 0, 0))
                info.create_system = 3
                executable = os.access(full, os.X_OK) or rel == "Payload/TikTok.app/TikTok"
                info.external_attr = (0o100755 if executable else 0o100644) << 16
                info.compress_type = zipfile.ZIP_STORED if rel.endswith(".png") else zipfile.ZIP_DEFLATED
                with open(full, "rb") as src, dst.open(info, "w") as target:
                    while True:
                        chunk = src.read(1024 * 1024)
                        if not chunk:
                            break
                        target.write(chunk)
        os.replace(tmp_out, args.out)
        print("Signed %s (%d bytes)" % (args.out, os.path.getsize(args.out)), flush=True)
    finally:
        try:
            if os.path.exists(tmp_out):
                os.remove(tmp_out)
        except OSError:
            pass
        if not args.keep_work:
            shutil.rmtree(work, ignore_errors=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
