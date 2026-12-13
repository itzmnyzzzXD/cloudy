# Cloudy

Cloudy is a free, open-source, iPad-first cloud-gaming browser workspace. It provides a focused GeForce NOW launch page, a customizable browser session, saved launch links, and native iPad pointer controls.

## Features

- SwiftUI iPad dashboard with five accent themes: Arctic, Violet, Emerald, Amber and Graphite.
- Four cursor designs: Windows 11, Classic, Minimal and Crosshair.
- Native UIKit pointer-shape customization for the Cloudy browser surface.
- Best-effort website cursor styling for pages that honor CSS cursor rules.
- Native pointer-lock request and actual lock-state monitoring.
- Adjustable relative-movement sensitivity and scroll inversion.
- Persistent saved launch bookmarks with HTTP/HTTPS validation.
- Full-screen browser session with back, forward, reload, bookmark and hideable controls.
- Desktop/mobile webpage content-mode preference.
- Optional keep-awake behavior while a session is open.
- Input Lab to verify that pointer movement reaches Cloudy's native view.
- No Cloudy account, subscription, paid API, analytics SDK or third-party package.

## Important GeForce NOW and input limits

Cloudy opens NVIDIA's official web client at https://play.geforcenow.com. It does not implement NVIDIA's native streaming protocol or reproduce CloudGear's custom video-rendering engine.

NVIDIA's published iOS/iPadOS guidance says an external keyboard or mouse can be used to navigate game menus and enter text, but gameplay on iPad is limited to games that support a gamepad or partial gamepad input. A controller is therefore the dependable supported gameplay path on iPad.

Cloudy uses Apple's public UIKit pointer-lock API. Pointer lock hides and confines the pointer to the app when iPadOS grants the request. The system may decline it unless the app's scene is full-screen and active. The Input Lab measures pointer movement delivered to Cloudy's native view; it does not prove that a streaming service accepts gameplay events.

For sites that request browser pointer lock, Cloudy provides a native bridge that resolves its web-facing lock request only after UIKit reports that the native lock is active. Relative movement forwarded into page JavaScript uses synthetic DOM events. Synthetic events are not trusted hardware events (the isTrusted property remains false), and a website or game may reject them. Cloudy cannot turn them into trusted events, change NVIDIA's service-side input support, or promise mouse gameplay in GeForce NOW.

The native UIKit pointer shape affects the Cloudy browser surface. CSS cursor styling is best-effort only: websites, video canvases, cross-origin frames, or their own cursor implementations may ignore it.

Cloudy does not use private Apple APIs, jailbreak techniques, proxies, credential extraction or DRM circumvention. A free Cloudy app does not make a paid NVIDIA membership free.

## Build locally

Requirements: macOS, Xcode 15.4 or later, and XcodeGen.

    brew install xcodegen
    xcodegen generate
    open Cloudy.xcodeproj

Choose the Cloudy scheme and an iPad simulator or connected iPad. The minimum deployment target is iPadOS 17.0.

Simulator build:

    xcodebuild -project Cloudy.xcodeproj \
      -scheme Cloudy \
      -sdk iphonesimulator \
      -destination 'generic/platform=iOS Simulator' \
      CODE_SIGNING_ALLOWED=NO build

Physical-device architecture build (unsigned; this does not install):

    xcodebuild -project Cloudy.xcodeproj \
      -scheme Cloudy \
      -sdk iphoneos \
      -destination 'generic/platform=iOS' \
      CODE_SIGNING_ALLOWED=NO build

Unit tests are in Tests/CloudySettingsTests.swift and run in the Cloudy scheme.

## GitHub Actions builds

The .github/workflows/ios.yml workflow runs on pushes and pull requests. It generates the Xcode project, builds for the iPad Simulator, builds the iOS device architecture without signing, and runs unit tests on an available iPad simulator.

## Creating a signed development IPA

An iOS app needs a valid code signature to launch on a physical iPad. The repository includes .github/workflows/ipa.yml, which creates a development-signed IPA after signing assets are added to the repository's Actions secrets.

Required repository secrets:

- IOS_CERTIFICATE_BASE64 — base64-encoded Apple Development .p12 certificate.
- IOS_CERTIFICATE_PASSWORD — password used when exporting that .p12.
- IOS_PROVISIONING_PROFILE_BASE64 — base64-encoded iOS development provisioning profile matching bundle ID app.itzmnyzzz.cloudy and the target iPad's registered device ID.

Never commit a certificate, private key, provisioning profile, or signing password to the repository. Add them only through GitHub's encrypted repository secrets. Do not send them in chat.

After the secrets are configured, open Actions → Build signed iPad IPA → Run workflow. On success, download the Cloudy-development-IPA artifact from that workflow run.

A free Apple Account can be used with Xcode's Personal Team for on-device development testing, but its provisioning is temporary: Apple documents seven-day expiration for Personal Team app IDs and registered devices/profiles, plus limits on registered devices and installed apps. This is suitable for personal testing, not permanent distribution. See Apple's developer account guidance for current details.

For permanent distribution through TestFlight or the App Store, use the appropriate Apple Developer Program distribution signing workflow.

## Input setup

1. Connect a compatible external mouse and keyboard in iPad Settings.
2. Open Cloudy and select Launch GeForce NOW.
3. Sign in through NVIDIA's official website.
4. Use the Game control to request native pointer lock while Cloudy is full-screen and active.
5. Use Escape or the session controls to release the pointer lock.
6. Open Input Lab from the home screen or Settings to confirm that native pointer movement is reaching Cloudy.

The Input Lab deliberately distinguishes app-level mouse movement from GeForce NOW gameplay compatibility.

## Project structure

- Sources/App — app entry point and persistent settings.
- Sources/Views — dashboard, saved launches, input diagnostics, settings and browser session UI.
- Sources/Browser — WebKit host, native pointer lock, native cursor styling and input bridge.
- Tests — settings and bookmark unit tests.
- .github/workflows/ios.yml — simulator/device build and test checks.
- .github/workflows/ipa.yml — signed development IPA workflow.

## License

MIT. See LICENSE.
