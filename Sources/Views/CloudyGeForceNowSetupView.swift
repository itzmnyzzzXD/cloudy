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
                                .background(Color(red: 0.30, green: 0.72, blue: 1).opacity(0.13), in: RoundedRectangle(cornerRadius: 18))

                            Text("GeForce NOW needs Safari")
                                .font(.system(size: 27, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            Text("NVIDIA does not support starting its iPad experience inside Cloudy's embedded browser. Add the official site to your Home Screen from Safari, then launch that icon.")
                                .font(.system(size: 14))
                                .lineSpacing(4)
                                .foregroundStyle(.white.opacity(0.62))
                        }

                        VStack(spacing: 12) {
                            setupStep(
                                number: "01",
                                title: "Open the official site in Safari",
                                detail: "Use a normal Safari tab, not a Private tab. Sign in if asked."
                            )
                            setupStep(
                                number: "02",
                                title: "Add it to your Home Screen",
                                detail: "Tap Share, choose Add to Home Screen, enable Open as Web App if shown, then tap Add."
                            )
                            setupStep(
                                number: "03",
                                title: "Launch the new icon",
                                detail: "Return to the iPad Home Screen and open the GeForce NOW icon. Do not reopen it inside Cloudy."
                            )
                        }

                        Button {
                            openURL(launchURL)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.up.right.square")
                                Text("Open GeForce NOW")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(red: 0.025, green: 0.045, blue: 0.07))
                            .padding(.horizontal, 18)
                            .frame(height: 54)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.35, green: 0.82, blue: 1), Color(red: 0.20, green: 0.61, blue: 0.94)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 8) {
                            Label("Important limitation", systemImage: "info.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.82))

                            Text("The Home Screen version runs as its own iPad web app, outside Cloudy. Cloudy's cursor overlay and Gaming Mode controls cannot appear over another app. NVIDIA also documents keyboard and mouse for menus and text entry only; gameplay on iPad requires a supported controller.")
                                .font(.system(size: 12))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.50))
                        }
                        .padding(15)
                        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.08), lineWidth: 1))
                    }
                    .padding(22)
                }
            }
            .navigationTitle("GeForce NOW setup")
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
                .background(Color(red: 0.30, green: 0.72, blue: 1).opacity(0.13), in: RoundedRectangle(cornerRadius: 11))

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
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.07), lineWidth: 1))
    }
}
