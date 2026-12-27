#!/bin/bash
# Takes the App Store screenshots of the sample app: every screen in every language, in a simulator of its own.
# Usage: ./capture.sh [folder]   Files are named <language>-<screen>.png; the folder is out/shots by default.
# The default is the size the App Store requires (6.3"). DEVICE picks another one, for example DEVICE=iPhone-18-Pro-Max, an iPad or an Apple Watch (see: xcrun simctl list devicetypes).
# DEVICE=iPhone-Duo takes both displays: <language>-<screen>-outer.png folded and <language>-<screen>-inner.png open.
set -euo pipefail
cd "$(dirname "$0")"
OUT=${1:-out/shots}
DEVICE=${DEVICE:-iPhone-18-Pro}
SCREENS="night week bedtime"
LANGUAGES="en:en_US ru:ru_RU de:de_DE ja:ja_JP"
SCHEME=SleepTracker APP_ID=com.example.SleepTracker PRODUCT=Debug-iphonesimulator ACTION=build
# iPhone Duo is opened by a UI test, because simctl has no command for the hinge.
if [ "$DEVICE" = iPhone-Duo ]; then ACTION=build-for-testing; fi
# The watch has an app of its own with the same screens.
case $DEVICE in Apple-Watch*) SCHEME=SleepTrackerWatch APP_ID=com.example.SleepTracker.watch PRODUCT=Debug-watchsimulator ;; esac

mkdir -p "$OUT"
BUILD=$(mktemp -d)
# The newest iOS is taken when no runtime is named.
SIM=$(xcrun simctl create "SleepTracker screenshots" "com.apple.CoreSimulator.SimDeviceType.$DEVICE")
trap 'xcrun simctl shutdown "$SIM" >/dev/null 2>&1 || true; xcrun simctl delete "$SIM"; rm -rf "$BUILD"' EXIT

echo "Building the app"
xcrun simctl bootstatus "$SIM" -b >/dev/null
if ! xcodebuild -project SleepTracker.xcodeproj -scheme "$SCHEME" -configuration Debug -destination "id=$SIM" \
  -derivedDataPath "$BUILD" "$ACTION" > "$OUT/build.log" 2>&1; then
  tail -20 "$OUT/build.log"; exit 1
fi
rm "$OUT/build.log"
xcrun simctl install "$SIM" "$BUILD/Build/Products/$PRODUCT/$SCHEME.app"
# The watch does not let its clock be set: its screenshots show the time of the capture.
if [ "$SCHEME" != SleepTrackerWatch ]; then
  # 09:41 on the date of the demo data. simctl takes the date in UTC and with milliseconds only, and shows a wrong
  # weekday when anything else is set together with it or after it.
  CLOCK=$(date -u -r "$(date -j -f '%Y-%m-%d %H:%M:%S' '2026-12-20 09:41:00' +%s)" +%Y-%m-%dT%H:%M:%S.000Z)
  xcrun simctl status_bar "$SIM" override --batteryState discharging --batteryLevel 100 --cellularBars 4 --wifiBars 3
  xcrun simctl status_bar "$SIM" override --time "$CLOCK"
fi

# take [suffix] [simctl option]: every screen in every language
take() {
  for language in $LANGUAGES; do
    code=${language%%:*}
    for screen in $SCREENS; do
      # The app reads the screen to open from its launch arguments, and iOS the language.
      xcrun simctl launch --terminate-running-process "$SIM" "$APP_ID" \
        -AppleLanguages "($code)" -AppleLocale "${language##*:}" -screen "$screen" >/dev/null
      sleep 5 # the launch animation
      xcrun simctl io "$SIM" screenshot ${2:+"$2"} "$OUT/$code-$screen${1:-}.png" 2>/dev/null
      echo "$OUT/$code-$screen${1:-}.png"
    done
  done
}

if [ "$DEVICE" = iPhone-Duo ]; then
  take -outer --display=1 # a new simulator is folded
  if ! xcodebuild -project SleepTracker.xcodeproj -scheme SleepTracker -destination "id=$SIM" -derivedDataPath "$BUILD" \
    -parallel-testing-enabled NO test-without-building > "$OUT/unfold.log" 2>&1; then
    tail -20 "$OUT/unfold.log"; exit 1
  fi
  rm "$OUT/unfold.log"
  sleep 3
  take -inner --display=3
else
  take
fi
