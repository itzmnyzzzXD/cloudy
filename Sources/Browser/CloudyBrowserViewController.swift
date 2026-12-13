import UIKit
import WebKit

@MainActor
final class CloudyBrowserViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private let settings: CloudySettings
    private weak var session: CloudyBrowserSessionModel?
    private let startURL: URL
    private var browser: WKWebView!
    private var gameModeRequested = false
    private var previousPointerLocation: CGPoint?
    private var lockObserver: NSObjectProtocol?
    private var pointerStyler: CloudyPointerStyleProvider?

    init(settings: CloudySettings, session: CloudyBrowserSessionModel, startURL: URL) {
        self.settings = settings
        self.session = session
        self.startURL = startURL
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var prefersPointerLocked: Bool {
        gameModeRequested
    }

    override var prefersStatusBarHidden: Bool {
        gameModeRequested
    }

    override var keyCommands: [UIKeyCommand]? {
        var commands = [
            UIKeyCommand(input: "r", modifierFlags: .command, action: #selector(reloadFromKeyboard)),
            UIKeyCommand(input: "[", modifierFlags: .command, action: #selector(goBackFromKeyboard)),
            UIKeyCommand(input: "]", modifierFlags: .command, action: #selector(goForwardFromKeyboard))
        ]

        if gameModeRequested {
            commands.append(
                UIKeyCommand(
                    input: UIKeyCommand.inputEscape,
                    modifierFlags: [],
                    action: #selector(releasePointerLock)
                )
            )
        }
        return commands
    }

    @objc private func reloadFromKeyboard() {
        reloadPage()
    }

    @objc private func goBackFromKeyboard() {
        goBack()
    }

    @objc private func goForwardFromKeyboard() {
        goForward()
    }

    @objc private func releasePointerLock() {
        setGameMode(false)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureBrowser()
        configurePointerTracking()

        lockObserver = NotificationCenter.default.addObserver(
            forName: UIPointerLockState.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPointerLockState()
            }
        }

        browser.load(URLRequest(url: startURL))
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        browser.becomeFirstResponder()
        setNeedsUpdateOfPrefersPointerLocked()
        refreshPointerLockState()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setGameMode(false)
    }

    deinit {
        if let lockObserver {
            NotificationCenter.default.removeObserver(lockObserver)
        }
    }

    func updateSettings() {
        guard browser != nil else { return }

        pointerStyler?.cursorStyle = settings.cursorStyle
        pointerStyler?.cursorSize = CGFloat(settings.cursorSize)
        applyCursorStyle()

        browser.evaluateJavaScript(
            "window.__cloudyNativeInput?.setInvertScroll(\(settings.invertScroll ? "true" : "false"));",
            completionHandler: nil
        )

        UIApplication.shared.isIdleTimerDisabled = settings.keepScreenAwake
    }

    func setGameMode(_ enabled: Bool) {
        if gameModeRequested == enabled {
            setNeedsUpdateOfPrefersPointerLocked()
            refreshPointerLockState()
            return
        }

        gameModeRequested = enabled
        session?.setRequested(enabled)

        if !enabled {
            previousPointerLocation = nil
        }

        setNeedsUpdateOfPrefersPointerLocked()
        refreshPointerLockState()
    }

    func tearDown() {
        setGameMode(false)
        browser?.stopLoading()
        browser?.configuration.userContentController.removeScriptMessageHandler(forName: "cloudyInput")
        browser?.navigationDelegate = nil
        browser?.uiDelegate = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func goBack() {
        guard browser.canGoBack else { return }
        browser.goBack()
    }

    func goForward() {
        guard browser.canGoForward else { return }
        browser.goForward()
    }

    func reloadPage() {
        browser.reload()
    }

    private func configureBrowser() {
        let contentController = WKUserContentController()
        contentController.add(self, name: "cloudyInput")

        let cursorData = Data(settings.cursorStyle.svg(size: settings.cursorSize).utf8).base64EncodedString()
        let cursorScript = Self.cursorInstallerScript.replacingOccurrences(
            of: "__INITIAL_CURSOR__",
            with: cursorData
        )

        contentController.addUserScript(
            WKUserScript(
                source: Self.inputBridgeScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        contentController.addUserScript(
            WKUserScript(
                source: cursorScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.defaultWebpagePreferences.preferredContentMode = settings.useDesktopSite ? .desktop : .mobile

        browser = WKWebView(frame: .zero, configuration: configuration)
        browser.translatesAutoresizingMaskIntoConstraints = false
        browser.backgroundColor = .black
        browser.isOpaque = false
        browser.scrollView.backgroundColor = .black
        browser.scrollView.contentInsetAdjustmentBehavior = .never
        browser.scrollView.bounces = false
        browser.allowsBackForwardNavigationGestures = true
        browser.navigationDelegate = self
        browser.uiDelegate = self

        let styler = CloudyPointerStyleProvider(style: settings.cursorStyle, size: CGFloat(settings.cursorSize))
        pointerStyler = styler
        browser.addInteraction(UIPointerInteraction(delegate: styler))

        view.addSubview(browser)
        NSLayoutConstraint.activate([
            browser.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            browser.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            browser.topAnchor.constraint(equalTo: view.topAnchor),
            browser.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func configurePointerTracking() {
        let hover = UIHoverGestureRecognizer(target: self, action: #selector(handlePointerHover(_:)))
        hover.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
        hover.cancelsTouchesInView = false
        hover.delaysTouchesBegan = false
        browser.addGestureRecognizer(hover)
    }

    @objc private func handlePointerHover(_ recognizer: UIHoverGestureRecognizer) {
        let location = recognizer.location(in: browser)

        switch recognizer.state {
        case .began:
            previousPointerLocation = location

        case .changed:
            let previous = previousPointerLocation
            previousPointerLocation = location

            guard
                let previous,
                view.window?.windowScene?.pointerLockState?.isLocked == true
            else {
                return
            }

            let transformed = cloudy_transform_delta(
                Double(location.x - previous.x),
                Double(location.y - previous.y),
                settings.mouseSensitivity,
                settings.pointerAcceleration
            )
            let deltaX = CGFloat(transformed.dx)
            let deltaY = CGFloat(transformed.dy)
            guard abs(deltaX) > 0.01 || abs(deltaY) > 0.01 else { return }
            sendRelativePointerMovement(x: deltaX, y: deltaY)

        case .ended, .cancelled, .failed:
            previousPointerLocation = nil

        default:
            break
        }
    }

    private func sendRelativePointerMovement(x: CGFloat, y: CGFloat) {
        let script = String(
            format: "window.__cloudyNativeInput?.move(%.3f, %.3f);",
            locale: Locale(identifier: "en_US_POSIX"),
            arguments: [Double(x), Double(y)]
        )
        browser.evaluateJavaScript(script, completionHandler: nil)
    }

    private func refreshPointerLockState() {
        let isLocked = view.window?.windowScene?.pointerLockState?.isLocked ?? false
        session?.setLocked(isLocked)

        browser?.evaluateJavaScript(
            "window.__cloudyNativeInput?.setLocked(\(isLocked ? "true" : "false"));",
            completionHandler: nil
        )

        if !isLocked {
            previousPointerLocation = nil
        }
    }

    private func applyCursorStyle() {
        let svg = settings.cursorStyle.svg(size: settings.cursorSize)
        let encoded = Data(svg.utf8).base64EncodedString()
        let script = "window.__cloudySetCursor?.('\(encoded)');"
        browser?.evaluateJavaScript(script, completionHandler: nil)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard
            message.name == "cloudyInput",
            let body = message.body as? [String: Any],
            let type = body["type"] as? String
        else {
            return
        }

        switch type {
        case "lock":
            setGameMode(true)
        case "unlock":
            setGameMode(false)
        default:
            break
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        session?.setLoading(true)
        session?.updatePage(
            title: "Loading…",
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        session?.setLoading(false)
        session?.updatePage(
            title: webView.title,
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
        updateSettings()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        session?.setLoading(false)
        session?.updatePage(
            title: "Page failed to load",
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        session?.setLoading(false)
        session?.updatePage(
            title: "Connection failed",
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        preferences: WKWebpagePreferences,
        decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel, preferences)
            return
        }

        preferences.preferredContentMode = settings.useDesktopSite ? .desktop : .mobile

        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
            decisionHandler(.cancel, preferences)
            return
        }

        switch url.scheme?.lowercased() {
        case "https", "http":
            decisionHandler(.allow, preferences)
        case "mailto", "tel":
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel, preferences)
        default:
            decisionHandler(.cancel, preferences)
        }
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }

    private static let cursorInstallerScript = """
    (() => {
      window.__cloudySetCursor = (base64) => {
        try {
          let style = document.getElementById("__cloudy_cursor_style");
          if (!style) {
            style = document.createElement("style");
            style.id = "__cloudy_cursor_style";
            (document.head || document.documentElement).appendChild(style);
          }
          const cursor = 'url("data:image/svg+xml;base64,' + base64 + '") 2 2, auto';
          style.textContent = 'html, body, * { cursor: ' + cursor + ' !important; } input, textarea, [contenteditable="true"] { cursor: text !important; }';
        } catch (_) {}
      };
      window.__cloudySetCursor("__INITIAL_CURSOR__");
    })();
    """

    private static let inputBridgeScript = """
    (() => {
      const nativeBridge = window.webkit && window.webkit.messageHandlers
        ? window.webkit.messageHandlers.cloudyInput
        : null;

      let nativeLocked = false;
      let lockedElement = null;
      let invertScroll = false;
      let pendingLock = null;

      const dispatchLockChange = () => {
        try { document.dispatchEvent(new Event("pointerlockchange")); } catch (_) {}
      };

      try {
        Object.defineProperty(document, "pointerLockElement", {
          configurable: true,
          get: () => nativeLocked ? lockedElement : null
        });

        Element.prototype.requestPointerLock = function() {
          const requestedElement = this;
          return new Promise((resolve, reject) => {
            if (!nativeBridge) {
              reject(new DOMException("Native pointer lock is unavailable.", "NotSupportedError"));
              return;
            }

            lockedElement = requestedElement;
            pendingLock = { resolve, reject };
            nativeBridge.postMessage({ type: "lock" });

            window.setTimeout(() => {
              if (!nativeLocked && pendingLock && pendingLock.reject === reject) {
                pendingLock = null;
                lockedElement = null;
                reject(new DOMException("iPadOS did not grant pointer lock.", "NotAllowedError"));
              }
            }, 1800);
          });
        };

        document.exitPointerLock = function() {
          if (nativeBridge) nativeBridge.postMessage({ type: "unlock" });
        };
      } catch (_) {}

      window.__cloudyNativeInput = {
        setLocked(value) {
          const wasLocked = nativeLocked;
          nativeLocked = Boolean(value);

          if (nativeLocked && pendingLock) {
            const request = pendingLock;
            pendingLock = null;
            request.resolve();
          }

          if (!nativeLocked) {
            lockedElement = null;
          }

          if (wasLocked !== nativeLocked) {
            dispatchLockChange();
          }
        },

        setInvertScroll(value) {
          invertScroll = Boolean(value);
        },

        move(dx, dy) {
          if (!nativeLocked) return;

          const target = lockedElement || document;
          const mouseEvent = new MouseEvent("mousemove", {
            bubbles: true,
            cancelable: true,
            view: window,
            clientX: 0,
            clientY: 0,
            buttons: 0
          });

          try {
            Object.defineProperty(mouseEvent, "movementX", { get: () => dx });
            Object.defineProperty(mouseEvent, "movementY", { get: () => dy });
          } catch (_) {}

          target.dispatchEvent(mouseEvent);

          if (typeof PointerEvent !== "undefined") {
            const pointerEvent = new PointerEvent("pointermove", {
              bubbles: true,
              cancelable: true,
              pointerType: "mouse",
              isPrimary: true,
              clientX: 0,
              clientY: 0,
              buttons: 0
            });

            try {
              Object.defineProperty(pointerEvent, "movementX", { get: () => dx });
              Object.defineProperty(pointerEvent, "movementY", { get: () => dy });
            } catch (_) {}

            target.dispatchEvent(pointerEvent);
          }
        }
      };

      window.addEventListener("wheel", (event) => {
        if (!invertScroll) return;

        const originalDeltaY = event.deltaY;
        const originalDeltaX = event.deltaX;

        try {
          Object.defineProperty(event, "deltaY", { get: () => -originalDeltaY });
          Object.defineProperty(event, "deltaX", { get: () => -originalDeltaX });
        } catch (_) {}
      }, { capture: true, passive: true });
    })();
    """
}

@MainActor
private final class CloudyPointerStyleProvider: NSObject, UIPointerInteractionDelegate {
    var cursorStyle: CloudyCursorStyle
    var cursorSize: CGFloat

    init(style: CloudyCursorStyle, size: CGFloat) {
        cursorStyle = style
        cursorSize = size
    }

    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion) -> UIPointerStyle? {
        let scale = max(0.55, min(1.45, cursorSize / 28))
        let path = UIBezierPath()

        switch cursorStyle {
        case .windows11:
            path.move(to: CGPoint(x: 2, y: 1))
            path.addLine(to: CGPoint(x: 2, y: 29))
            path.addLine(to: CGPoint(x: 9, y: 22))
            path.addLine(to: CGPoint(x: 14, y: 34))
            path.addLine(to: CGPoint(x: 19, y: 32))
            path.addLine(to: CGPoint(x: 14, y: 20))
            path.addLine(to: CGPoint(x: 25, y: 20))
            path.close()
        case .classic:
            path.move(to: CGPoint(x: 2, y: 1))
            path.addLine(to: CGPoint(x: 2, y: 26))
            path.addLine(to: CGPoint(x: 8, y: 20))
            path.addLine(to: CGPoint(x: 12, y: 30))
            path.addLine(to: CGPoint(x: 16, y: 28))
            path.addLine(to: CGPoint(x: 12, y: 18))
            path.addLine(to: CGPoint(x: 22, y: 18))
            path.close()
        case .minimal:
            path.append(UIBezierPath(ovalIn: CGRect(x: 6, y: 6, width: 12, height: 12)))
        case .crosshair:
            path.move(to: CGPoint(x: 11, y: 0))
            path.addLine(to: CGPoint(x: 17, y: 0))
            path.addLine(to: CGPoint(x: 17, y: 8))
            path.addLine(to: CGPoint(x: 24, y: 8))
            path.addLine(to: CGPoint(x: 24, y: 14))
            path.addLine(to: CGPoint(x: 17, y: 14))
            path.addLine(to: CGPoint(x: 17, y: 24))
            path.addLine(to: CGPoint(x: 11, y: 24))
            path.addLine(to: CGPoint(x: 11, y: 14))
            path.addLine(to: CGPoint(x: 4, y: 14))
            path.addLine(to: CGPoint(x: 4, y: 8))
            path.addLine(to: CGPoint(x: 11, y: 8))
            path.close()
        }

        path.apply(CGAffineTransform(scaleX: scale, y: scale))
        let shape = UIPointerShape.path(path)
        return UIPointerStyle(shape: shape, constrainedAxes: [])
    }
}


@MainActor
enum CloudyWebsiteDataCleaner {
    static func clear(completion: @escaping () -> Void) {
        let store = WKWebsiteDataStore.default()
        store.removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
            modifiedSince: Date.distantPast,
            completionHandler: completion
        )
    }
}
