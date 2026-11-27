#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

mode=${1:-run}
case "$mode" in
    run|--build-only|--verify|--logs) ;;
    *) echo "Usage: $0 [run|--build-only|--verify|--logs]" >&2; exit 2 ;;
esac

bundle="$PWD/dist/Swipe Notch.app"
resources="$bundle/Contents/Resources"
# SwiftTerm's optional Metal shaders are packaged as source by native SwiftPM.
swift build --build-system native
products="$(swift build --build-system native --show-bin-path)"

if [[ "$mode" != --build-only ]]; then
    pkill -x SwipeNotch || true
fi
mkdir -p "$bundle/Contents/MacOS" "$resources"
cp "$products/SwipeNotch" "$bundle/Contents/MacOS/SwipeNotch"
cp Resources/AppInfo.plist "$bundle/Contents/Info.plist"
cp LICENSE "$resources/SwipeNotch-LICENSE.txt"
install -m 644 .build/checkouts/SwiftTerm/LICENSE "$resources/SwiftTerm-LICENSE.txt"
cp Resources/SwipeNotch.icns Resources/agent_usage.py Resources/pi_activity.ts Resources/opencode_activity.mjs "$resources/"
ditto Resources/AgentIcons "$resources/AgentIcons"
if [[ -d "$products/SwiftTerm_SwiftTerm.bundle" ]]; then
    ditto "$products/SwiftTerm_SwiftTerm.bundle" "$resources/SwiftTerm_SwiftTerm.bundle"
fi
codesign --force --sign - "$bundle"

case "$mode" in
    --build-only) echo "$bundle" ;;
    run) open -n "$bundle" ;;
    --verify)
        open -n "$bundle"
        sleep 1
        pgrep -x SwipeNotch
        ;;
    --logs)
        open -n "$bundle"
        /usr/bin/log stream --info --predicate 'subsystem == "local.swipenotch"'
        ;;
esac
