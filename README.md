# Cloudy

Cloudy is a free, open-source, iPad-first cloud-gaming browser focused on GeForce NOW and external keyboard/mouse input.

## Included

- Native SwiftUI iPad app shell with a full-screen GeForce NOW browser.
- Public UIKit pointer-lock preference and lock-state monitoring.
- Custom Windows-style cursor themes for normal browsing.
- A best-effort bridge from native relative pointer movement to browser mouse events.
- Hardware keyboard support through WebKit, plus mouse sensitivity and scroll-direction preferences.
- Optional desktop-site user agent, persistent WebKit website data, back/forward and reload controls.
- No Cloudy account, subscription, paid API, analytics SDK or third-party package.

## Important compatibility note

Cloudy uses Apple's public UIViewController.prefersPointerLocked and UIPointerLockState APIs. The browser input bridge emits synthetic DOM mouse events from native pointer movement. Some remote-play clients or games may reject synthetic events, require trusted browser events, or require a vendor-specific streaming client. Therefore mouse-and-keyboard gameplay is **experimental**, not guaranteed for every GeForce NOW game.

Cloudy does not implement NVIDIA's native GeForce NOW streaming protocol or CloudGear's custom video renderer. It opens NVIDIA's official web client at https://play.geforcenow.com. NVIDIA currently documents gamepad support as the dependable input option on iPad; browser mouse/keyboard support is limited. A compatible GeForce NOW account and any required NVIDIA membership remain separate from Cloudy.

Cloudy does not use private Apple APIs, jailbreak techniques, proxies, credential extraction or DRM circumvention. It cannot make a paid GeForce NOW tier free.

## Build

Requirements: macOS with Xcode 15.4 or later, and XcodeGen.

    brew install xcodegen
    xcodegen generate
    open Cloudy.xcodeproj

Select the Cloudy scheme and an iPad simulator or a connected iPad. The app targets iPadOS 17.0+.

You can also build an unsigned simulator app from Terminal:

    xcodebuild -project Cloudy.xcodeproj \
      -scheme Cloudy \
      -sdk iphonesimulator \
      -destination 'generic/platform=iOS Simulator' \
      CODE_SIGNING_ALLOWED=NO build

## Input setup

1. Connect a Bluetooth, USB-C or Magic Keyboard mouse/keyboard in iPad Settings.
2. Open Cloudy and choose Launch GeForce NOW.
3. Sign in through NVIDIA's official page.
4. Start a game, then tap Game Mode to request native pointer lock. The app must be full-screen for iPadOS to consider the request.
5. Leave Game Mode from the app toolbar to release the pointer.

The system may decline pointer lock, for example while the app is not full-screen or not active. Cloudy displays the actual lock state rather than claiming the pointer is locked.

## Project structure

- Sources/App — app entry point and settings model.
- Sources/Views — SwiftUI home, settings and browser session UI.
- Sources/Browser — WKWebView host, native pointer lock and input bridge.
- .github/workflows/ios.yml — simulator build check.

## License

MIT. See LICENSE.
