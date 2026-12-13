import SwiftUI

struct CloudySettingsView: View {
    @EnvironmentObject private var settings: CloudySettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Pointer") {
                    Picker("Cursor style", selection: $settings.cursorStyle) {
                        ForEach(CloudyCursorStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Mouse sensitivity")
                            Spacer()
                            Text(String(format: "%.2fx", settings.mouseSensitivity))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.mouseSensitivity, in: 0.4...2.0, step: 0.05)
                        HStack {
                            Text("Slow")
                            Spacer()
                            Text("Fast")
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }

                    Toggle("Invert scroll direction", isOn: $settings.invertScroll)
                }

                Section("Browser") {
                    Toggle("Request desktop website", isOn: $settings.useDesktopSite)
                    Text("Some sites may behave differently when they receive a desktop browser identity. Turn this off if GeForce NOW does not load correctly.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About Cloudy") {
                    LabeledContent("Version", value: "0.1.0")
                    LabeledContent("Platform", value: "iPadOS 17+")
                    LabeledContent("Cost", value: "Free and open source")
                    Link(destination: URL(string: "https://github.com/itzmnyzzzXD/cloudy")!) {
                        Label("Source code on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                }

                Section {
                    Text("Pointer lock is controlled by iPadOS. Cloudy requests it in full-screen game mode and reports the actual state. The input bridge is experimental; some games may require trusted native browser events.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.035, green: 0.045, blue: 0.07))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }
}
