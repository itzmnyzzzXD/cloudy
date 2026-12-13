import SwiftUI

struct CloudySettingsView: View {
    @EnvironmentObject private var settings: CloudySettings
    @State private var showingDiagnostics = false
    @State private var showingResetConfirmation = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Color theme", selection: $settings.theme) {
                        ForEach(CloudyTheme.allCases) { theme in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(theme.accent)
                                    .frame(width: 10, height: 10)
                                Text(theme.title)
                            }
                            .tag(theme)
                        }
                    }

                    Picker("Pointer style", selection: $settings.cursorStyle) {
                        ForEach(CloudyCursorStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Pointer size")
                            Spacer()
                            Text("\(Int(settings.cursorSize)) pt")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.cursorSize, in: 16...40, step: 1)
                    }
                }

                Section("Mouse and trackpad") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Relative sensitivity")
                            Spacer()
                            Text(String(format: "%.2fx", settings.mouseSensitivity))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.mouseSensitivity, in: 0.25...2.5, step: 0.05)
                        HStack {
                            Text("Low")
                            Spacer()
                            Text("High")
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }

                    Toggle("Invert scroll direction", isOn: $settings.invertScroll)
                    Button {
                        showingDiagnostics = true
                    } label: {
                        Label("Open input diagnostics", systemImage: "waveform.path")
                    }
                }

                Section("Session") {
                    Toggle("Request desktop website", isOn: $settings.useDesktopSite)
                    Toggle("Keep iPad awake during sessions", isOn: $settings.keepScreenAwake)
                    Toggle("Show session controls by default", isOn: $settings.showSessionControls)
                    Text("Desktop mode is a browser preference, not a compatibility bypass. Some services may work better in their default mobile mode.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Library") {
                    NavigationLink {
                        CloudyBookmarkLibraryView()
                            .environmentObject(settings)
                    } label: {
                        Label("Saved launches", systemImage: "bookmark")
                    }
                    LabeledContent("Saved pages", value: "\(settings.bookmarks.count)")
                }

                Section("Compatibility") {
                    Text("NVIDIA currently limits iPad GeForce NOW mouse and keyboard use to menus and text entry. Supported gameplay requires a compatible controller. Cloudy cannot change NVIDIA's service-side input policy.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Link(destination: URL(string: "https://nvidia.custhelp.com/app/answers/detail/a_id/5118")!) {
                        Label("NVIDIA input support details", systemImage: "arrow.up.right")
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "0.2.0")
                    LabeledContent("Minimum system", value: "iPadOS 17.0")
                    LabeledContent("App cost", value: "Free")
                    Link(destination: URL(string: "https://github.com/itzmnyzzzXD/cloudy")!) {
                        Label("Cloudy on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                }

                Section {
                    Button("Reset preferences", role: .destructive) {
                        showingResetConfirmation = true
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.035, green: 0.045, blue: 0.07))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Reset Cloudy preferences?",
                isPresented: $showingResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset preferences", role: .destructive) {
                    settings.resetPreferences()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your saved launch bookmarks will not be deleted.")
            }
            .sheet(isPresented: $showingDiagnostics) {
                CloudyInputDiagnosticsView()
                    .environmentObject(settings)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
    }
}
