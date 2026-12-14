import SwiftUI

struct CloudyGeForceNowSetupView: View {
    @Environment(\.openURL) private var openURL

    private let launchURL = URL(string: "https://play.geforcenow.com")!

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.025, green: 0.035, blue: 0.06)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: "safari.fill")
                                .font(.system(size: 27, weight: .semibold))
                                .foregroundStyle(Color(red: 0.30, green: 0.72, blue: 1))
                                .frame(width: 60, height: 60)
                                .background(
                                    Color(red: 0.30, green: 0.72, blue: 1).opacity(0.13),
                                    in: RoundedRectangle(cornerRadius: 18)
                                )

                            Text("One-time Safari setup")
                                .font(.system(size: 27, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            Text("NVIDIA requires GeForce NOW on iPad to be added to the Home Screen from Safari. It cannot start a playable session inside Cloudy's embedded browser. Complete these steps once, then use the GeForce NOW icon on your iPad Home Screen.")
                                .font(.system(size: 14))
                                .lineSpacing(4)
                                .foregroundStyle(.white.opacity(0.62))
                        }

                        VStack(spacing: 12) {
                            setupStep(
                                number: "01",
                                title: "Open Safari in a regular tab",
                                detail: "Tap the button below. Do not use a Private Browsing tab."
                            )

                            setupStep(
                                number: "02",
                                title: "Add GeForce NOW to the Home Screen",
                                detail: "In Safari, tap Share, choose Add to Home Screen (use More if it is not shown), then tap Add. Enable Open as Web App if that option appears."
                            )

                            setupStep(
                                number: "03",
                                title: "Open the new Home Screen icon",
                                detail: "Return to the iPad Home Screen and launch GeForce NOW from its new icon. Do not reopen play.geforcenow.com inside Cloudy."
                            )
                        }

                        Button {
                            openURL(launchURL)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "safari")
                                Text("Open Safari setup")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(red: 0.025, green: 0.045, blue: 0.07))
                            .padding(.horizontal, 18)
                            .frame(height: 54)
                            .background(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.35, green: 0.82, blue: 1),
                                        Color(red: 0.20, green: 0.61, blue: 0.94)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 8) {
                            Label("What happens after setup?", systemImage: "info.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.82))

                            Text("GeForce NOW runs as its own Home Screen web app, outside Cloudy. Cloudy's browser cursor and Gaming Mode controls do not overlay another app. NVIDIA also limits iPad mouse and keyboard use to menus and text entry; gameplay requires a supported game controller.")
                                .font(.system(size: 12))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.50))
                        }
                        .padding(15)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.08), lineWidth: 1)
                        )
                    }
                    .padding(22)
                    .frame(maxWidth: 720, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("GeForce NOW")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private func setupStep(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Text(number)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color(red: 0.35, green: 0.82, blue: 1))
                .frame(width: 36, height: 36)
                .background(
                    Color(red: 0.30, green: 0.72, blue: 1).opacity(0.13),
                    in: RoundedRectangle(cornerRadius: 11)
                )

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 12))
                    .lineSpacing(3)
                    .foregroundStyle(.white.opacity(0.54))
            }

            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.white.opacity(0.07), lineWidth: 1)
        )
    }
}
