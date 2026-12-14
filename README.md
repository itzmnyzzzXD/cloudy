# Cloudy

Cloudy is a free, open-source iPad cloud-gaming workspace. It adds a customizable native browser shell, saved launch links, native pointer controls and diagnostics. Version 0.4.0 adds an experimental attempt to load GeForce NOW's desktop web client directly inside Cloudy's WKWebView.

## What's included in 0.4.0

### App and browser
- iPad-first SwiftUI dashboard and full-screen WKWebView session.
- GeForce NOW quick launch inside Cloudy's browser (experimental desktop-web mode) plus user-managed bookmarks.
- Back, forward, reload, page title, loading state and save-current-page controls.
- Hideable session HUD, Escape to release pointer lock, and keyboard shortcuts: Command-R reload, Command-[ back, Command-] forward.
- Desktop/mobile webpage content-mode preference; Cloudy always requests desktop content mode for GeForce NOW's main-frame pages.
- Keep-awake setting for long sessions.
- Clear website data control that removes site cookies/storage and signs the user out.

### Appearance and input
- Five accent themes: Arctic, Violet, Emerald, Amber and Graphite.
- Four cursor styles: Windows 11, Classic, Minimal and Crosshair.
- Adjustable pointer size, sensitivity and acceleration.
- Optional inverted scrolling.
- Native UIKit pointer styling and native iPadOS pointer-lock request/state monitoring.
- Input Lab to confirm pointer movement reaches Cloudy's native view.

### Rust input core
- A small Rust static library handles bounded pointer-delta transforms and input sanitization.
- Swift calls the Rust core through a C ABI.
- Rust unit tests cover sensitivity, acceleration, non-finite input, bounds, scroll normalization and ABI versioning.
- Rust is deliberately limited to CPU-side input math. SwiftUI, UIKit, WebKit and the GeForce NOW web client remain native Apple frameworks. This boundary avoids replacing platform functionality that Rust cannot provide on its own.

### Connection and help
- Step-by-step GeForce NOW setup guide.
- Network Lab reports the current iPad network route and the HTTP response time of play.geforcenow.com.
- The network check is a website reachability check, not a measurement of the actual NVIDIA streaming data-center route or video bitrate.

## Important GeForce NOW limitation on iPad

Cloudy loads https://play.geforcenow.com inside WKWebView and requests desktop content mode for GeForce NOW pages. Apple's WebKit desktop content mode requests a desktop-style rendering experience; it does not turn WKWebView into Safari or guarantee NVIDIA will accept the session. NVIDIA's published iPad instructions still require Safari and a Home Screen shortcut. Running GeForce NOW inside Cloudy is therefore an experimental compatibility test, not an officially supported iPad path. Cloudy does not implement NVIDIA's private/native streaming protocol or a custom video renderer.

NVIDIA's published iOS/iPadOS support guidance says a physical keyboard or mouse can be used for navigation and text entry, but a compatible gamepad is required for gameplay on iPad. Only games that support full or partial gamepad input are playable on iPhone/iPad. This is a limitation imposed by NVIDIA's iPad service/browser support, not something Cloudy can remove.

Cloudy uses Apple's public UIKit pointer-lock API. Pointer lock is a preference, not a guarantee: iPadOS only grants it when the scene is active and full-screen, and the operating system may release it when those conditions stop being true.

Cloudy's web input bridge dispatches synthetic JavaScript mouse/pointer events. Those events are not trusted hardware events. A website, streaming client or game can reject them. The native custom pointer applies to Cloudy's WebKit surface; individual websites, video canvases, cross-origin frames or their own cursor implementations may ignore CSS pointer styling.

Cloudy does not use private Apple APIs, jailbreak methods, credential extraction, proxies or DRM circumvention. A free Cloudy app does not make a paid GeForce NOW tier or game free.

## Requirements

- macOS with Xcode 15.4 or later.
- XcodeGen.
- Rust stable toolchain and rustup.
- iPadOS 17.0 or later for the app.
- An external mouse/keyboard for the input customization features.
- A supported gamepad for GeForce NOW gameplay on iPad.

Install the build tools:

    brew install xcodegen
    rustup update stable
    rustup target add aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios

Generate the project:

    xcodegen generate
    open Cloudy.xcodeproj

## Build locally

Simulator:

    xcodebuild -project Cloudy.xcodeproj \
      -scheme Cloudy \
      -configuration Debug \
      -sdk iphonesimulator \
      -destination 'generic/platform=iOS Simulator' \
      CODE_SIGNING_ALLOWED=NO build

Physical iPad architecture (unsigned; this compiles but does not install):

    xcodebuild -project Cloudy.xcodeproj \
      -scheme Cloudy \
      -configuration Release \
      -sdk iphoneos \
      -destination 'generic/platform=iOS' \
      CODE_SIGNING_ALLOWED=NO build

Rust tests:

    cargo fmt --manifest-path rust-core/Cargo.toml --all -- --check
    cargo test --manifest-path rust-core/Cargo.toml --all-targets

## Download an unsigned IPA from GitHub Actions

The repository contains a workflow that builds the app for the physical iPad architecture with code signing disabled, verifies the app bundle and executable, packages the app as an IPA, checks the ZIP contents and uploads the file as a GitHub Actions artifact.

1. Open the repository's Actions tab.
2. Select Build unsigned iPad IPA artifact.
3. Open the newest successful run.
4. In Artifacts, download Cloudy-0.4.0-unsigned-IPA.
5. Extract the artifact ZIP to obtain Cloudy-0.4.0-unsigned.ipa.
6. Sign the IPA with your own Apple signing setup before installing it on an iPad.

An unsigned IPA is a package, not an install-ready signed app. iPadOS will not install/run it as-is. The workflow does not need Apple certificate or provisioning-profile secrets because it deliberately produces an unsigned app. The artifact is retained for 30 days.

## Sign it yourself

The unsigned IPA is intended for your own signing workflow. The signing process must use a valid Apple development/distribution identity and a provisioning profile that matches:

- Bundle identifier: app.itzmnyzzz.cloudy
- Platform: iOS/iPadOS
- Device: the target iPad, when using development/ad-hoc signing

Do not put private keys, certificate passwords or provisioning profiles in the public repository. Keep signing material in your own secure environment.

## Connect GeForce NOW on iPad

1. **Connect to a stable network.** NVIDIA recommends 5 GHz Wi-Fi or wired Ethernet where possible. Its published requirements list 15 Mbps for HD at up to 60 FPS and 25 Mbps for FHD at 60 FPS, and recommend less than 80 ms latency to an NVIDIA data center.
2. **Connect a controller.** Open iPad Settings → Bluetooth and pair a compatible controller. NVIDIA lists Xbox, PlayStation DualSense/DualShock and supported MFi controllers among supported controller families.
3. **Open Cloudy.** Tap **Try GeForce NOW in Cloudy** or the GeForce NOW quick-launch card. Cloudy requests the desktop webpage layout for the service.
4. **Test the NVIDIA page.** Sign in only on NVIDIA's official page. Cloudy does not request or store your NVIDIA password separately. If NVIDIA still shows its Safari Home Screen setup instructions or refuses to start a session, the embedded browser is not accepted by the service.
5. **Find a supported game.** Follow the game's store and publisher sign-in prompts. You may need to own the game. Successful sign-in does not guarantee streaming playback in WKWebView.
6. **Play with the controller.** On iPad, use the physical mouse/keyboard for menus and text entry; use the compatible controller for gameplay.
7. **Use Cloudy tools as needed.** Input Lab checks native pointer movement, Network Lab tests website reachability, and the session HUD gives access to browser navigation and pointer-lock controls.

### Useful official links

- GeForce NOW: https://play.geforcenow.com
- NVIDIA iPad keyboard/mouse guidance: https://nvidia.custhelp.com/app/answers/detail/a_id/5118
- NVIDIA system requirements: https://www.nvidia.com/en-us/geforce-now/system-reqs/

## CI

The iPadOS build workflow installs Rust and its iOS targets, runs Rust formatting and unit tests, generates the Xcode project, builds for Simulator and physical iPad architecture, and runs Swift unit tests on an iPad simulator.

The unsigned IPA workflow builds and uploads the iPad IPA artifact on pushes to main and on manual workflow dispatch.

## Project structure

- Sources/App — app entry point and persistent preferences.
- Sources/Bridge — C ABI header shared with the Rust input library.
- Sources/Browser — WKWebView host, pointer lock, native cursor styles and website-data controls.
- Sources/Views — dashboard, bookmark library, settings, diagnostics, network lab, connection guide and session UI.
- rust-core — Rust static library and Rust tests.
- scripts — Xcode build integration for Rust iOS static libraries.
- Tests — Swift preferences and bookmark tests.
- .github/workflows — iOS builds/tests and unsigned IPA artifact generation.

## License

MIT. See LICENSE.
