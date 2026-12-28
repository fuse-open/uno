#!/bin/sh
# @(MSG_ORIGIN)
# @(MSG_EDIT_WARNING)
set -e
cd "`dirname "$0"`"

case $1 in
debug)
    echo "Opening Xcode"
#if @(COCOAPODS:defined)
    pod install
    open -aXcode "@(project.name).xcworkspace"
#else
    open -aXcode "@(project.name).xcodeproj"
#endif
    exit $?
    ;;
esac

#if @(IOS_SIMULATOR:defined)

DEVICES="$(sh ./devices.sh)"
REQUESTED="@(config.ios.simulator.device || '')"
MATCH=""

for arg do
    shift

    case "$arg" in
        --device=*) REQUESTED="${arg#--device=}" ;;
        *) set -- "$@" "$arg" ;;
    esac
done

if [ -n "$REQUESTED" ]; then
    DEVICE_NAME="$(printf '%s' "$REQUESTED" | sed 's/,.*//; s/-/ /g')"
    DEVICE_RUNTIME="$(printf '%s' "$REQUESTED" | sed -n 's/.*, *//p')"

    MATCH="$(printf '%s\n' "$DEVICES" | awk -v name="$DEVICE_NAME" -v id="$REQUESTED" -v version="$DEVICE_RUNTIME" '
        /^-- / { runtime = $0 }
        index($0, "(" id ")") { print; exit }
        index($0, name " (") && (version == "" || index(runtime, version)) { print; exit }
    ')"

    if [ -z "$MATCH" ]; then
        echo "ERROR: Simulator '$REQUESTED' not found" >&2
        exit 1
    fi
fi

if [ -z "$MATCH" ]; then
    MATCH="$(printf '%s\n' "$DEVICES" | awk '/iPhone/ && /\(Booted\)/ { print; exit }')"
fi

if [ -z "$MATCH" ]; then
    MATCH="$(printf '%s\n' "$DEVICES" | awk '/iPhone/ { print; exit }')"
fi

DEVICE_ID="$(printf '%s\n' "$MATCH" | sed -nE 's/.*\(([0-9A-Fa-f-]{36})\).*/\1/p')"
if [ -z "$DEVICE_ID" ]; then
    echo "ERROR: No iPhone simulator found" >&2
    exit 1
fi

echo "Simulator: $(printf '%s' "$MATCH" | sed 's/^ *//')"

case "$MATCH" in
    *'(Booted)'*) ;;
    *)
        xcrun simctl boot "$DEVICE_ID"
        ;;
esac

DEVELOPER_DIR="$(xcode-select -p)"
if [ -d "$DEVELOPER_DIR/Applications/Simulator.app" ]; then
    open "$DEVELOPER_DIR/Applications/Simulator.app" --args -CurrentDeviceUDID "$DEVICE_ID"
elif [ -d "$DEVELOPER_DIR/../Applications/DeviceHub.app" ]; then
    open "$DEVELOPER_DIR/../Applications/DeviceHub.app"
else
    echo "ERROR: Unable to find Simulator.app or DeviceHub.app in Xcode" >&2
    exit 1
fi

xcrun simctl bootstatus "$DEVICE_ID" -b

#if @(COCOAPODS:defined)
pod install
APP_PATH="build/Build/Products/@(pbxproj.configuration)-iphonesimulator/@(project.name).app"
#else
APP_PATH="build/@(pbxproj.configuration)-iphonesimulator/@(project.name).app"
#endif

xcrun simctl install "$DEVICE_ID" "$APP_PATH"
xcrun simctl launch --console "$DEVICE_ID" "@(bundleIdentifier)" "$@"

#else // @(IOS_SIMULATOR:defined)

if ! which ios-deploy > /dev/null 2>&1; then
    echo "ERROR: Unable to find the 'ios-deploy' command." >&2
    echo -e "\nYou can install ios-deploy using NPM:" >&2
    echo -e "\n    npm install ios-deploy -g\n" >&2
    exit 1
fi

case $1 in
uninstall)
    echo "Uninstalling @(bundleIdentifier)"
    ios-deploy -9 -1 "@(bundleIdentifier)"
    exit $?
    ;;
esac

#if @(COCOAPODS:defined)
pod install
ios-deploy --noninteractive --debug --bundle "build/Build/Products/@(pbxproj.configuration)-iphoneos/@(project.name).app" "$@"
#else
ios-deploy --noninteractive --debug --bundle "build/@(pbxproj.configuration)-iphoneos/@(project.name).app" "$@"
#endif

#endif // @(IOS_SIMULATOR:defined)
