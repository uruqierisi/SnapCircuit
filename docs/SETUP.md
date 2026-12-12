# SNAP CIRCUIT — Developer Setup

## 1. Prerequisites

| Tool | Version used | Notes |
|---|---|---|
| Flutter (stable) | 3.47.5 | Bundles Dart 3.13.4. CI pins the same version. |
| Git | any recent | |
| JDK | 17+ (21 used) | Flutter uses Android Studio's bundled JBR by default. |
| Android Studio | current stable | Provides SDK Manager, AVD Manager, JBR. |
| Android SDK | platform android-37.0 (35/36 also installed), build-tools 36.0.0, platform-tools, emulator, cmdline-tools | |
| VS Code (optional) | + `Dart-Code.dart-code`, `Dart-Code.flutter` | Launch configs in `.vscode/launch.json`. |

Install Flutter from https://docs.flutter.dev/get-started/install (official).
Then run:

```bash
flutter doctor -v                 # must show no issues for Android
flutter doctor --android-licenses # accept SDK licenses (interactive, once)
```

### Optional: Android tools on PATH (Windows, PowerShell)

Flutter finds the SDK without this. Set it only if you want `adb`/`emulator` in
every shell:

```powershell
[Environment]::SetEnvironmentVariable('ANDROID_HOME', "$env:LOCALAPPDATA\Android\Sdk", 'User')
# then add %ANDROID_HOME%\platform-tools and %ANDROID_HOME%\emulator to the user PATH
```

## 2. Get the code and dependencies

```bash
git clone <repo-url> snap_circuit
cd snap_circuit
flutter pub get --enforce-lockfile
```

## 3. Android emulator

```bash
flutter emulators                         # list AVDs
flutter emulators --launch Pixel_10_API_37
flutter devices                           # wait until emulator-5554 appears
```

No AVD yet? Create one in Android Studio → Device Manager (Pixel profile, a
recent Google APIs x86_64 image), or run
`flutter emulators --create --name snap_pixel`.

## 4. Run the app

```bash
flutter run -d emulator-5554        # Android emulator
flutter run -d chrome               # web prototype (internal only)
```

In VS Code, use **Run and Debug → "SNAP CIRCUIT (debug)"**.

## 5. Quality gates and tests

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter test --coverage                       # writes coverage/lcov.info
flutter test integration_test -d emulator-5554
```

## 6. Build Android

```bash
flutter build apk --debug
# → build/app/outputs/flutter-apk/app-debug.apk
adb install -r build/app/outputs/flutter-apk/app-debug.apk   # optional manual install
```

Release builds (later phase) need an upload keystore. It must stay out of Git
and be referenced from `android/key.properties`, which is gitignored.

## 6a. Regenerating app icons (only when the brand package changes)

Icons for Android, iOS and Web are generated from the approved brand package.
You need Python 3.10+, Pillow (`pip install pillow`) and Google Chrome/Chromium,
which is used as the SVG rasteriser:

```bash
python scripts/branding/generate_app_icons.py            # auto-detects Chrome
python scripts/branding/generate_app_icons.py --chrome "/path/to/chrome"
```

Never hand-edit the generated PNGs. Review the diff and rebuild afterwards.
Fonts are bundled in `assets/fonts/`, so no network is needed at build or run time.

## 7. iOS (future — requires macOS)

iOS cannot be built or signed on Windows. On a Mac:

1. macOS on a version supported by the current Xcode. Install **Xcode** from the
   Mac App Store, then:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   sudo xcodebuild -license accept
   xcodebuild -downloadPlatform iOS        # iOS simulator runtime
   ```
2. Install Flutter 3.47.5 stable. Check `flutter doctor -v` (Xcode section ✓).
3. Dependencies: Flutter's **Swift Package Manager** integration is enabled.
   CocoaPods is only needed if a plugin lacks SPM support:
   `brew install cocoapods`. `flutter doctor` will tell you.
4. Simulator check:
   ```bash
   open -a Simulator
   flutter run -d "iPhone"                # any booted simulator
   flutter build ios --simulator --debug
   flutter test integration_test -d <simulator-id>
   ```
5. Device builds and distribution need:
   - an **Apple Developer Program** membership (paid, owner's account);
   - bundle id `com.elevateurbox.snapcircuit` (final, same as Android; D-014)
     registered in the Apple Developer portal;
   - signing team set in `ios/Runner.xcodeproj` (Runner → Signing & Capabilities);
   - App Store Connect app record, privacy nutrition labels, and, once ads or
     analytics are added, an ATT prompt + `NSUserTrackingUsageDescription`;
   - `flutter build ipa` then upload with Xcode Organizer or Transporter.

### Future macOS CI (not active)

Add a job to `.github/workflows/ci.yml`:

```yaml
  ios-simulator-build:
    runs-on: macos-latest
    needs: verify
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { channel: stable, flutter-version: 3.47.5, cache: true }
      - run: flutter pub get --enforce-lockfile
      - run: flutter build ios --simulator --debug --no-codesign
```

macOS runners use more Actions minutes (10× multiplier on private repos). Signed
IPA builds additionally need certificates and profiles stored as encrypted
repository secrets (e.g. via fastlane match). Never commit them.
