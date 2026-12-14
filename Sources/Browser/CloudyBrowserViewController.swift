import UIKit
import WebKit
import GameController

@MainActor
final class CloudyBrowserViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private let settings: CloudySettings
    private weak var session: CloudyBrowserSessionModel?
    private let startURL: URL
    private var browser: WKWebView!
    private var gameModeRequested = false
    private var lockObserver: NSObjectProtocol?
    private var mouseObservers: [NSObjectProtocol] = []
    private var connectedMice: [GCMouse] = []
    private var activeObserver: NSObjectProtocol?
    private var pointerStyler: CloudyPointerStyleProvider?
    private var cursorOverlay: CloudyCursorOverlayView?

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

    override var prefersHomeIndicatorAutoHidden: Bool {
        gameModeRequested
    }

    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        gameModeRequested ? .all : []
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
        configureRawMouseInput()

        lockObserver = NotificationCenter.default.addObserver(
            forName: UIPointerLockState.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPointerLockState()
            }
        }

        activeObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.gameModeRequested {
                    self.requestPointerLock()
                } else {
                    self.refreshPointerLockState()
                }
            }
        }

        browser.load(URLRequest(url: startURL))
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        browser.becomeFirstResponder()
        if settings.autoEnterGamingMode {
            setGameMode(true)
        } else {
            setNeedsUpdateOfPrefersPointerLocked()
            refreshPointerLockState()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setGameMode(false)
    }

    deinit {
        if let lockObserver {
            NotificationCenter.default.removeObserver(lockObserver)
        }
        if let activeObserver {
            NotificationCenter.default.removeObserver(activeObserver)
        }
        mouseObservers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    func updateSettings() {
        guard browser != nil else { return }

        pointerStyler?.cursorStyle = settings.cursorStyle
        pointerStyler?.cursorSize = CGFloat(settings.cursorSize)
        pointerStyler?.usesNativeOverlay = gameModeRequested
        updateCursorOverlay()
        applyCursorStyle()

        browser.evaluateJavaScript(
            "window.__cloudyNativeInput?.setInvertScroll(\(settings.invertScroll ? "true" : "false"));",
            completionHandler: nil
        )

        UIApplication.shared.isIdleTimerDisabled = settings.keepScreenAwake
    }

    func setGameMode(_ enabled: Bool) {
        if gameModeRequested == enabled {
            if enabled {
                browser?.becomeFirstResponder()
            }
            setNeedsUpdateOfPrefersPointerLocked()
            setNeedsUpdateOfHomeIndicatorAutoHidden()
            setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
            refreshPointerLockState()
            return
        }

        gameModeRequested = enabled
        session?.setRequested(enabled)

        if enabled {
            browser?.becomeFirstResponder()
        }

        pointerStyler?.usesNativeOverlay = enabled
        updateCursorOverlay()
        setNeedsUpdateOfPrefersPointerLocked()
        setNeedsUpdateOfHomeIndicatorAutoHidden()
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
        refreshPointerLockState()
    }

    /// Reasserts the app's pointer-lock preference. iPadOS still decides
    /// whether the scene is eligible and whether the lock is granted.
    func requestPointerLock() {
        guard gameModeRequested else {
            setGameMode(true)
            return
        }

        browser?.becomeFirstResponder()
        setNeedsUpdateOfPrefersPointerLocked()
        refreshPointerLockState()
    }

    func tearDown() {
        setGameMode(false)
        mouseObservers.forEach { NotificationCenter.default.removeObserver($0) }
        mouseObservers.removeAll()
        connectedMice.forEach { $0.mouseInput?.mouseMovedHandler = nil }
        connectedMice.removeAll()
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

        let overlay = CloudyCursorOverlayView(frame: .zero)
        cursorOverlay = overlay
        view.addSubview(overlay)

        NSLayoutConstraint.activate([
            browser.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            browser.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            browser.topAnchor.constraint(equalTo: view.topAnchor),
            browser.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlay.leadingAnchor.constraint(equalTo: browser.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: browser.trailingAnchor),
            overlay.topAnchor.constraint(equalTo: browser.topAnchor),
            overlay.bottomAnchor.constraint(equalTo: browser.bottomAnchor)
        ])

        updateCursorOverlay()
    }

    private func configurePointerTracking() {
        let hover = UIHoverGestureRecognizer(target: self, action: #selector(handlePointerHover(_:)))
        hover.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
        hover.cancelsTouchesInView = false
        hover.delaysTouchesBegan = false
        browser.addGestureRecognizer(hover)
    }

    /// Game Controller exposes unaccelerated physical mouse deltas. Use those
    /// only while iPadOS has granted this full-screen scene pointer lock.
    private func configureRawMouseInput() {
        let names: [Notification.Name] = [
            Notification.Name.GCMouseDidConnect,
            Notification.Name.GCMouseDidDisconnect,
            Notification.Name.GCMouseDidBecomeCurrent
        ]

        for name in names {
            let observer = NotificationCenter.default.addObserver(
                forName: name,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.refreshConnectedMice()
                }
            }
            mouseObservers.append(observer)
        }

        refreshConnectedMice()
    }

    private func refreshConnectedMice() {
        connectedMice.forEach { $0.mouseInput?.mouseMovedHandler = nil }
        connectedMice = GCMouse.mice()

        for mouse in connectedMice {
            guard let input = mouse.mouseInput else { continue }
            input.mouseMovedHandler = { [weak self] _, deltaX, deltaY in
                DispatchQueue.main.async { [weak self] in
                    self?.handleRawMouseDelta(x: deltaX, y: deltaY)
                }
            }
        }
    }

    private func handleRawMouseDelta(x: Float, y: Float) {
        guard gameModeRequested, isPointerLocked else { return }

        let transformed = cloudy_transform_delta(
            Double(x),
            Double(y),
            settings.mouseSensitivity,
            settings.pointerAcceleration
        )
        let deltaX = CGFloat(transformed.dx)
        let deltaY = CGFloat(transformed.dy)
        guard abs(deltaX) > 0.01 || abs(deltaY) > 0.01 else { return }
        sendRelativePointerMovement(x: deltaX, y: deltaY)
    }

    @objc private func handlePointerHover(_ recognizer: UIHoverGestureRecognizer) {
        guard !isPointerLocked else { return }
        let location = recognizer.location(in: browser)
        switch recognizer.state {
        case .began, .changed:
            cursorOverlay?.move(to: location)
        default:
            break
        }
    }

    private var isPointerLocked: Bool {
        view.window?.windowScene?.pointerLockState?.isLocked == true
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
        updateCursorOverlay(isLocked: isLocked)

        browser?.evaluateJavaScript(
            "window.__cloudyNativeInput?.setLocked(\(isLocked ? "true" : "false"));",
            completionHandler: nil
        )

    }

    private func updateCursorOverlay(isLocked: Bool? = nil) {
        let locked = isLocked ?? (view.window?.windowScene?.pointerLockState?.isLocked ?? false)
        pointerStyler?.usesNativeOverlay = gameModeRequested
        cursorOverlay?.configure(
            mode: settings.cursorRenderingMode,
            size: CGFloat(settings.cursorSize),
            accentColor: settings.cursorAccent.uiColor,
            opacity: CGFloat(settings.cursorOpacity),
            reticleScale: CGFloat(settings.reticleScale),
            showAimReticle: settings.showAimReticle,
            isGamingMode: gameModeRequested,
            isPointerLocked: locked
        )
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
        if gameModeRequested {
            requestPointerLock()
        }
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

        // NVIDIA's iPad player must be launched as a Safari Home Screen web app.
        // Never render its unsupported setup page inside Cloudy's WKWebView.
        if Self.isGeForceNowURL(url), navigationAction.targetFrame?.isMainFrame != false {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel, preferences)
            return
        }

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

    private static func isGeForceNowURL(_ url: URL) -> Bool {
        let host = url.host?.lowercased() ?? ""
        return host == "geforcenow.com" || host.hasSuffix(".geforcenow.com")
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
private final class CloudyCursorOverlayView: UIView {
    private var renderingMode: CloudyCursorRenderingMode = .cloudy
    private var cursorSize: CGFloat = 28
    private var accentColor: UIColor = .systemTeal
    private var cursorOpacity: CGFloat = 1
    private var reticleScale: CGFloat = 1
    private var showAimReticle = true
    private var isGamingMode = false
    private var isPointerLocked = false
    private var hasPointerLocation = false
    private var pointerLocation = CGPoint(x: 40, y: 40)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        isHidden = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        isHidden = true
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if isPointerLocked {
            pointerLocation = CGPoint(x: bounds.midX, y: bounds.midY)
            setNeedsDisplay()
        }
    }

    func configure(
        mode: CloudyCursorRenderingMode,
        size: CGFloat,
        accentColor: UIColor,
        opacity: CGFloat,
        reticleScale: CGFloat,
        showAimReticle: Bool,
        isGamingMode: Bool,
        isPointerLocked: Bool
    ) {
        renderingMode = mode
        cursorSize = max(16, min(48, size))
        self.accentColor = accentColor
        cursorOpacity = max(0.35, min(1, opacity))
        self.reticleScale = max(0.65, min(1.75, reticleScale))
        self.showAimReticle = showAimReticle
        self.isGamingMode = isGamingMode
        self.isPointerLocked = isPointerLocked
        isHidden = !isGamingMode
        if isPointerLocked {
            pointerLocation = CGPoint(x: bounds.midX, y: bounds.midY)
        } else if !isGamingMode {
            hasPointerLocation = false
        }
        setNeedsDisplay()
    }

    func move(to point: CGPoint) {
        guard isGamingMode, !isPointerLocked else { return }
        let inset = max(2, cursorSize * 0.15)
        pointerLocation = CGPoint(
            x: min(max(point.x, inset), max(inset, bounds.width - inset)),
            y: min(max(point.y, inset), max(inset, bounds.height - inset))
        )
        hasPointerLocation = true
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard isGamingMode, let context = UIGraphicsGetCurrentContext() else { return }

        context.saveGState()
        context.setAlpha(cursorOpacity)

        if isPointerLocked && showAimReticle {
            drawAimReticle(in: context)
        } else if isPointerLocked || hasPointerLocation {
            drawArrow(in: context)
        }

        context.restoreGState()
    }

    private func drawArrow(in context: CGContext) {
        let scale = max(0.6, min(1.5, cursorSize / 28))
        let path = UIBezierPath()

        if renderingMode == .robloxLike {
            path.move(to: CGPoint(x: 2, y: 1))
            path.addLine(to: CGPoint(x: 2, y: 29))
            path.addLine(to: CGPoint(x: 9, y: 22))
            path.addLine(to: CGPoint(x: 14, y: 34))
            path.addLine(to: CGPoint(x: 19, y: 32))
            path.addLine(to: CGPoint(x: 14, y: 20))
            path.addLine(to: CGPoint(x: 25, y: 20))
            path.close()
        } else {
            path.move(to: CGPoint(x: 2, y: 1))
            path.addLine(to: CGPoint(x: 2, y: 28))
            path.addLine(to: CGPoint(x: 9, y: 21))
            path.addLine(to: CGPoint(x: 15, y: 34))
            path.addLine(to: CGPoint(x: 20, y: 31))
            path.addLine(to: CGPoint(x: 14, y: 19))
            path.addLine(to: CGPoint(x: 26, y: 17))
            path.close()
        }

        context.saveGState()
        context.translateBy(x: pointerLocation.x, y: pointerLocation.y)
        context.scaleBy(x: scale, y: scale)
        context.setShadow(
            offset: CGSize(width: 0, height: 2),
            blur: 4,
            color: UIColor.black.withAlphaComponent(0.55).cgColor
        )

        UIColor.black.setStroke()
        path.lineWidth = renderingMode == .robloxLike ? 3.4 : 3.0
        path.stroke()

        UIColor.white.setFill()
        path.fill()

        if renderingMode == .cloudy {
            accentColor.setStroke()
            path.lineWidth = 1.15
            path.stroke()
        }

        context.restoreGState()
    }

    private func drawAimReticle(in context: CGContext) {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius: CGFloat = (renderingMode == .robloxLike ? 7 : 9) * reticleScale

        context.saveGState()
        context.setShadow(
            offset: .zero,
            blur: 5,
            color: UIColor.black.withAlphaComponent(0.8).cgColor
        )

        let ring = UIBezierPath(ovalIn: CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
        UIColor.white.setStroke()
        ring.lineWidth = renderingMode == .robloxLike ? 1.5 : 1.8
        ring.stroke()

        let ticks = UIBezierPath()
        let reach: CGFloat = (renderingMode == .robloxLike ? 15 : 18) * reticleScale
        ticks.move(to: CGPoint(x: center.x - reach, y: center.y))
        ticks.addLine(to: CGPoint(x: center.x - radius - 3, y: center.y))
        ticks.move(to: CGPoint(x: center.x + radius + 3, y: center.y))
        ticks.addLine(to: CGPoint(x: center.x + reach, y: center.y))
        ticks.move(to: CGPoint(x: center.x, y: center.y - reach))
        ticks.addLine(to: CGPoint(x: center.x, y: center.y - radius - 3))
        ticks.move(to: CGPoint(x: center.x, y: center.y + radius + 3))
        ticks.addLine(to: CGPoint(x: center.x, y: center.y + reach))
        UIColor.white.setStroke()
        ticks.lineWidth = 1.5
        ticks.stroke()

        let centerDotSize: CGFloat = renderingMode == .robloxLike ? 2.5 : 3.5
        accentColor.setFill()
        let centerDot = UIBezierPath(ovalIn: CGRect(
            x: center.x - centerDotSize / 2,
            y: center.y - centerDotSize / 2,
            width: centerDotSize,
            height: centerDotSize
        ))
        centerDot.fill()
        context.restoreGState()
    }
}

@MainActor
private final class CloudyPointerStyleProvider: NSObject, UIPointerInteractionDelegate {
    var cursorStyle: CloudyCursorStyle
    var cursorSize: CGFloat
    var usesNativeOverlay = false

    init(style: CloudyCursorStyle, size: CGFloat) {
        cursorStyle = style
        cursorSize = size
    }

    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion) -> UIPointerStyle? {
        if usesNativeOverlay {
            return UIPointerStyle.hidden()
        }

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
