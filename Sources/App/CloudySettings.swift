import Foundation
import SwiftUI

enum CloudyCursorStyle: String, CaseIterable, Identifiable {
    case windows11
    case classic
    case minimal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .windows11: return "Windows 11"
        case .classic: return "Classic"
        case .minimal: return "Minimal"
        }
    }

    var svg: String {
        switch self {
        case .windows11:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="28" height="36" viewBox="0 0 28 36"><path d="M2 1 L2 29 L9 22 L14 34 L19 32 L14 20 L25 20 Z" fill="#ffffff" stroke="#111111" stroke-width="2" stroke-linejoin="round"/><path d="M4 5 L4 25 L9 19 L14 31 L16 30 L11 18 L21 18 Z" fill="#ffffff"/></svg>
            """
        case .classic:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="24" height="32" viewBox="0 0 24 32"><path d="M2 1 L2 26 L8 20 L12 30 L16 28 L12 18 L22 18 Z" fill="#ffffff" stroke="#000000" stroke-width="2" stroke-linejoin="round"/></svg>
            """
        case .minimal:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><circle cx="12" cy="12" r="5" fill="#ffffff" stroke="#111111" stroke-width="2"/><circle cx="12" cy="12" r="1.5" fill="#111111"/></svg>
            """
        }
    }
}

@MainActor
final class CloudySettings: ObservableObject {
    @Published var cursorStyle: CloudyCursorStyle {
        didSet { UserDefaults.standard.set(cursorStyle.rawValue, forKey: Keys.cursorStyle) }
    }

    @Published var mouseSensitivity: Double {
        didSet { UserDefaults.standard.set(mouseSensitivity, forKey: Keys.mouseSensitivity) }
    }

    @Published var invertScroll: Bool {
        didSet { UserDefaults.standard.set(invertScroll, forKey: Keys.invertScroll) }
    }

    @Published var useDesktopSite: Bool {
        didSet { UserDefaults.standard.set(useDesktopSite, forKey: Keys.useDesktopSite) }
    }

    private enum Keys {
        static let cursorStyle = "cloudy.cursorStyle"
        static let mouseSensitivity = "cloudy.mouseSensitivity"
        static let invertScroll = "cloudy.invertScroll"
        static let useDesktopSite = "cloudy.useDesktopSite"
    }

    init() {
        let storedCursor = UserDefaults.standard.string(forKey: Keys.cursorStyle)
        cursorStyle = storedCursor.flatMap(CloudyCursorStyle.init(rawValue:)) ?? .windows11

        let storedSensitivity = UserDefaults.standard.object(forKey: Keys.mouseSensitivity) as? Double
        mouseSensitivity = min(max(storedSensitivity ?? 1.0, 0.4), 2.0)

        invertScroll = UserDefaults.standard.bool(forKey: Keys.invertScroll)
        useDesktopSite = UserDefaults.standard.bool(forKey: Keys.useDesktopSite)
    }
}
