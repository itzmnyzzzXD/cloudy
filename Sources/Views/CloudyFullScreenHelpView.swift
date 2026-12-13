import SwiftUI

struct CloudyFullScreenHelpView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.025, green: 0.035, blue: 0.06)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 18) {
                    Image(systemName: "ipad.gen2.landscape")
                        .font(.system(size: 31, weight: .medium))
                        .foregroundStyle(Color(red: 0.34, green: 0.78, blue: 1))
                        .frame(width: 64, height: 64)
                        .background(Color(red: 0.34, green: 0.78, blue: 1).opacity(0.13), in: RoundedRectangle(cornerRadius: 18))

                    Text("Use Cloudy full screen")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("On iPadOS 27, the old UIRequiresFullScreen setting no longer forces an app to fill the display. The iPad decides whether apps open full screen or in resizable windows.")
                        .font(.system(size: 14))
                        .lineSpacing(4)
                        .foregroundStyle(.white.opacity(0.62))

                    HStack(alignment: .top, spacing: 12) {
                        Text("1")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color(red: 0.34, green: 0.78, blue: 1))
                            .frame(width: 30, height: 30)
                            .background(Color(red: 0.34, green: 0.78, blue: 1).opacity(0.13), in: Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Open iPad Settings")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Go to Multitasking & Gestures.")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.54))
                        }
                    }

                    HStack(alignment: .top, spacing: 12) {
                        Text("2")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color(red: 0.34, green: 0.78, blue: 1))
                            .frame(width: 30, height: 30)
                            .background(Color(red: 0.34, green: 0.78, blue: 1).opacity(0.13), in: Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Select Full Screen Apps")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("This is the system setting that makes apps fill the iPad display instead of using Windowed Apps or Stage Manager.")
                                .font(.system(size: 12))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.54))
                        }
                    }

                    HStack(alignment: .top, spacing: 12) {
                        Text("3")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color(red: 0.34, green: 0.78, blue: 1))
                            .frame(width: 30, height: 30)
                            .background(Color(red: 0.34, green: 0.78, blue: 1).opacity(0.13), in: Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Reopen Cloudy")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Gaming Mode also hides the Home indicator and defers edge gestures where iPadOS permits.")
                                .font(.system(size: 12))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.54))
                        }
                    }

                    Text("Cloudy enables the system's full-screen option, but iPadOS keeps control of the selected multitasking mode.")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.40))
                        .padding(.top, 4)

                    Spacer(minLength: 0)
                }
                .padding(22)
            }
            .navigationTitle("Display mode")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }
}
