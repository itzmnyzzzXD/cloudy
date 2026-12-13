import SwiftUI

struct CloudyHomeView: View {
    @EnvironmentObject private var settings: CloudySettings
    @State private var showingBrowser = false
    @State private var showingSettings = false

    var body: some View {
        ZStack {
            background

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    heroCard

                    HStack(spacing: 14) {
                        statusCard(
                            icon: "cursorarrow.motionlines",
                            title: "Native pointer lock",
                            subtitle: "iPadOS public API"
                        )
                        statusCard(
                            icon: "keyboard",
                            title: "Keyboard ready",
                            subtitle: "External input"
                        )
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("BUILT FOR THE BIG SCREEN")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.8)
                            .foregroundStyle(.white.opacity(0.5))

                        HStack(spacing: 12) {
                            featureRow(icon: "computermouse", title: "Mouse control", detail: "Sensitivity and custom pointer")
                            featureRow(icon: "arrow.up.left.and.arrow.down.right", title: "Game mode", detail: "Immersive full-screen session")
                        }
                    }

                    footer
                }
                .padding(.horizontal, 28)
                .padding(.top, 26)
                .padding(.bottom, 32)
                .frame(maxWidth: 1050)
                .frame(maxWidth: .infinity)
            }
        }
        .sheet(isPresented: $showingSettings) {
            CloudySettingsView()
                .environmentObject(settings)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingBrowser) {
            CloudyBrowserSessionView()
                .environmentObject(settings)
        }
    }

    private var background: some View {
        ZStack {
            Color(red: 0.025, green: 0.035, blue: 0.06)
            Circle()
                .fill(Color(red: 0.12, green: 0.28, blue: 0.48).opacity(0.42))
                .frame(width: 460, height: 460)
                .blur(radius: 120)
                .offset(x: 250, y: -260)
            Circle()
                .fill(Color(red: 0.18, green: 0.22, blue: 0.42).opacity(0.2))
                .frame(width: 360, height: 360)
                .blur(radius: 110)
                .offset(x: -260, y: 300)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(.white.opacity(0.1))
                    .frame(width: 44, height: 44)
                Image(systemName: "cloud.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("cloudy")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("CLOUD GAMING FOR IPAD")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1.8)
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
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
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
                    .foregroundStyle(Color(red: 0.65, green: 0.87, blue: 0.76))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.green.opacity(0.12), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 9) {
                Text("Your games.\nYour controls.")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .tracking(-1.4)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                Text("A dedicated iPad browser for cloud gaming, with native pointer locking and keyboard-first controls.")
                    .font(.system(size: 15, weight: .regular))
                    .lineSpacing(4)
                    .foregroundStyle(.white.opacity(0.62))
                    .frame(maxWidth: 550, alignment: .leading)
            }

            Button {
                showingBrowser = true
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
                        colors: [.white, Color(red: 0.78, green: 0.86, blue: 0.96)],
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
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.12, green: 0.19, blue: 0.29).opacity(0.95),
                            Color(red: 0.055, green: 0.085, blue: 0.14).opacity(0.96)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 27, style: .continuous)
                        .stroke(.white.opacity(0.13), lineWidth: 1)
                }
        }
    }

    private func statusCard(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.47))
            }
            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 19).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white.opacity(0.88))
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            Text(detail)
                .font(.system(size: 11))
                .lineLimit(2)
                .foregroundStyle(.white.opacity(0.47))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Independent project · No Cloudy subscription")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.56))
            Text("GeForce NOW access, availability and membership are controlled by NVIDIA. Mouse-and-keyboard gameplay depends on the game's compatibility with the browser input bridge.")
                .font(.system(size: 10))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.36))
        }
        .padding(.top, 2)
    }
}
