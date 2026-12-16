#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
THEOS=${THEOS:-/home/ubuntu/theos}
SDKVERSION=${SDKVERSION:-16.5}
JOBS=${JOBS:-2}
WORK="$ROOT/build/theos-work"
OUT="$ROOT/build/DiscordClassic.app"
APP_NAME=DiscordClassic
BUNDLE_ID=com.darkerzinn.discordclassic
VERSION=1.4

[[ -d "$THEOS/makefiles" ]] || { echo "Theos não encontrado em $THEOS (defina THEOS)." >&2; exit 1; }
[[ -d "$THEOS/sdks/iPhoneOS${SDKVERSION}.sdk" ]] || { echo "SDK iPhoneOS${SDKVERSION} não encontrado em $THEOS/sdks." >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 é necessário." >&2; exit 1; }
command -v make >/dev/null || { echo "make é necessário." >&2; exit 1; }

# The original Xcode project has spaces in its source directory; stage the
# sources and headers by basename so GNU make/Theos never parses those paths.
rm -rf "$WORK" "$OUT"
mkdir -p "$WORK/Sources" "$WORK/Headers" "$WORK/Resources/en.lproj"

while IFS= read -r -d '' source; do
  name=$(basename "$source")
  [[ ! -e "$WORK/Sources/$name" ]] || { echo "Fonte duplicada: $name" >&2; exit 1; }
  cp "$source" "$WORK/Sources/$name"
done < <(find "$ROOT" -path "$ROOT/.git" -prune -o -path "$ROOT/build" -prune -o -name '*.m' -type f -print0)

while IFS= read -r -d '' header; do
  name=$(basename "$header")
  [[ ! -e "$WORK/Headers/$name" ]] || { echo "Header duplicado: $name" >&2; exit 1; }
  cp "$header" "$WORK/Headers/$name"
done < <(find "$ROOT" -path "$ROOT/.git" -prune -o -path "$ROOT/build" -prune -o -name '*.h' -type f -print0)
cp "$ROOT/Discord Classic/Discord Classic-Prefix.pch" "$WORK/Headers/Project-Prefix.pch"

# Flatten image resources, as UIImage imageNamed: looks them up by bundle name.
while IFS= read -r -d '' asset; do
  name=$(basename "$asset")
  [[ ! -e "$WORK/Resources/$name" ]] || { echo "Recurso duplicado: $name" >&2; exit 1; }
  cp "$asset" "$WORK/Resources/$name"
done < <(find "$ROOT/Images" -type f -name '*.png' -print0)
for asset in "$ROOT"/*.png; do
  [[ -e "$asset" ]] || continue
  [[ $(basename "$asset") == Screenshot.png ]] && continue
  name=$(basename "$asset")
  [[ ! -e "$WORK/Resources/$name" ]] || { echo "Recurso duplicado: $name" >&2; exit 1; }
  cp "$asset" "$WORK/Resources/$name"
done
cp "$ROOT/BButton/resources/FontAwesome.ttf" "$WORK/Resources/FontAwesome.ttf"
cp "$ROOT/emoji.json" "$WORK/Resources/emoji.json"
cp "$ROOT/Discord Classic/en.lproj/InfoPlist.strings" "$WORK/Resources/en.lproj/InfoPlist.strings"

python3 - "$ROOT/Discord Classic/Discord Classic-Info.plist" "$WORK/Resources/Info.plist" "$APP_NAME" "$BUNDLE_ID" "$VERSION" <<'PY'
import plistlib, sys
src, dst, executable, bundle_id, version = sys.argv[1:]
with open(src, 'rb') as f:
    info = plistlib.load(f)
info['CFBundleIdentifier'] = bundle_id
info['CFBundleExecutable'] = executable
info['CFBundleName'] = executable
info['CFBundleDisplayName'] = 'Discord Classic'
info['CFBundleShortVersionString'] = version
info['CFBundleVersion'] = '1.0'
info['MinimumOSVersion'] = '9.0'
with open(dst, 'wb') as f:
    plistlib.dump(info, f, fmt=plistlib.FMT_XML, sort_keys=True)
PY

cat > "$WORK/Makefile" <<'MAKEFILE'
TARGET := iphone:clang:$(SDKVERSION):9.0
ARCHS := armv7
include $(THEOS)/makefiles/common.mk

APPLICATION_NAME := DiscordClassic
DiscordClassic_FILES := $(wildcard Sources/*.m)
DiscordClassic_RESOURCE_DIRS := Resources
DiscordClassic_FRAMEWORKS := UIKit Foundation CoreGraphics CFNetwork Security ImageIO AVFoundation MediaPlayer QuickLook AssetsLibrary
DiscordClassic_CFLAGS := -fobjc-arc -fblocks -Wno-deprecated-declarations -Wno-error=tautological-objc-bool-compare -Wno-error=enum-conversion -Wno-error=unused-const-variable -I$(THEOS_PROJECT_DIR)/Headers -include $(THEOS_PROJECT_DIR)/Headers/Project-Prefix.pch

include $(THEOS_MAKE_PATH)/application.mk
MAKEFILE

export THEOS SDKVERSION
make -C "$WORK" -j"$JOBS" all

APP_BUILT=$(find "$WORK/.theos" -type d -name '*.app' -print -quit)
[[ -n "$APP_BUILT" && -f "$APP_BUILT/Info.plist" ]] || { echo "Theos terminou sem gerar um bundle .app com Info.plist." >&2; exit 1; }
cp -R "$APP_BUILT" "$OUT"

EXECUTABLE=$OUT/$APP_NAME
[[ -f "$EXECUTABLE" ]] || { echo "Executável ausente: $EXECUTABLE" >&2; exit 1; }
"$THEOS/toolchain/linux/iphone/bin/ldid" -S "$EXECUTABLE"
"$THEOS/toolchain/linux/iphone/bin/lipo" "$EXECUTABLE" -verify_arch armv7
python3 - "$OUT/Info.plist" "$BUNDLE_ID" "$VERSION" "$APP_NAME" <<'PY'
import plistlib, sys
path, expected_id, expected_version, expected_exec = sys.argv[1:]
with open(path, 'rb') as f:
    p = plistlib.load(f)
assert p.get('CFBundleIdentifier') == expected_id, p.get('CFBundleIdentifier')
assert p.get('CFBundleShortVersionString') == expected_version, p.get('CFBundleShortVersionString')
assert p.get('CFBundleExecutable') == expected_exec, p.get('CFBundleExecutable')
assert p.get('MinimumOSVersion', '9.0') in ('9.0', '9.3'), p.get('MinimumOSVersion')
print('Info.plist válido: bundle=%s versão=%s executável=%s' % (expected_id, expected_version, expected_exec))
PY

echo "Aplicativo compilado e validado: $OUT"
