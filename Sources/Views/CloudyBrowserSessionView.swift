import SwiftUI

@MainActor
final class CloudyBrowserSessionModel: ObservableObject {
    @Published private(set) var isLocked = false
    @Published private(set) var gameModeRequested = false
    @Published private(set) var pageTitle = "GeForce NOW"
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var currentURL = URL(string: "https://play.geforcenow.com")!

    weak var controller: CloudyBrowserViewController?

    func attach(_ controller: CloudyBrowserViewController) {
        self.controller = controller
    }

    func toggleGameMode() {
        controller?.setGameMode(!gameModeRequested)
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
    @StateObject private var session = CloudyBrowserSessionModel()

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            CloudyBrowserHost(settings: settings, session: session)
                .ignoresSafeArea()

            sessionBar
        }
        .statusBarHidden(true)
        .preferredColorScheme(.dark)
        .onDisappear {
            session.controller?.setGameMode(false)
        }
    }

    private var sessionBar: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.1), in: Circle())
            }
            .accessibilityLabel("Close browser")

            Button {
                session.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 34, height: 38)
            }
            .disabled(!session.canGoBack)
            .opacity(session.canGoBack ? 1 : 0.35)
            .accessibilityLabel("Go back")

            Button {
                session.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 34, height: 38)
            }
            .disabled(!session.canGoForward)
            .opacity(session.canGoForward ? 1 : 0.35)
            .accessibilityLabel("Go forward")

            VStack(alignment: .leading, spacing: 2) {
                Text(session.pageTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                Text(session.currentURL.host ?? "play.geforcenow.com")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.48))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                session.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .frame(width: 36, height: 38)
            }
            .accessibilityLabel("Reload page")

            Button {
                session.toggleGameMode()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: session.isLocked ? "lock.fill" : "lock.open")
                    Text(session.isLocked ? "Locked" : (session.gameModeRequested ? "Locking…" : "Game Mode"))
                }
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .padding(.horizontal, 13)
                .frame(height: 38)
                .background(
                    session.isLocked ? Color.green.opacity(0.2) : Color.white.opacity(0.1),
                    in: Capsule()
                )
                .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 1))
            }
            .accessibilityLabel(session.isLocked ? "Release pointer lock" : "Request game mode pointer lock")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.12), lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}

private struct CloudyBrowserHost: UIViewControllerRepresentable {
    let settings: CloudySettings
    let session: CloudyBrowserSessionModel

    func makeUIViewController(context: Context) -> CloudyBrowserViewController {
        let controller = CloudyBrowserViewController(settings: settings, session: session)
        session.attach(controller)
        return controller
    }

    func updateUIViewController(_ controller: CloudyBrowserViewController, context: Context) {
        controller.updateSettings()
        session.attach(controller)
    }

    static func dismantleUIViewController(_ controller: CloudyBrowserViewController, coordinator: ()) {
        controller.setGameMode(false)
    }
}
