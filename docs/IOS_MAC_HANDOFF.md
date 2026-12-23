# SNAP CIRCUIT — iOS build on a Mac (handoff)

For a developer on macOS who will build SNAP CIRCUIT and run it on a
physical iPhone with a **free Apple Personal Team**. No paid Apple
Developer membership and no App Store Connect are needed.

> **Unverified on iOS.** The project is developed on Windows. Everything
> below about Xcode, signing and the iPhone is written from the project's
> configuration and standard Flutter practice. None of it has been run:
> no iOS build has ever been compiled, signed or launched for this
> project. Expect to be the first person to do it. Android (emulator) is
> the only verified platform.

## 1. What you need

| Tool | Version |
|---|---|
| Flutter | **3.47.5 stable** (pinned in CI; `pubspec.yaml` requires `>=3.47.5`) |
| Dart | **3.13.4** (ships with Flutter 3.47.5) |
| macOS | A version that runs the Xcode below |
| Xcode | The current release that `flutter doctor` accepts for Flutter 3.47 |
| Xcode command-line tools | `xcode-select --install` |
| CocoaPods | Recent release (`brew install cocoapods` or `sudo gem install cocoapods`) |
| Git | Any recent version. **Git LFS is not used** by this repository. |
| An Apple ID | Free is fine (Personal Team) |
| An iPhone | iOS 15.0 or newer (the project's deployment target), USB cable |

Install Flutter 3.47.5 exactly, so analyzer and test results match:

```bash
git clone https://github.com/flutter/flutter.git -b 3.47.5 ~/flutter
export PATH="$HOME/flutter/bin:$PATH"     # add to ~/.zshrc
flutter --version                         # Flutter 3.47.5, Dart 3.13.4
```

(FVM works too: `fvm install 3.47.5 && fvm use 3.47.5`.)

## 2. Get the code

```bash
git clone https://github.com/uruqierisi/SnapCircuit.git
cd SnapCircuit
git checkout feature/phase-18-premium-quality
git log -1 --oneline        # should match the commit you were told about
```

The repository's default branch and `feature/phase-18-premium-quality`
point to the same Phase 18F.1 commit, so a plain clone already has it.
The checkout just makes the branch explicit.

## 3. Prepare and check

```bash
flutter doctor -v           # fix anything red under "Xcode" first
flutter pub get
flutter analyze             # expect: No issues found!
flutter test                # expect: all tests pass (about 1,975)
dart run tool/generate_campaign.dart --check   # campaign reproducible
```

`flutter test` runs on the Mac itself (no iPhone needed) and is the
quickest proof that the clone is complete. It includes tests that open
every art, sound and campaign file.

The iOS folder has no `Podfile` checked in. That is normal: Flutter
creates `ios/Podfile` and runs `pod install` itself on the first iOS
build (or uses Swift Package Manager if your Flutter config enables it).
To trigger it explicitly:

```bash
flutter build ios --config-only
open ios/Runner.xcworkspace
```

Always open **`Runner.xcworkspace`**, not `Runner.xcodeproj`.

Plugins used on iOS: `path_provider`, `shared_preferences` and the audio
player under `flame_audio`. All are standard Flutter plugins with iOS
support. The app asks for **no** iOS permissions (no camera, microphone,
location, tracking), so `Info.plist` needs no usage descriptions.

## 4. Signing with a free Personal Team

The committed project keeps the production bundle identifier
**`com.elevateurbox.snapcircuit`**, automatic signing, and **no Team ID**.
Keep it that way in Git.

A free Personal Team cannot register the production identifier if
someone else already owns it, so use a temporary one locally:

1. Xcode → **Settings → Accounts** → add your Apple ID.
2. In the workspace, select **Runner** (project navigator) → target
   **Runner** → **Signing & Capabilities**.
3. Tick **Automatically manage signing**. **Team:** *Your Name (Personal
   Team)*.
4. **Bundle Identifier:** change it to something unique to you, for
   example `com.elevateurbox.snapcircuit.dev.<yourname>`.
5. Do the same for the **RunnerTests** target only if you run its tests.

These edits change `ios/Runner.xcodeproj/project.pbxproj`. **Do not
commit them.** Either leave the file unstaged or tell Git to ignore your
local copy:

```bash
git update-index --skip-worktree ios/Runner.xcodeproj/project.pbxproj
# undo later with: git update-index --no-skip-worktree ios/Runner.xcodeproj/project.pbxproj
```

## 5. Connect the iPhone

1. Connect the iPhone by USB, unlock it, tap **Trust This Computer**.
2. Turn on **Developer Mode** (iOS 16+): **Settings → Privacy & Security
   → Developer Mode → On**, then restart the phone and confirm. The
   switch only appears after the phone has been connected to Xcode once
   (Xcode → **Window → Devices and Simulators** shows it).
3. Check Flutter sees it:

```bash
flutter devices
```

4. After the first install the app will not open until you trust your
   certificate: **Settings → General → VPN & Device Management →** your
   Apple ID → **Trust**.

## 6. Run the app

Debug (hot reload, needs the cable and a running `flutter run`):

```bash
flutter run -d <iphone-id>
```

On iOS a debug build only launches while Flutter or Xcode is attached.
To test it as a player would, launching from the Home screen, use
release mode:

```bash
flutter run --release -d <iphone-id>
```

or build once and install:

```bash
flutter build ios --release
flutter install -d <iphone-id>
```

From Xcode: **Product → Scheme → Edit Scheme → Run → Build
Configuration: Release**, then **Product → Run** (⌘R).

The game needs an internet connection to start (owner decision D-067;
it probes `https://www.gstatic.com/generate_204`). Make sure the phone
is online.

The app is portrait-only on iPhone. On iPad it allows portrait and
upside-down portrait.

## 7. Things that are Android-only

- `-P snapTestId=true` (the separate `.test` package for device tests)
  is an **Android Gradle** switch. It has no effect on iOS. On iOS,
  `flutter drive` and `integration_test/` runs install over the same
  bundle id as your normal build, so run them only on a test phone or
  with a different local bundle id.
- The QA build (`lib/qa/qa_main.dart`, `SNAP_DEV_ADS`) and the release
  APK commands in the Phase reports are Android instructions.
- Everything under `build/evidence/` mentioned in the reports is local
  to the Windows machine and is **not** in the repository.

## 8. Troubleshooting

| Symptom | Try |
|---|---|
| `flutter doctor` complains about Xcode or CocoaPods | `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, `sudo xcodebuild -runFirstLaunch`, reinstall CocoaPods |
| `Generated.xcconfig` not found | Run `flutter pub get` (it creates `ios/Flutter/Generated.xcconfig`) |
| Pod errors / "sandbox is not in sync" | `cd ios && pod deintegrate && pod install --repo-update && cd ..`, or `flutter clean && flutter pub get` |
| "No profiles for com.elevateurbox.snapcircuit" | Change the bundle id (section 4); the production id belongs to the owner's account |
| "Maximum number of apps for free development profiles" | A Personal Team allows 3 installed apps; delete one of your other test apps |
| App icon appears, tapping it does nothing / crashes at once | Debug build without a debugger: use `--release` (section 6), or trust the certificate (section 5) |
| "Untrusted Developer" | Settings → General → VPN & Device Management → Trust |
| Developer Mode switch missing | Connect to Xcode once, open Devices and Simulators, then look again |
| Build fails with minimum iOS version errors from a pod | The project targets iOS 15.0; make sure the generated `Podfile` says `platform :ios, '15.0'` |
| App shows "no internet" | The phone must reach `www.gstatic.com` or `cp.cloudflare.com` over HTTPS |
| `flutter test` fails on one golden/visual test | Report it with the output; font rendering on macOS can differ. Do not edit the test. |

## 9. Limits of free Personal Team signing

- The provisioning profile **expires after 7 days**. Rebuild and
  reinstall from Xcode or `flutter run --release` to renew it. Your save
  stays on the phone as long as you do not delete the app.
- At most **3 apps** signed by a Personal Team on one device at a time,
  and a limited number of new bundle ids per week.
- No TestFlight, no App Store, no sharing the build with other people.
- No push notifications, iCloud or other paid capabilities. SNAP CIRCUIT
  uses none of them.
- The phone must be registered to your Apple ID through Xcode
  (automatic when you run on it).

## 10. Do not

- Commit a Team ID, signing certificate, `.p12`, `.mobileprovision` or a
  changed bundle id. `.gitignore` already blocks the signing files.
- Change the production bundle id `com.elevateurbox.snapcircuit` in Git.
- Hand-edit `assets/levels/campaign_v1.json` (see `AGENTS.md` §5).
- Regenerate or edit the app icons by hand (`AGENTS.md` §2).

## 11. What to report back

- `flutter doctor -v` output and the Xcode version.
- Whether `flutter analyze` and `flutter test` passed on the Mac.
- Whether the release build installed and launched on the iPhone, and
  the iPhone model and iOS version.
- Anything that differs from Android: sound, haptics, frame rate,
  layout under the notch / Dynamic Island, the splash and launch screen.
