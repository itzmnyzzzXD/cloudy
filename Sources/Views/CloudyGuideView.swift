import SwiftUI

struct CloudyGuideView: View {
    @EnvironmentObject private var settings: CloudySettings

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    hero

                    guideSection(
                        number: "01",
                        title: "Prepare your connection",
                        detail: "Use a stable Wi-Fi connection. NVIDIA recommends 5 GHz Wi-Fi or wired Ethernet where possible.",
                        icon: "wifi"
                    )

                    guideSection(
                        number: "02",
                        title: "Open GeForce NOW",
                        detail: "Tap Try GeForce NOW in Cloudy. Cloudy requests the desktop webpage layout inside its WebKit browser. This is experimental and is not an officially supported iPad browser path. Cloudy never asks for or stores your NVIDIA password separately.",
                        icon: "globe"
                    )

                    guideSection(
                        number: "03",
                        title: "Connect a controller",
                        detail: "For gameplay on iPad, connect a supported gamepad in iPad Settings → Bluetooth. Xbox, PlayStation DualSense/DualShock and supported MFi controllers are listed by NVIDIA.",
                        icon: "gamecontroller"
                    )

                    guideSection(
                        number: "04",
                        title: "Choose a game",
                        detail: "Find a game supported by GeForce NOW and follow the store/account prompts. You may need to own the game or sign in to its publisher account.",
                        icon: "gamepad"
                    )

                    guideSection(
                        number: "05",
                        title: "Use Cloudy's controls",
                        detail: "The mouse and keyboard can help navigate menus and type. For gameplay, use the compatible controller. Cloudy's custom cursor and pointer lock do not override NVIDIA's iPad input restrictions.",
                        icon: "computermouse"
                    )

                    connectionTargets

                    VStack(alignment: .leading, spacing: 11) {
                        Text("OFFICIAL NVIDIA HELP")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(1.5)
                            .foregroundStyle(.white.opacity(0.52))

                        Link(destination: URL(string: "https://play.geforcenow.com")!) {
                            linkRow("Open GeForce NOW", icon: "arrow.up.right")
                        }

                        Link(destination: URL(string: "https://nvidia.custhelp.com/app/answers/detail/a_id/5118")!) {
                            linkRow("iPad mouse and keyboard support", icon: "doc.text")
                        }

                        Link(destination: URL(string: "https://www.nvidia.com/en-us/geforce-now/system-reqs/")!) {
                            linkRow("System and network requirements", icon: "network")
                        }
                    }
                    .padding(17)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))
                }
                .padding(20)
            }
            .background(Color(red: 0.025, green: 0.035, blue: 0.06))
            .navigationTitle("Connection guide")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "cloud.fill")
                .font(.system(size: 28))
                .foregroundStyle(settings.theme.accent)
            Text("Get into your games.")
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Follow these steps to set up GeForce NOW on your iPad.")
                .font(.system(size: 13))
                .lineSpacing(4)
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(21)
        .background(
            LinearGradient(
                colors: [settings.theme.glow.opacity(0.45), Color.white.opacity(0.035)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(settings.theme.accent.opacity(0.18), lineWidth: 1))
    }

    private func guideSection(number: String, title: String, detail: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Text(number)
                .font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(settings.theme.accent)
                .frame(width: 30, height: 30)
                .background(settings.theme.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundStyle(settings.theme.accent.opacity(0.85))
                }
                Text(detail)
                    .font(.system(size: 12))
                    .lineSpacing(3)
                    .foregroundStyle(.white.opacity(0.53))
            }
        }
        .padding(16)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.07), lineWidth: 1))
    }

    private var connectionTargets: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NVIDIA'S PUBLISHED NETWORK TARGETS")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.55))

            HStack(spacing: 10) {
                networkMetric(speed: "15 Mbps", quality: "HD · up to 60 FPS")
                networkMetric(speed: "25 Mbps", quality: "FHD · 60 FPS")
            }

            Text("NVIDIA also recommends latency below 80 ms to its data center. These are service requirements, not a guarantee that every connection will perform the same.")
                .font(.system(size: 10))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.42))
        }
        .padding(17)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))
    }

    private func networkMetric(speed: String, quality: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(speed)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(settings.theme.accent)
            Text(quality)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 13))
    }

    private func linkRow(_ title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .frame(width: 22)
                .foregroundStyle(settings.theme.accent)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white)
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
    }
}
