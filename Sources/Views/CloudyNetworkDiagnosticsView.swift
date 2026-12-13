import SwiftUI
import Network

@MainActor
final class CloudyNetworkDiagnosticsModel: ObservableObject {
    @Published private(set) var connection = "Checking connection…"
    @Published private(set) var interface = "Unknown"
    @Published private(set) var isExpensive = false
    @Published private(set) var isConstrained = false
    @Published private(set) var isConnected = false
    @Published private(set) var isRunning = false
    @Published private(set) var responseTime: Double?
    @Published private(set) var httpStatus: Int?
    @Published private(set) var resultMessage = "Run a check to test access to play.geforcenow.com."

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "app.itzmnyzzz.cloudy.network-monitor")

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.apply(path)
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }

    private func apply(_ path: NWPath) {
        isConnected = path.status == .satisfied
        isExpensive = path.isExpensive
        isConstrained = path.isConstrained

        if path.usesInterfaceType(.wifi) {
            interface = "Wi-Fi"
        } else if path.usesInterfaceType(.wiredEthernet) {
            interface = "Ethernet"
        } else if path.usesInterfaceType(.cellular) {
            interface = "Cellular"
        } else if path.usesInterfaceType(.loopback) {
            interface = "Loopback"
        } else {
            interface = "Other / unavailable"
        }

        connection = isConnected ? "Internet route available" : "No active internet route"
    }

    func runCheck() async {
        guard !isRunning else { return }
        isRunning = true
        responseTime = nil
        httpStatus = nil
        resultMessage = "Checking the GeForce NOW website…"
        defer { isRunning = false }

        guard isConnected else {
            resultMessage = "iPadOS reports that no network route is available. Connect to Wi-Fi or Ethernet and try again."
            return
        }

        guard let url = URL(string: "https://play.geforcenow.com") else {
            resultMessage = "The test address is invalid."
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15

        let clock = ContinuousClock()
        let start = clock.now
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let elapsed = start.duration(to: clock.now)
            let milliseconds = Double(elapsed.components.seconds) * 1_000
                + Double(elapsed.components.attoseconds) / 1_000_000_000_000_000
            responseTime = milliseconds

            if let http = response as? HTTPURLResponse {
                httpStatus = http.statusCode
                resultMessage = (200...399).contains(http.statusCode)
                    ? "The GeForce NOW website responded successfully."
                    : "The website responded with HTTP \(http.statusCode). The network is reachable, but NVIDIA may be redirecting or limiting this request."
            } else {
                resultMessage = "The website responded, but did not return an HTTP status."
            }
        } catch {
            resultMessage = "The GeForce NOW website could not be reached: \(error.localizedDescription)"
        }
    }
}

struct CloudyNetworkDiagnosticsView: View {
    @EnvironmentObject private var settings: CloudySettings
    @StateObject private var model = CloudyNetworkDiagnosticsModel()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("NETWORK LAB")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(1.6)
                            .foregroundStyle(settings.theme.accent)
                        Text("Check your connection")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Cloudy checks the iPad network route and the GeForce NOW website response. It cannot measure the latency to the actual NVIDIA streaming data center.")
                            .font(.system(size: 12))
                            .lineSpacing(4)
                            .foregroundStyle(.white.opacity(0.52))
                    }

                    VStack(spacing: 12) {
                        networkRow("Network status", value: model.connection, icon: model.isConnected ? "checkmark.circle.fill" : "xmark.circle.fill")
                        networkRow("Connection type", value: model.interface, icon: "wifi")
                        networkRow("Low Data Mode", value: model.isConstrained ? "Enabled" : "Not enabled", icon: "leaf")
                        networkRow("Metered / expensive", value: model.isExpensive ? "Yes" : "No", icon: "antenna.radiowaves.left.and.right")
                    }
                    .padding(16)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))

                    VStack(alignment: .leading, spacing: 13) {
                        Text("WEBSITE RESPONSE")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(.white.opacity(0.5))

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(model.responseTime.map { String(format: "%.0f", $0) } ?? "—")
                                .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white)
                            Text(model.responseTime == nil ? "ms" : "ms round trip")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.45))
                        }

                        if let status = model.httpStatus {
                            Text("HTTP status: \(status)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(settings.theme.accent)
                        }

                        Text(model.resultMessage)
                            .font(.system(size: 12))
                            .lineSpacing(3)
                            .foregroundStyle(.white.opacity(0.56))

                        Button {
                            Task { await model.runCheck() }
                        } label: {
                            HStack {
                                if model.isRunning {
                                    ProgressView().tint(.black)
                                } else {
                                    Image(systemName: "waveform.path.ecg")
                                }
                                Text(model.isRunning ? "Checking…" : "Test GeForce NOW connection")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(settings.theme.accent, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .disabled(model.isRunning)
                    }
                    .padding(17)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))

                    Text("A fast website response does not guarantee smooth gameplay. Streaming quality also depends on route quality to the NVIDIA data center, congestion, Wi-Fi interference, device load and the game stream settings.")
                        .font(.system(size: 10))
                        .lineSpacing(3)
                        .foregroundStyle(.white.opacity(0.38))
                }
                .padding(20)
            }
            .background(Color(red: 0.025, green: 0.035, blue: 0.06))
            .navigationTitle("Network diagnostics")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
    }

    private func networkRow(_ title: String, value: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(settings.theme.accent)
                .frame(width: 21)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
        }
    }
}
