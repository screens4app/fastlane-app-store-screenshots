# Automate App Store screenshots with fastlane

A working sample: a small SwiftUI app and two scripts that take its App Store screenshots in the iOS Simulator, in four languages, and upload them to App Store Connect with `fastlane deliver`. In between, an AI agent designs the set over MCP. Works for iPhone, iPhone Duo, iPad and Apple Watch.

![Three finished App Store screenshots of the sleep tracker sample app](docs/app-store-screenshots.webp)

*A set designed in screens4app. The app screens in this picture are drawn after the sample app, with a few extra details.*

| Step | Tool | Needs |
|---|---|---|
| [1. Capture](#1-capture-screenshots-in-the-ios-simulator) | [capture.sh](capture.sh): `xcodebuild` and `simctl` | A Mac with Xcode |
| [2. Design](#2-design-the-set-with-an-ai-agent) | [screens4app](https://screens4app.com) over MCP, or any other editor | An agent with MCP, such as Claude Code |
| [3. Check](#3-check-the-files-before-the-upload) | [upload.sh](upload.sh) `--check`: fastlane in Docker | Docker |
| [4. Upload](#4-upload-screenshots-to-app-store-connect) | [upload.sh](upload.sh): `fastlane deliver` in Docker | Docker and an App Store Connect API key |

The steps do not depend on each other. If you already have finished PNG files, start at step 3. fastlane does the upload only: the captures are taken with `simctl`, not with `fastlane snapshot`, so they need no UI tests (iPhone Duo is the exception).

## Quick start

```
git clone https://github.com/screens4app/fastlane-app-store-screenshots.git
cd fastlane-app-store-screenshots
./capture.sh
```

In about two minutes `out/shots` has 12 files: `en-night.png`, `ja-week.png` and so on.

You need Xcode with the iOS 27 simulator or newer. For Apple Watch, add the watchOS simulator, a download of several gigabytes: `xcodebuild -downloadPlatform watchOS`.

## 1. Capture screenshots in the iOS Simulator

`capture.sh` creates a simulator of its own, builds the app, sets the clock to 9:41 with a full battery and signal, takes three screens in every language and deletes the simulator.

`DEVICE` chooses the device, and the argument is the folder for the files:

| Device | Command | Size, px |
|---|---|---|
| iPhone 6.3" | `./capture.sh` | 1206 × 2622 |
| iPhone 6.9" | `DEVICE=iPhone-18-Pro-Max ./capture.sh out/shots-max` | 1320 × 2868 |
| iPhone Duo, both displays | `DEVICE=iPhone-Duo ./capture.sh out/shots-duo` | 1398 × 2034 and 2853 × 2007 |
| iPad 13" | `DEVICE=iPad-Pro-13-inch-M4-8GB ./capture.sh out/shots-ipad` | 2064 × 2752 |
| Apple Watch Ultra | `DEVICE=Apple-Watch-Ultra-4-49mm ./capture.sh out/shots-watch` | 422 × 514 |

`xcrun simctl list devicetypes` lists the other names. In December 2026 App Store Connect showed the 6.3" size as required and the 6.9" size as optional. iPad and Apple Watch sizes are required if the app runs there. All sizes are on the page [App Store screenshot sizes](https://screens4app.com/app-store-screenshot-sizes).

### iPhone Duo screenshots

`simctl` has no command that opens the phone. The script takes the outer display first, then runs a UI test, [UnfoldTests.swift](SleepTrackerUITests/UnfoldTests.swift), which sets the angle of the hinge, and takes the inner display. The result is 24 files in a little over three minutes.

### Apple Watch screenshots

The watch has an app of its own, [SleepTrackerWatch](SleepTrackerWatch/SleepTrackerWatchApp.swift), with the same screens. The clock of the watch simulator cannot be changed, so its screenshots show the time of the capture.

### Use it with your own app

1. **Open a screen from a launch argument.** iOS puts `-screen week` into `UserDefaults`, so one line is enough. See [ContentView.swift](SleepTracker/ContentView.swift):

   ```swift
   var screen = Screen(rawValue: UserDefaults.standard.string(forKey: "screen") ?? "") ?? .night
   ```

2. **Use fixed data and a fixed date,** so that every run gives the same pictures.
3. **Change the settings at the top of `capture.sh`:** `SCREENS`, `LANGUAGES`, `SCHEME` and `APP_ID`, and the project file in the two `xcodebuild` commands.

The language needs no code: the script passes `-AppleLanguages` and `-AppleLocale` to the app.

## 2. Design the set with an AI agent

Create an access token in your [screens4app](https://screens4app.com) profile and connect the MCP server. For Claude Code:

```
claude mcp add --transport http screens4app https://screens4app.com/mcp --header "Authorization: Bearer s4a_YOUR_TOKEN"
```

The token opens every project of the account: keep it out of the repository. Other agents are covered in the [connection guide](https://screens4app.com/developers/connect).

Then start the agent in this folder and give it the task:

> The folder out/shots has captures of an iOS app, a sleep tracker: three screens (night, week, bedtime) in en, ru, de and ja. Make a new App Store project in screens4app, 1206 × 2622, source language en. Put a short headline and an iPhone 18 Pro with the capture on each screen. Add the other languages: translate the headlines and use the captures of that language. Look at the preview of every language, then export and save the archive as out/export.zip.

In our run it took about five minutes for 12 screenshots. The project stays in the editor, where you can change it by hand. Have the translated headlines read by someone who knows the language.

New accounts export every language for three months. After that the Free plan exports the source language only, see [pricing](https://screens4app.com/pricing).

Each size is a project of its own:

| Device | Project size | Device model |
|---|---|---|
| iPhone Duo, outer display | 1398 × 2034 | `iphone-duo-cover` |
| iPhone Duo, inner display | 2853 × 2007 | `iphone-duo-inner` |
| iPad 13" | 2064 × 2752 | `ipad-pro-13` |
| Apple Watch Ultra | 422 × 514 | `apple-watch-ultra` |

The frame of the inner Duo display is upright. For a landscape picture turn the capture 90° counterclockwise and set the device to `rotation: 90`.

**With another editor,** save the files as `en/01.png`, `en/02.png`, `de/01.png`: a folder for each language, in the order of the store. The next steps take such a folder or a ZIP of it.

## 3. Check the files before the upload

```
./upload.sh --check out/export.zip
```

This sends nothing and needs no key. It prints how fastlane reads each file: the language, the name and the display. It fails if the App Store has no display of that size. The first run builds a Docker image with fastlane 2.243.0, which takes a few minutes.

App Store Connect names some languages with a region. The script renames `en`, `de`, `fr`, `es`, `es-419`, `nl` and `ar` to `en-US`, `de-DE` and so on.

## 4. Upload screenshots to App Store Connect

**The upload replaces the screenshots of the version that is open for editing.** In every language you send, it deletes the old screenshots of all sizes. Send all sizes at once: put them into one folder per language, under different names, such as `phone-01.png`, `ipad-01.png`, `watch-01.png`. Both displays of iPhone Duo share one section of the store, with up to 10 files together.

1. The app must be in App Store Connect with a version that can be edited. It needs no build.
2. Create a key in App Store Connect: Users and Access, Integrations, App Store Connect API. The App Manager role is enough.
3. Save it outside the repository as JSON and close it to other users with `chmod 600`:

   ```json
   { "key_id": "...", "issuer_id": "...", "key": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----", "in_house": false }
   ```

4. Run the upload with the bundle id of your app, not of the sample:

   ```
   APP_IDENTIFIER=com.example.app ASC_KEY=~/.appstoreconnect/key.json ./upload.sh out/export.zip
   ```

When fastlane is done, [states.rb](fastlane/states.rb) compares every file in the store with the one you sent, by checksum. Each line should end with `COMPLETE  same file`. `UPLOAD_COMPLETE` means that the store is still processing the file: look at the version page in a minute. If a file is missing, differs or was refused, the script fails, and so does a CI job that runs it.

## Troubleshooting fastlane deliver

- **It stops and waits for a confirmation.** Add `--force`.
- **The precheck fails with an API key.** Add `--run_precheck_before_submit false`.
- **It offers to set the project up and exits.** It needs a `fastlane/Deliverfile`, even with one line: `app_identifier "com.example.app"`.
- **It waits forever for the store.** [deliver.sh](fastlane/deliver.sh) stops it after 10 minutes. Run the upload again.
- **Mac, Apple TV or Vision Pro.** Set `PLATFORM` to `osx`, `appletvos` or `xros`. Apple Watch goes together with `ios`.
- **Vision Pro screenshots are taken for Apple TV.** Both are 3840 × 2160. Put the word `vision` into the file name.

## What is in the repository

| Path | Contents |
|---|---|
| `SleepTracker` | The SwiftUI app for iPhone and iPad: three screens in English, Russian, German and Japanese |
| `SleepTrackerWatch` | The same screens for Apple Watch |
| `SleepTrackerUITests` | The test that opens the iPhone Duo simulator |
| `capture.sh` | Takes the screenshots |
| `upload.sh`, `fastlane` | Check and upload the files |

The app is made for screenshots only and is not in the App Store.

More on choosing screens and writing headlines: [How to make App Store screenshots](https://screens4app.com/how-to-make-app-store-screenshots).

## License

[MIT](LICENSE). Not affiliated with Apple or fastlane.
