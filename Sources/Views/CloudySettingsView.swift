import SwiftUI

struct CloudySettingsView: View {
    @EnvironmentObject private var settings: CloudySettings
    @State private var showingDiagnostics = false
    @State private var showingNetworkDiagnostics = false
    @State private var showingGuide = false
    @State private var showingResetConfirmation = false
    @State private var showingClearDataConfirmation = false
    @State private var showingClearDataComplete = false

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

                    Picker("Gaming cursor", selection: $settings.cursorRenderingMode) {
                        ForEach(CloudyCursorRenderingMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }

                    Text(settings.cursorRenderingMode.subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)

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
                            Text("Sensitivity")
                            Spacer()
                            Text(String(format: "%.2fx", settings.mouseSensitivity))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.mouseSensitivity, in: 0.25...2.5, step: 0.05)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Pointer acceleration")
                            Spacer()
                            Text("\(Int(settings.pointerAcceleration * 100))%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.pointerAcceleration, in: 0...1, step: 0.05)
                        Text("Controls how much large pointer movement samples are boosted by the Rust input core.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    Toggle("Invert scroll direction", isOn: $settings.invertScroll)

                    Button {
                        showingDiagnostics = true
                    } label: {
                        Label("Open input diagnostics", systemImage: "waveform.path")
                    }
                }

                Section("Gaming session") {
                    Toggle("Automatically enter Gaming Mode", isOn: $settings.autoEnterGamingMode)
                    Toggle("Request desktop website", isOn: $settings.useDesktopSite)
                    Toggle("Keep iPad awake during sessions", isOn: $settings.keepScreenAwake)
                    Toggle("Show session controls by default", isOn: $settings.showSessionControls)
                    Text("Cloudy can enter its own immersive mode automatically and request pointer lock. iPadOS still decides whether the pointer is actually locked; full-screen and foreground-active conditions apply.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Connection and help") {
                    Button {
                        showingGuide = true
                    } label: {
                        Label("GeForce NOW setup guide", systemImage: "book.closed")
                    }

                    Button {
                        showingNetworkDiagnostics = true
                    } label: {
                        Label("Network diagnostics", systemImage: "network")
                    }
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

                Section("Privacy") {
                    Button(role: .destructive) {
                        showingClearDataConfirmation = true
                    } label: {
                        Label("Clear website data", systemImage: "trash")
                    }

                    Text("This removes browser cookies, cache and website storage. It signs you out of sites such as GeForce NOW.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
                    LabeledContent("Version", value: "0.3.0")
                    LabeledContent("Minimum system", value: "iPadOS 17.0")
                    LabeledContent("Input core", value: "Rust · ABI 1")
                    LabeledContent("UI and browser", value: "SwiftUI · UIKit · WebKit")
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
            .confirmationDialog(
                "Clear website data?",
                isPresented: $showingClearDataConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear website data", role: .destructive) {
                    CloudyWebsiteDataCleaner.clear {
                        Task { @MainActor in
                            showingClearDataComplete = true
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes cookies and site storage and signs you out of websites.")
            }
            .alert("Website data cleared", isPresented: $showingClearDataComplete) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Websites will ask you to sign in again.")
            }
            .sheet(isPresented: $showingDiagnostics) {
                CloudyInputDiagnosticsView()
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
            .sheet(isPresented: $showingGuide) {
                CloudyGuideView()
                    .environmentObject(settings)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
    }
}
