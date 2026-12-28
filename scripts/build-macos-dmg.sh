#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_PATH="${1:-$ROOT/KuroMojo.app}"
OUT_DMG="${2:-$ROOT/KuroMojo-macOS-universal.dmg}"
VOL_NAME="KuroMojo"

if [ ! -d "$APP_PATH" ]; then
  echo "ERROR: $APP_PATH not found. Run ./build.sh first." >&2
  exit 1
fi

STAGE_DIR="$(mktemp -d)"
RW_DMG="$(mktemp -u).dmg"
MOUNT_POINT=""

cleanup() {
  if [ -n "$MOUNT_POINT" ] && [ -d "$MOUNT_POINT" ]; then
    hdiutil detach "$MOUNT_POINT" -quiet -force 2>/dev/null || true
  fi
  rm -rf "$STAGE_DIR" "$RW_DMG"
}
trap cleanup EXIT

echo "==> Staging $VOL_NAME DMG contents..."
ditto "$APP_PATH" "$STAGE_DIR/KuroMojo.app"
ln -s /Applications "$STAGE_DIR/Applications"

# Embed the coral-fleece Orange Bubu AppIcon as the DMG volume icon when available
ICON_SRC="$APP_PATH/Contents/Resources/AppIcon.icns"
if [ ! -f "$ICON_SRC" ] && [ -f "$ROOT/Resources/AppIcon.icns" ]; then
  ICON_SRC="$ROOT/Resources/AppIcon.icns"
fi
if [ -f "$ICON_SRC" ]; then
  cp "$ICON_SRC" "$STAGE_DIR/.VolumeIcon.icns"
fi

# Calculate generous read-write image size (app size + 24 MB headroom)
APP_KB="$(du -sk "$STAGE_DIR" | awk '{print $1}')"
SIZE_MB=$(( (APP_KB / 1024) + 24 ))

echo "==> Creating temporary RW disk image (${SIZE_MB}MB)..."
hdiutil create -srcfolder "$STAGE_DIR" -volname "$VOL_NAME" \
  -fs HFS+ -fsargs "-c c=64,a=16,e=16" \
  -format UDRW -size "${SIZE_MB}m" "$RW_DMG" >/dev/null

echo "==> Mounting RW disk image to configure volume icon & Finder layout..."
ATTACH_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG")"
MOUNT_POINT="$(echo "$ATTACH_OUT" | awk -F'\t' '/\/Volumes\// {print $NF; exit}')"

if [ -n "$MOUNT_POINT" ] && [ -d "$MOUNT_POINT" ]; then
  if [ -f "$MOUNT_POINT/.VolumeIcon.icns" ] && command -v SetFile >/dev/null 2>&1; then
    SetFile -c icnC "$MOUNT_POINT/.VolumeIcon.icns" 2>/dev/null || true
    SetFile -a C "$MOUNT_POINT" 2>/dev/null || true
  fi

  # Best-effort Finder window layout (icon view, KuroMojo.app left, Applications right).
  # Gracefully ignored in headless CI environments where Finder GUI is unavailable.
  if [ -z "${CI:-}" ] && pgrep -x Finder >/dev/null 2>&1; then
    osascript <<OSA 2>/dev/null || true
tell application "Finder"
  tell disk "$VOL_NAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {260, 180, 780, 520}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 108
    set position of item "KuroMojo.app" of container window to {150, 155}
    set position of item "Applications" of container window to {370, 155}
    close
    open
    update without registering applications
    delay 1
    close
  end tell
end tell
OSA
  fi

  sync
  hdiutil detach "$MOUNT_POINT" -quiet || hdiutil detach "$MOUNT_POINT" -force -quiet
  MOUNT_POINT=""
fi

rm -f "$OUT_DMG"
echo "==> Compressing final UDZO DMG -> $OUT_DMG ..."
hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUT_DMG" >/dev/null

echo "==> Verifying DMG integrity..."
hdiutil verify "$OUT_DMG" >/dev/null
ls -lh "$OUT_DMG"
echo "==> Done: $OUT_DMG"
