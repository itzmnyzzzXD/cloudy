import UIKit
import WebKit

@MainActor
final class CloudyBrowserViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private let settings: CloudySettings
    private weak var session: CloudyBrowserSessionModel?
    private var browser: WKWebView!
    private var gameModeRequested = false
    private var previousPointerLocation: CGPoint?
    private var lockObserver: NSObjectProtocol?
    private let startURL = URL(string: "https://play.geforcenow.com")!

    private static let desktopUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

    init(settings: CloudySettings, session: CloudyBrowserSessionModel) {
        self.settings = settings
        self.session = session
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
        guard gameModeRequested else { return nil }
        return [
            UIKeyCommand(
                input: UIKeyCommand.inputEscape,
                modifierFlags: [],
                action: #selector(releasePointerLock)
            )
        ]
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
        browser.customUserAgent = settings.useDesktopSite ? Self.desktopUserAgent : nil
        applyCursorStyle()
        browser.evaluateJavaScript(
            "window.__cloudyNativeInput?.setInvertScroll(\(settings.invertScroll ? "true" : "false"));",
            completionHandler: nil
        )
    }

    func setGameMode(_ enabled: Bool) {
        guard gameModeRequested != enabled else { return }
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

        let cursorData = Data(settings.cursorStyle.svg.utf8).base64EncodedString()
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
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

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
        browser.customUserAgent = settings.useDesktopSite ? Self.desktopUserAgent : nil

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

            let deltaX = (location.x - previous.x) * settings.mouseSensitivity
            let deltaY = (location.y - previous.y) * settings.mouseSensitivity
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
        let encoded = Data(settings.cursorStyle.svg.utf8).base64EncodedString()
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

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        session?.updatePage(
            title: webView.title,
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
        updateSettings()
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        session?.updatePage(
            title: "Loading…",
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        session?.updatePage(
            title: "Page failed to load",
            url: webView.url,
            canGoBack: webView.canGoBack,
            canGoForward: webView.canGoForward
        )
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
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
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }

        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
            decisionHandler(.cancel)
            return
        }

        let scheme = url.scheme?.lowercased()
        decisionHandler((scheme == "https" || scheme == "http") ? .allow : .cancel)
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
          const cursor = 'url("data:image/svg+xml;base64,' + base64 + '") 2 2, default';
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

      let locked = false;
      let lockedElement = null;
      let invertScroll = false;

      const emitLockChange = () => {
        try { document.dispatchEvent(new Event("pointerlockchange")); } catch (_) {}
      };

      try {
        if (!("pointerLockElement" in document)) {
          Object.defineProperty(document, "pointerLockElement", {
            configurable: true,
            get: () => locked ? lockedElement : null
          });
        }
      } catch (_) {}

      try {
        if (!Element.prototype.requestPointerLock) {
          Element.prototype.requestPointerLock = function() {
            lockedElement = this;
            if (nativeBridge) nativeBridge.postMessage({ type: "lock" });
            return Promise.resolve();
          };
        }
        if (!document.exitPointerLock) {
          document.exitPointerLock = function() {
            if (nativeBridge) nativeBridge.postMessage({ type: "unlock" });
          };
        }
      } catch (_) {}

      window.__cloudyNativeInput = {
        setLocked(value) {
          locked = Boolean(value);
          if (!locked) lockedElement = null;
          emitLockChange();
        },
        setInvertScroll(value) {
          invertScroll = Boolean(value);
        },
        move(dx, dy) {
          if (!locked) return;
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
              clientX: 0,
              clientY: 0
            });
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
