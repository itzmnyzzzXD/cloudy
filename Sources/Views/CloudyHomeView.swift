import SwiftUI

struct CloudyHomeView: View {
    @EnvironmentObject private var settings: CloudySettings
    @State private var showingBrowser = false
    @State private var showingSettings = false
    @State private var showingBookmarks = false
    @State private var showingDiagnostics = false
    @State private var showingGuide = false
    @State private var showingNetworkDiagnostics = false
    @State private var showingGeForceNowSetup = false
    @State private var showingFullScreenHelp = false
    @State private var selectedURL = URL(string: "https://play.geforcenow.com")!

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ZStack {
            background

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    CloudySceneFullScreenEnabler()
                        .frame(width: 1, height: 1)
                        .opacity(0)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    header
                    heroCard
                    fullScreenModeCard
                    inputStatus

                    HStack {
                        sectionHeading("QUICK LAUNCH", subtitle: "Your saved cloud-game pages")
                        Spacer()
                        Button("Manage") { showingBookmarks = true }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(settings.theme.accent)
                    }

                    LazyVGrid(columns: columns, spacing: 12) {
                        quickLaunchCard(
                            title: "GeForce NOW",
                            subtitle: "Official cloud gaming",
                            icon: "bolt.fill",
                            url: URL(string: "https://play.geforcenow.com")!
                        )

                        ForEach(settings.bookmarks) { bookmark in
                            if let url = bookmark.url {
                                quickLaunchCard(
                                    title: bookmark.title,
                                    subtitle: url.host ?? "Saved page",
                                    icon: "bookmark.fill",
                                    url: url
                                )
                                .contextMenu {
                                    Button(role: .destructive) {
                                        settings.removeBookmark(bookmark)
                                    } label: {
                                        Label("Remove bookmark", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }

                    HStack {
                        sectionHeading("INPUT LAB", subtitle: "Check what iPadOS is actually delivering")
                        Spacer()
                    }

                    Button {
                        showingDiagnostics = true
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "computermouse")
                                .font(.system(size: 21, weight: .medium))
                                .foregroundStyle(settings.theme.accent)
                                .frame(width: 48, height: 48)
                                .background(settings.theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Run input diagnostics")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text("Pointer movement, lock eligibility and event checks")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.5))
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                        .padding(16)
                        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.08), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 12) {
                        actionTile(
                            icon: "book.closed.fill",
                            title: "Setup guide",
                            subtitle: "Connect to GeForce NOW"
                        ) {
                            showingGuide = true
                        }

                        actionTile(
                            icon: "network",
                            title: "Network lab",
                            subtitle: "Test website reachability"
                        ) {
                            showingNetworkDiagnostics = true
                        }
                    }

                    footer
                }
                .padding(.horizontal, 26)
                .padding(.top, 24)
                .padding(.bottom, 34)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
        }
        .sheet(isPresented: $showingSettings) {
            CloudySettingsView()
                .environmentObject(settings)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingBookmarks) {
            CloudyBookmarkLibraryView()
                .environmentObject(settings)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingDiagnostics) {
            CloudyInputDiagnosticsView()
                .environmentObject(settings)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingGuide) {
            CloudyGuideView()
                .environmentObject(settings)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingNetworkDiagnostics) {
            CloudyNetworkDiagnosticsView()
                .environmentObject(settings)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingGeForceNowSetup) {
            CloudyGeForceNowSetupView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingFullScreenHelp) {
            CloudyFullScreenHelpView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingBrowser) {
            CloudyBrowserSessionView(startURL: selectedURL)
                .environmentObject(settings)
        }
        .tint(settings.theme.accent)
    }

    private var fullScreenModeCard: some View {
        Button {
            showingFullScreenHelp = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(settings.theme.accent)
                    .frame(width: 40, height: 40)
                    .background(settings.theme.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Full-screen display")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("iPadOS 27 controls this in Multitasking & Gestures")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.48))
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.38))
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func launch(_ url: URL) {
        if url.host?.lowercased() == "play.geforcenow.com" {
            showingGeForceNowSetup = true
        } else {
            selectedURL = url
            showingBrowser = true
        }
    }

    private var background: some View {
        ZStack {
            Color(red: 0.025, green: 0.035, blue: 0.06)
            Circle()
                .fill(settings.theme.glow.opacity(0.38))
                .frame(width: 500, height: 500)
                .blur(radius: 125)
                .offset(x: 270, y: -270)
            Circle()
                .fill(settings.theme.accent.opacity(0.10))
                .frame(width: 380, height: 380)
                .blur(radius: 115)
                .offset(x: -280, y: 340)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(settings.theme.accent.opacity(0.14))
                    .frame(width: 46, height: 46)
                Image(systemName: "cloud.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(settings.theme.accent)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("cloudy")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("CLOUD GAMING WORKSPACE")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1.7)
                    .foregroundStyle(.white.opacity(0.42))
            }

            Spacer()

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.1), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Label("GEFORCE NOW", systemImage: "bolt.fill")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.72))
                Spacer()
                Text("FREE APP")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(settings.theme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(settings.theme.accent.opacity(0.13), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 9) {
                Text("Cloud gaming,\nwith your setup.")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .tracking(-1.5)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                Text("A focused iPad gaming browser with native pointer controls, customizable appearance and a saved-launch library.")
                    .font(.system(size: 15))
                    .lineSpacing(4)
                    .foregroundStyle(.white.opacity(0.62))
                    .frame(maxWidth: 570, alignment: .leading)
            }

            Button {
                launch(URL(string: "https://play.geforcenow.com")!)
            } label: {
                HStack(spacing: 11) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("Launch GeForce NOW")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(Color(red: 0.035, green: 0.055, blue: 0.085))
                .padding(.horizontal, 19)
                .frame(height: 56)
                .background(
                    LinearGradient(
                        colors: [settings.theme.accent, settings.theme.accent.opacity(0.76)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 17, style: .continuous)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(25)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.12, green: 0.19, blue: 0.29).opacity(0.96),
                            Color(red: 0.055, green: 0.085, blue: 0.14).opacity(0.98)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(settings.theme.accent.opacity(0.20), lineWidth: 1)
                }
        }
    }

    private var inputStatus: some View {
        HStack(spacing: 12) {
            statusCard(
                icon: "cursorarrow.motionlines",
                title: "Pointer lock",
                subtitle: "System-controlled"
            )
            statusCard(
                icon: "keyboard",
                title: "Keyboard",
                subtitle: "WebKit input"
            )
            statusCard(
                icon: "cpu",
                title: "Rust input core",
                subtitle: "Motion transforms"
            )
        }
    }

    private func statusCard(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(settings.theme.accent)
                .frame(width: 40, height: 40)
                .background(settings.theme.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.46))
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private func quickLaunchCard(title: String, subtitle: String, icon: String, url: URL) -> some View {
        Button {
            launch(url)
        } label: {
            HStack(spacing: 11) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(settings.theme.accent)
                    .frame(width: 38, height: 38)
                    .background(settings.theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.42))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.38))
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func actionTile(
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(settings.theme.accent)
                    .frame(width: 36, height: 36)
                    .background(settings.theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.43))
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
            .padding(14)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func sectionHeading(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.6)
                .foregroundStyle(.white.opacity(0.65))
            Text(subtitle)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.38))
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Cloudy is free and independent.")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.58))
            Text("NVIDIA controls GeForce NOW availability and supported input. On iPad, NVIDIA documents mouse and keyboard for menus and text entry, with gamepad support required for gameplay.")
                .font(.system(size: 10))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.38))
        }
        .padding(.top, 2)
    }
}


private struct CloudySceneFullScreenEnabler: UIViewRepresentable {
    func makeUIView(context: Context) -> CloudySceneFullScreenView {
        CloudySceneFullScreenView(frame: .zero)
    }

    func updateUIView(_ view: CloudySceneFullScreenView, context: Context) {
        view.updateFullScreenAvailability()
    }
}

private final class CloudySceneFullScreenView: UIView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateFullScreenAvailability()
    }

    func updateFullScreenAvailability() {
        guard #available(iOS 26.0, *),
              let restrictions = window?.windowScene?.sizeRestrictions else {
            return
        }
        restrictions.allowsFullScreen = true
    }
}
