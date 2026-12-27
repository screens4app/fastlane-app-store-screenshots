#!/bin/bash
# Uploads screenshots to App Store Connect with fastlane, in Docker.
#   ./upload.sh --check <export>   shows what would be uploaded; needs no key and sends nothing
#   ./upload.sh <export>           REPLACES the screenshots of the app's editable version
# <export> is a ZIP or a folder with a folder per language in it: en/01.png, en/02.png, de/01.png, ...
# For the upload:
#   APP_IDENTIFIER   bundle id of the app in App Store Connect
#   ASC_KEY          path of the API key as fastlane's JSON file (README.md says how to make it)
#   PLATFORM         ios (default, with Apple Watch), osx, appletvos or xros
set -euo pipefail
CHECK=
if [ "${1:-}" = --check ]; then CHECK=1; shift; fi
SOURCE=${1:?Usage: ./upload.sh [--check] <export.zip or folder>}
[ -e "$SOURCE" ] || { echo "No such file or folder: $SOURCE"; exit 2; }
PLATFORM=${PLATFORM:-ios}
if [ -z "$CHECK" ]; then
  : "${APP_IDENTIFIER:?Set APP_IDENTIFIER to the bundle id of the app}"
  : "${ASC_KEY:?Set ASC_KEY to the path of the App Store Connect API key}"
  [ -f "$ASC_KEY" ] || { echo "No key file: $ASC_KEY"; exit 2; }
  ASC_KEY=$(cd "$(dirname "$ASC_KEY")" && pwd)/$(basename "$ASC_KEY") # Docker takes absolute paths only
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/export" "$WORK/screenshots"
if [ -d "$SOURCE" ]; then cp -R "$SOURCE/." "$WORK/export"; else unzip -q "$SOURCE" -d "$WORK/export"; fi

# The App Store names some languages with a region: en is en-US there.
for folder in "$WORK"/export/*/; do
  name=$(basename "$folder")
  case $name in
    en) store=en-US ;; de) store=de-DE ;; fr) store=fr-FR ;; es) store=es-ES ;; es-419) store=es-MX ;;
    nl) store=nl-NL ;; ar) store=ar-SA ;; *) store=$name ;;
  esac
  mv "$folder" "$WORK/screenshots/$store"
done

HERE=$(cd "$(dirname "$0")" && pwd)
docker build -q -t app-store-screenshots-fastlane "$HERE/fastlane" >/dev/null
RUN=(docker run --rm -v "$WORK/screenshots:/in/screenshots:ro" -v "$HERE/fastlane:/in/scripts:ro")
if [ -n "$CHECK" ]; then
  "${RUN[@]}" app-store-screenshots-fastlane ruby /in/scripts/check.rb
else
  "${RUN[@]}" -v "$ASC_KEY:/key.json:ro" -e APP_IDENTIFIER="$APP_IDENTIFIER" -e PLATFORM="$PLATFORM" \
    app-store-screenshots-fastlane bash /in/scripts/deliver.sh
fi
