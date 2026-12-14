import SwiftUI

struct CloudyFullScreenHelpView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.025, green: 0.035, blue: 0.06)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        Image(systemName: "ipad.gen2.landscape")
                            .font(.system(size: 31, weight: .medium))
                            .foregroundStyle(Color(red: 0.34, green: 0.78, blue: 1))
                            .frame(width: 64, height: 64)
                            .background(
                                Color(red: 0.34, green: 0.78, blue: 1).opacity(0.13),
                                in: RoundedRectangle(cornerRadius: 18)
                            )

                        Text("Make Cloudy fill your iPad")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("On iPadOS 27, the iPad decides whether apps open full screen or in resizable windows. Cloudy cannot change that system-wide choice from inside the app.")
                            .font(.system(size: 14))
                            .lineSpacing(4)
                            .foregroundStyle(.white.opacity(0.62))

                        instruction(
                            number: "1",
                            title: "Open the iPad Settings app",
                            detail: "Leave Cloudy and open Settings."
                        )

                        instruction(
                            number: "2",
                            title: "Tap Multitasking & Gestures",
                            detail: "This is where iPadOS controls how apps use the display."
                        )

                        instruction(
                            number: "3",
                            title: "Choose Full Screen Apps",
                            detail: "Do not select Windowed Apps or Stage Manager. Full Screen Apps makes each app fill the iPad display."
                        )

                        instruction(
                            number: "4",
                            title: "Reopen Cloudy",
                            detail: "Launch Cloudy again. Open a browser session, then hide the session controls for an unobstructed view."
                        )

                        VStack(alignment: .leading, spacing: 7) {
                            Label("Important", systemImage: "info.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.82))

                            Text("Gaming Mode can hide the status bar and Home indicator while Cloudy is active, subject to iPadOS. It cannot make a windowed app take over the entire display. That part must be selected in iPad Settings.")
                                .font(.system(size: 12))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.52))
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
            .navigationTitle("Full-screen display")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private func instruction(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.34, green: 0.78, blue: 1))
                .frame(width: 30, height: 30)
                .background(
                    Color(red: 0.34, green: 0.78, blue: 1).opacity(0.13),
                    in: Circle()
                )

            VStack(alignment: .leading, spacing: 4) {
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
