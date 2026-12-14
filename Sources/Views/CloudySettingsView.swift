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

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Gaming cursor")
                            .font(.subheadline.weight(.semibold))

                        ForEach(CloudyCursorRenderingMode.allCases) { mode in
                            let isSelected = settings.cursorRenderingMode == mode

                            Button {
                                settings.cursorRenderingMode = mode
                            } label: {
                                HStack(spacing: 12) {
                                    GamingCursorModePreview(mode: mode)
                                        .frame(width: 76, height: 58)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(mode.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(mode.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }

                                    Spacer(minLength: 4)

                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 19, weight: .semibold))
                                        .foregroundStyle(
                                            isSelected ? settings.theme.accent : Color.white.opacity(0.5)
                                        )
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    isSelected
                                        ? settings.theme.accent.opacity(0.13)
                                        : Color.primary.opacity(0.035),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(
                                            isSelected ? settings.theme.accent.opacity(0.65) : Color.primary.opacity(0.08),
                                            lineWidth: 1
                                        )
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(mode.title). \(mode.subtitle)")
                        }
                    }

                    Text("The cursor is drawn by Cloudy above the webpage. When iPadOS grants pointer lock, it changes to a centered aiming reticle.")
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

                    Picker("Cursor accent", selection: $settings.cursorAccent) {
                        ForEach(CloudyCursorAccent.allCases) { accent in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(accent.color)
                                    .frame(width: 11, height: 11)
                                Text(accent.title)
                            }
                            .tag(accent)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Cursor opacity")
                            Spacer()
                            Text("\(Int(settings.cursorOpacity * 100))%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.cursorOpacity, in: 0.35...1, step: 0.05)
                    }

                    Toggle("Show aim reticle when locked", isOn: $settings.showAimReticle)

                    if settings.showAimReticle {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Reticle size")
                                Spacer()
                                Text("\(Int(settings.reticleScale * 100))%")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: $settings.reticleScale, in: 0.65...1.75, step: 0.05)
                        }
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
                    Toggle("Auto-start Gaming Mode", isOn: $settings.autoEnterGamingMode)
                    Toggle("Request desktop website", isOn: $settings.useDesktopSite)
                    Text("Cloudy requests a desktop webpage layout for GeForce NOW even when this setting is off. This experimental WebKit mode is not the same as Safari, and NVIDIA does not officially support it on iPad.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Toggle("Keep iPad awake during sessions", isOn: $settings.keepScreenAwake)
                    Toggle("Show session controls by default", isOn: $settings.showSessionControls)
                    Text("When enabled, Cloudy opens browser sessions in immersive Gaming Mode and requests pointer lock again when the app returns to the foreground. The native lock is controlled by iPadOS and requires Cloudy to be full-screen and active.")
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
                    LabeledContent("Version", value: "0.4.0")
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


private struct GamingCursorModePreview: View {
    let mode: CloudyCursorRenderingMode

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.06))

            if mode == .robloxLike {
                Image(systemName: "arrow.up.left")
                    .font(.system(size: 34, weight: .regular))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.9), radius: 1, x: 1, y: 1)
            } else {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.9), lineWidth: 1.7)
                        .frame(width: 19, height: 19)

                    Path { path in
                        path.move(to: CGPoint(x: 38, y: 5))
                        path.addLine(to: CGPoint(x: 38, y: 15))
                        path.move(to: CGPoint(x: 38, y: 43))
                        path.addLine(to: CGPoint(x: 38, y: 53))
                        path.move(to: CGPoint(x: 8, y: 29))
                        path.addLine(to: CGPoint(x: 27, y: 29))
                        path.move(to: CGPoint(x: 49, y: 29))
                        path.addLine(to: CGPoint(x: 68, y: 29))
                    }
                    .stroke(Color.white.opacity(0.95), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

                    Circle()
                        .fill(Color.teal)
                        .frame(width: 5, height: 5)

                    Image(systemName: "arrow.up.left")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.9), radius: 1, x: 1, y: 1)
                        .offset(x: -12, y: -10)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}
