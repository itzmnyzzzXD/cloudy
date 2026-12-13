import SwiftUI
import UIKit
import GameController

struct CloudyInputDiagnosticsView: View {
    @EnvironmentObject private var settings: CloudySettings
    @Environment(\.dismiss) private var dismiss
    @State private var movementCount = 0
    @State private var lastDelta = "Move a mouse over the test area"
    @State private var hasSeenPointer = false
    @State private var connectedControllers: [String] = []
    @State private var connectedMouseCount = 0
    @State private var hasConnectedKeyboard = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("INPUT DIAGNOSTICS")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(1.7)
                            .foregroundStyle(settings.theme.accent)
                        Text("Check your hardware input")
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("This checks devices visible to iPadOS and measures screen-pointer movement. Gaming Mode uses raw mouse deltas after iPadOS grants pointer lock. It does not prove a cloud gaming service accepts gameplay input.")
                            .font(.system(size: 13))
                            .lineSpacing(4)
                            .foregroundStyle(.white.opacity(0.55))
                    }

                    VStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Color.white.opacity(0.055))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(settings.theme.accent.opacity(0.25), lineWidth: 1)
                                }

                            VStack(spacing: 10) {
                                Image(systemName: hasSeenPointer ? "computermouse.fill" : "computermouse")
                                    .font(.system(size: 30, weight: .medium))
                                    .foregroundStyle(settings.theme.accent)
                                Text(hasSeenPointer ? "Pointer movement received" : "Move your mouse here")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text("Move the pointer around this area")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            .allowsHitTesting(false)

                            CloudyPointerProbe { dx, dy in
                                movementCount += 1
                                hasSeenPointer = true
                                lastDelta = String(format: "ΔX %.1f  ·  ΔY %.1f", dx, dy)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                        .frame(height: 220)
                        .accessibilityLabel("Mouse movement test area")

                        HStack(spacing: 12) {
                            metricCard(title: "MOVEMENT EVENTS", value: "\(movementCount)")
                            metricCard(title: "LATEST MOVEMENT", value: lastDelta)
                        }

                        Button {
                            movementCount = 0
                            lastDelta = "Move a mouse over the test area"
                            hasSeenPointer = false
                        } label: {
                            Label("Reset test", systemImage: "arrow.counterclockwise")
                                .font(.system(size: 13, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("CONNECTED INPUT DEVICES")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .tracking(1.4)
                                    .foregroundStyle(.white.opacity(0.5))
                                Text(connectedControllers.isEmpty ? "No gamepad detected" : "\(connectedControllers.count) gamepad(s) connected")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                            Button {
                                refreshControllers()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(settings.theme.accent)
                                    .frame(width: 34, height: 34)
                                    .background(settings.theme.accent.opacity(0.12), in: Circle())
                            }
                            .accessibilityLabel("Refresh connected input devices")
                        }

                        HStack {
                            Label("Mouse", systemImage: "computermouse")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                            Spacer()
                            Text(connectedMouseCount == 0 ? "Not detected" : "\(connectedMouseCount) connected")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(connectedMouseCount == 0 ? .white.opacity(0.42) : settings.theme.accent)
                        }

                        HStack {
                            Label("Keyboard", systemImage: "keyboard")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                            Spacer()
                            Text(hasConnectedKeyboard ? "Connected" : "Not detected")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(hasConnectedKeyboard ? settings.theme.accent : .white.opacity(0.42))
                        }

                        Divider().overlay(.white.opacity(0.1))

                        if connectedControllers.isEmpty {
                            Text("Pair an Xbox, PlayStation or supported MFi controller in iPad Settings → Bluetooth, then refresh.")
                                .font(.system(size: 11))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.47))
                        } else {
                            ForEach(Array(connectedControllers.enumerated()), id: \.offset) { _, name in
                                Label(name, systemImage: "gamecontroller.fill")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(settings.theme.accent)
                            }
                        }
                    }
                    .padding(17)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("WHAT THIS TEST CAN CONFIRM")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(1.5)
                            .foregroundStyle(.white.opacity(0.5))

                        diagnosticRow(
                            icon: hasSeenPointer ? "checkmark.circle.fill" : "circle",
                            title: "Native pointer movement",
                            detail: hasSeenPointer ? "Movement reached the app." : "Not detected yet."
                        )
                        diagnosticRow(
                            icon: "lock.circle",
                            title: "Pointer lock",
                            detail: "Available only when iPadOS grants it to a full-screen active app."
                        )
                        diagnosticRow(
                            icon: "gamecontroller",
                            title: "GeForce NOW gameplay",
                            detail: "NVIDIA requires controller-compatible gameplay on iPad; this test cannot change that service limitation."
                        )
                    }
                    .padding(18)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(20)
            }
            .background(Color(red: 0.025, green: 0.035, blue: 0.06))
            .navigationTitle("Input lab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
        .onAppear(perform: refreshControllers)
    }

    private func refreshControllers() {
        connectedMouseCount = GCMouse.mice().count
        hasConnectedKeyboard = GCKeyboard.coalesced != nil
        connectedControllers = GCController.controllers().map {
            $0.vendorName?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                ? ($0.vendorName ?? "Connected controller")
                : "Connected controller"
        }
    }

    private func metricCard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.4))
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
        .padding(13)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 15))
    }

    private func diagnosticRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(settings.theme.accent)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 11))
                    .lineSpacing(3)
                    .foregroundStyle(.white.opacity(0.48))
            }
        }
    }
}

private struct CloudyPointerProbe: UIViewRepresentable {
    var onMovement: (CGFloat, CGFloat) -> Void

    func makeUIView(context: Context) -> CloudyPointerProbeView {
        let view = CloudyPointerProbeView(frame: .zero)
        view.onMovement = onMovement
        return view
    }

    func updateUIView(_ view: CloudyPointerProbeView, context: Context) {
        view.onMovement = onMovement
    }
}

private final class CloudyPointerProbeView: UIView {
    var onMovement: ((CGFloat, CGFloat) -> Void)?
    private var previousLocation: CGPoint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear

        let hover = UIHoverGestureRecognizer(target: self, action: #selector(handleHover(_:)))
        hover.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
        hover.cancelsTouchesInView = false
        addGestureRecognizer(hover)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
    }

    @objc private func handleHover(_ recognizer: UIHoverGestureRecognizer) {
        let current = recognizer.location(in: self)

        switch recognizer.state {
        case .began:
            previousLocation = current
        case .changed:
            if let previousLocation {
                onMovement?(current.x - previousLocation.x, current.y - previousLocation.y)
            }
            previousLocation = current
        case .ended, .cancelled, .failed:
            previousLocation = nil
        default:
            break
        }
    }
}
