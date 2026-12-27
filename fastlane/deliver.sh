#!/bin/bash
# Runs inside the container, see ../upload.sh.
mkdir -p fastlane
cp -r /in/screenshots fastlane/screenshots
# Without a Deliverfile fastlane offers to set the project up and stops.
echo "app_identifier \"$APP_IDENTIFIER\"" > fastlane/Deliverfile
# --force: without it fastlane waits for a confirmation. The precheck does not work with an API key.
# The time limit is for fastlane waiting forever for a screenshot the store has not finished processing.
timeout 600 fastlane deliver --api_key_path /key.json --platform "$PLATFORM" --force \
  --skip_binary_upload --skip_metadata --overwrite_screenshots --run_precheck_before_submit false < /dev/null
code=$?
echo "fastlane finished with code $code. In App Store Connect now:"
timeout 60 ruby /in/scripts/states.rb || exit 1
exit $code
