import SwiftUI

@MainActor
final class CloudyBrowserSessionModel: ObservableObject {
    @Published private(set) var isLocked = false
    @Published private(set) var gameModeRequested = false
    @Published private(set) var pageTitle = "GeForce NOW"
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var isLoading = false
    @Published private(set) var currentURL: URL

    weak var controller: CloudyBrowserViewController?

    init(startURL: URL) {
        currentURL = startURL
    }

    func attach(_ controller: CloudyBrowserViewController) {
        self.controller = controller
    }

    func toggleGameMode() {
        controller?.setGameMode(!gameModeRequested)
    }

    func requestPointerLock() {
        controller?.requestPointerLock()
    }

    func goBack() {
        controller?.goBack()
    }

    func goForward() {
        controller?.goForward()
    }

    func reload() {
        controller?.reloadPage()
    }

    func setRequested(_ value: Bool) {
        gameModeRequested = value
    }

    func setLocked(_ value: Bool) {
        isLocked = value
    }

    func setLoading(_ value: Bool) {
        isLoading = value
    }

    func updatePage(title: String?, url: URL?, canGoBack: Bool, canGoForward: Bool) {
        if let title, !title.isEmpty {
            pageTitle = title
        }
        if let url {
            currentURL = url
        }
        self.canGoBack = canGoBack
        self.canGoForward = canGoForward
    }
}

struct CloudyBrowserSessionView: View {
    @EnvironmentObject private var settings: CloudySettings
    @Environment(\.dismiss) private var dismiss
    @StateObject private var session: CloudyBrowserSessionModel
    @State private var controlsVisible = true
    @State private var bookmarkMessage = ""
    @State private var showingBookmarkAlert = false

    init(startURL: URL) {
        _session = StateObject(wrappedValue: CloudyBrowserSessionModel(startURL: startURL))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CloudyBrowserHost(settings: settings, session: session)
                .ignoresSafeArea()

            if controlsVisible {
                VStack {
                    sessionBar
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            } else {
                VStack {
                    HStack(spacing: 8) {
                        if session.gameModeRequested {
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(session.isLocked ? Color.green : settings.theme.accent)
                                    .frame(width: 7, height: 7)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(session.isLocked ? "POINTER LOCKED" : "GAMING MODE")
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .tracking(0.8)
                                    Text(session.isLocked ? "System pointer lock active" : "Pointer lock not granted yet")
                                        .font(.system(size: 8, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.58))
                                }
                            }
                            .padding(.horizontal, 11)
                            .frame(height: 38)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.13), lineWidth: 1))

                            if !session.isLocked {
                                Button {
                                    session.requestPointerLock()
                                } label: {
                                    Image(systemName: "lock.open.fill")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 38, height: 38)
                                        .background(.ultraThinMaterial, in: Circle())
                                        .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                                }
                                .accessibilityLabel("Request pointer lock again")
                            }

                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    controlsVisible = true
                                }
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(.ultraThinMaterial, in: Circle())
                                    .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                            }
                            .accessibilityLabel("Show session controls")

                            Button {
                                session.toggleGameMode()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(.ultraThinMaterial, in: Circle())
                                    .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                            }
                            .accessibilityLabel("Exit Gaming Mode")
                        } else {
                            Spacer()
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    controlsVisible = true
                                }
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 42, height: 42)
                                    .background(.ultraThinMaterial, in: Circle())
                                    .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                            }
                            .accessibilityLabel("Show session controls")
                        }
                    }
                    Spacer()
                }
                .padding(14)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.all)
        .statusBarHidden(true)
        .persistentSystemOverlays(session.gameModeRequested ? .hidden : .visible)
        .preferredColorScheme(.dark)
        .onAppear {
            controlsVisible = settings.showSessionControls
            UIApplication.shared.isIdleTimerDisabled = settings.keepScreenAwake
        }
        .onChange(of: session.gameModeRequested) { _, isActive in
            withAnimation(.easeInOut(duration: 0.2)) {
                controlsVisible = isActive ? settings.showSessionControls : true
            }
        }
        .onDisappear {
            session.controller?.tearDown()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .alert("Bookmark", isPresented: $showingBookmarkAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(bookmarkMessage)
        }
    }

    private var sessionBar: some View {
        HStack(spacing: 8) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 36, height: 36)
                    .background(.white.opacity(0.1), in: Circle())
            }
            .accessibilityLabel("Close browser")

            Button {
                session.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 30, height: 36)
            }
            .disabled(!session.canGoBack)
            .opacity(session.canGoBack ? 1 : 0.3)
            .accessibilityLabel("Go back")

            Button {
                session.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 30, height: 36)
            }
            .disabled(!session.canGoForward)
            .opacity(session.canGoForward ? 1 : 0.3)
            .accessibilityLabel("Go forward")

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(session.pageTitle)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                    if session.isLoading {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(settings.theme.accent)
                    }
                }
                Text(session.currentURL.host ?? "Cloudy")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.48))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                let saved = settings.addBookmark(title: session.pageTitle, url: session.currentURL)
                bookmarkMessage = saved ? "Saved to your launch library." : "This page is already saved or cannot be bookmarked."
                showingBookmarkAlert = true
            } label: {
                Image(systemName: "bookmark")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 32, height: 36)
            }
            .accessibilityLabel("Save current page")

            Button {
                session.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 32, height: 36)
            }
            .accessibilityLabel("Reload page")

            Button {
                session.toggleGameMode()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: session.isLocked ? "lock.fill" : (session.gameModeRequested ? "gamecontroller.fill" : "lock.open"))
                    Text(session.isLocked ? "Locked" : (session.gameModeRequested ? "Gaming" : "Game"))
                }
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .padding(.horizontal, 11)
                .frame(height: 36)
                .background(
                    session.isLocked ? Color.green.opacity(0.2) : settings.theme.accent.opacity(0.16),
                    in: Capsule()
                )
                .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 1))
            }
            .accessibilityLabel(session.gameModeRequested ? "Exit Gaming Mode" : "Enter Gaming Mode")

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    controlsVisible = false
                }
            } label: {
                Image(systemName: "eye.slash")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 30, height: 36)
            }
            .accessibilityLabel("Hide controls")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.13), lineWidth: 1))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }
}

private struct CloudyBrowserHost: UIViewControllerRepresentable {
    let settings: CloudySettings
    let session: CloudyBrowserSessionModel

    func makeUIViewController(context: Context) -> CloudyBrowserViewController {
        let controller = CloudyBrowserViewController(
            settings: settings,
            session: session,
            startURL: session.currentURL
        )
        session.attach(controller)
        return controller
    }

    func updateUIViewController(_ controller: CloudyBrowserViewController, context: Context) {
        controller.updateSettings()
        session.attach(controller)
    }

    static func dismantleUIViewController(_ controller: CloudyBrowserViewController, coordinator: ()) {
        controller.tearDown()
    }
}
