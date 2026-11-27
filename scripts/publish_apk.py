"""Publish the newest APK for in-app updates (OTA).

Copies app/build/app/outputs/flutter-apk/app-release.apk to the website
(app/web/app/Smart-Agro.apk, also into app/build/web/app/ so a deploy picks it up)
and writes version.json with the build number from app/pubspec.yaml. Phones with
an older build see "New version" when they open the app.

Steps:  1) raise `version:` in app/pubspec.yaml (e.g. 0.2.0+2 -> 0.3.0+3)
        2) cd app; flutter build apk --release
        3) python scripts/publish_apk.py "short note in Tamil" "short note in English"
        4) npx firebase-tools deploy --only hosting
"""
import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = ROOT / "app"
m = re.search(r"^version:\s*([0-9.]+)\+(\d+)", (APP / "pubspec.yaml").read_text(encoding="utf-8"), re.M)
if not m:
    sys.exit("version: x.y.z+N not found in app/pubspec.yaml")
name, build = m.group(1), int(m.group(2))
apk = APP / "build/app/outputs/flutter-apk/app-release.apk"
if not apk.exists():
    sys.exit("build the APK first: cd app; flutter build apk --release")
info = {
    "build": build,
    "name": name,
    "url": "https://smart-agro-10ae4.web.app/app/Smart-Agro.apk",
    "notes_ta": sys.argv[1] if len(sys.argv) > 1 else "",
    "notes_en": sys.argv[2] if len(sys.argv) > 2 else "",
}
for d in (APP / "web/app", APP / "build/web/app"):
    d.mkdir(parents=True, exist_ok=True)
    shutil.copy(apk, d / "Smart-Agro.apk")
    (d / "version.json").write_text(json.dumps(info, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"published {name} (build {build}), {apk.stat().st_size / 1e6:.1f} MB -> deploy hosting next")
