#!/bin/zsh
# Build KawaiiGyro for the real watch, install it, and launch it.
# Usage: ./deploy.sh            (build + install + launch)
#        ./deploy.sh ascii      (same, but open on the chartty page)
set -e
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd "$(dirname "$0")"

WATCH=$(xcrun devicectl list devices --hide-headers 2>/dev/null | grep -i "apple watch" | grep -v simulated | awk '{for(i=1;i<=NF;i++) if ($i ~ /^[0-9A-F]{8}-[0-9A-F]{16}$/) print $i}' | head -1)
if [[ -z "$WATCH" ]]; then
  echo "No Apple Watch found. Unlock the watch and keep it near your iPhone, then retry."; exit 1
fi
echo "Watch: $WATCH"

echo "Building..."
xcodebuild -project KawaiiGyro.xcodeproj -scheme KawaiiGyro -configuration Debug \
  -destination "id=$WATCH" -allowProvisioningUpdates \
  -derivedDataPath build build 2>&1 | grep -E "error:|warning: .*Swift|BUILD" || true

APP=$(find build/Build/Products -name "KawaiiGyro.app" -path "*watchos*" | head -1)
[[ -n "$APP" ]] || { echo "Build failed, no .app produced."; exit 1; }

echo "Installing..."
xcrun devicectl device install app --device "$WATCH" "$APP" --quiet

echo "Launching..."
if [[ -n "$1" ]]; then
  xcrun devicectl device process launch --device "$WATCH" --terminate-existing world.entroplay.KawaiiGyro -page "$1" --quiet
else
  xcrun devicectl device process launch --device "$WATCH" --terminate-existing world.entroplay.KawaiiGyro --quiet
fi
echo "Done."
