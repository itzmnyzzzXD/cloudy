import Foundation
import SwiftUI

enum CloudyTheme: String, CaseIterable, Identifiable {
    case arctic
    case violet
    case emerald
    case amber
    case graphite

    var id: String { rawValue }

    var title: String {
        switch self {
        case .arctic: return "Arctic"
        case .violet: return "Violet"
        case .emerald: return "Emerald"
        case .amber: return "Amber"
        case .graphite: return "Graphite"
        }
    }

    var accent: Color {
        switch self {
        case .arctic: return Color(red: 0.40, green: 0.78, blue: 1.00)
        case .violet: return Color(red: 0.67, green: 0.52, blue: 1.00)
        case .emerald: return Color(red: 0.28, green: 0.84, blue: 0.62)
        case .amber: return Color(red: 1.00, green: 0.70, blue: 0.30)
        case .graphite: return Color(red: 0.83, green: 0.86, blue: 0.91)
        }
    }

    var glow: Color {
        switch self {
        case .arctic: return Color(red: 0.08, green: 0.36, blue: 0.65)
        case .violet: return Color(red: 0.34, green: 0.16, blue: 0.63)
        case .emerald: return Color(red: 0.06, green: 0.38, blue: 0.27)
        case .amber: return Color(red: 0.54, green: 0.29, blue: 0.06)
        case .graphite: return Color(red: 0.26, green: 0.30, blue: 0.39)
        }
    }
}

enum CloudyCursorStyle: String, CaseIterable, Identifiable {
    case windows11
    case classic
    case minimal
    case crosshair

    var id: String { rawValue }

    var title: String {
        switch self {
        case .windows11: return "Windows 11"
        case .classic: return "Classic"
        case .minimal: return "Minimal"
        case .crosshair: return "Crosshair"
        }
    }

    func svg(size: Double) -> String {
        let dimension = max(16, min(40, Int(size.rounded())))
        let height = Int(Double(dimension) * 1.28)
        switch self {
        case .windows11:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(dimension)" height="\(height)" viewBox="0 0 28 36"><path d="M2 1 L2 29 L9 22 L14 34 L19 32 L14 20 L25 20 Z" fill="#ffffff" stroke="#111111" stroke-width="2" stroke-linejoin="round"/></svg>
            """
        case .classic:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(dimension)" height="\(height)" viewBox="0 0 24 32"><path d="M2 1 L2 26 L8 20 L12 30 L16 28 L12 18 L22 18 Z" fill="#ffffff" stroke="#000000" stroke-width="2" stroke-linejoin="round"/></svg>
            """
        case .minimal:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(dimension)" height="\(dimension)" viewBox="0 0 24 24"><circle cx="12" cy="12" r="5" fill="#ffffff" stroke="#111111" stroke-width="2"/><circle cx="12" cy="12" r="1.5" fill="#111111"/></svg>
            """
        case .crosshair:
            return """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(dimension)" height="\(dimension)" viewBox="0 0 24 24"><path d="M12 1 V23 M1 12 H23" fill="none" stroke="#ffffff" stroke-width="2"/><circle cx="12" cy="12" r="4" fill="none" stroke="#111111" stroke-width="2"/></svg>
            """
        }
    }
}

enum CloudyCursorRenderingMode: String, CaseIterable, Identifiable {
    case cloudy
    case robloxLike

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cloudy: return "Cloudy Overlay"
        case .robloxLike: return "Roblox-like"
        }
    }

    var subtitle: String {
        switch self {
        case .cloudy:
            return "A sharper outlined cursor with a centered aim reticle while locked."
        case .robloxLike:
            return "A classic white arrow with a dark outline and the same native lock overlay."
        }
    }
}

struct CloudyBookmark: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var urlString: String

    init(id: UUID = UUID(), title: String, urlString: String) {
        self.id = id
        self.title = title
        self.urlString = urlString
    }

    var url: URL? {
        guard let value = URL(string: urlString),
              let scheme = value.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              value.host != nil else {
            return nil
        }
        return value
    }
}

@MainActor
final class CloudySettings: ObservableObject {
    private let defaults: UserDefaults

    @Published var theme: CloudyTheme {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }

    @Published var cursorStyle: CloudyCursorStyle {
        didSet { defaults.set(cursorStyle.rawValue, forKey: Keys.cursorStyle) }
    }

    @Published var cursorRenderingMode: CloudyCursorRenderingMode {
        didSet { defaults.set(cursorRenderingMode.rawValue, forKey: Keys.cursorRenderingMode) }
    }

    @Published var autoEnterGamingMode: Bool {
        didSet { defaults.set(autoEnterGamingMode, forKey: Keys.autoEnterGamingMode) }
    }

    @Published var cursorSize: Double {
        didSet { defaults.set(cursorSize, forKey: Keys.cursorSize) }
    }

    @Published var mouseSensitivity: Double {
        didSet { defaults.set(mouseSensitivity, forKey: Keys.mouseSensitivity) }
    }

    @Published var pointerAcceleration: Double {
        didSet { defaults.set(pointerAcceleration, forKey: Keys.pointerAcceleration) }
    }

    @Published var invertScroll: Bool {
        didSet { defaults.set(invertScroll, forKey: Keys.invertScroll) }
    }

    @Published var useDesktopSite: Bool {
        didSet { defaults.set(useDesktopSite, forKey: Keys.useDesktopSite) }
    }

    @Published var keepScreenAwake: Bool {
        didSet { defaults.set(keepScreenAwake, forKey: Keys.keepScreenAwake) }
    }

    @Published var showSessionControls: Bool {
        didSet { defaults.set(showSessionControls, forKey: Keys.showSessionControls) }
    }

    @Published var bookmarks: [CloudyBookmark] {
        didSet { saveBookmarks() }
    }

    private enum Keys {
        static let theme = "cloudy.theme"
        static let cursorStyle = "cloudy.cursorStyle"
        static let cursorRenderingMode = "cloudy.cursorRenderingMode"
        static let autoEnterGamingMode = "cloudy.autoEnterGamingMode"
        static let cursorSize = "cloudy.cursorSize"
        static let mouseSensitivity = "cloudy.mouseSensitivity"
        static let pointerAcceleration = "cloudy.pointerAcceleration"
        static let invertScroll = "cloudy.invertScroll"
        static let useDesktopSite = "cloudy.useDesktopSite"
        static let keepScreenAwake = "cloudy.keepScreenAwake"
        static let showSessionControls = "cloudy.showSessionControls"
        static let bookmarks = "cloudy.bookmarks"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedTheme = defaults.string(forKey: Keys.theme)
        theme = storedTheme.flatMap(CloudyTheme.init(rawValue:)) ?? .arctic

        let storedCursor = defaults.string(forKey: Keys.cursorStyle)
        cursorStyle = storedCursor.flatMap(CloudyCursorStyle.init(rawValue:)) ?? .windows11

        let storedRenderingMode = defaults.string(forKey: Keys.cursorRenderingMode)
        cursorRenderingMode = storedRenderingMode.flatMap(CloudyCursorRenderingMode.init(rawValue:)) ?? .cloudy
        autoEnterGamingMode = defaults.object(forKey: Keys.autoEnterGamingMode) as? Bool ?? true

        cursorSize = min(max(defaults.object(forKey: Keys.cursorSize) as? Double ?? 28, 16), 40)
        mouseSensitivity = min(max(defaults.object(forKey: Keys.mouseSensitivity) as? Double ?? 1, 0.25), 2.5)
        pointerAcceleration = min(max(defaults.object(forKey: Keys.pointerAcceleration) as? Double ?? 0.25, 0), 1)
        invertScroll = defaults.bool(forKey: Keys.invertScroll)
        useDesktopSite = defaults.object(forKey: Keys.useDesktopSite) as? Bool ?? true
        keepScreenAwake = defaults.object(forKey: Keys.keepScreenAwake) as? Bool ?? true
        showSessionControls = defaults.object(forKey: Keys.showSessionControls) as? Bool ?? true

        if let data = defaults.data(forKey: Keys.bookmarks),
           let saved = try? JSONDecoder().decode([CloudyBookmark].self, from: data) {
            bookmarks = saved
        } else {
            bookmarks = []
        }
    }

    @discardableResult
    func addBookmark(title: String, url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              (scheme == "https" || scheme == "http"),
              url.host != nil,
              url.user == nil,
              url.password == nil else {
            return false
        }

        let normalizedURL = url.absoluteString
        guard !bookmarks.contains(where: { $0.urlString.caseInsensitiveCompare(normalizedURL) == .orderedSame }) else {
            return false
        }

        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        bookmarks.insert(
            CloudyBookmark(title: cleanTitle.isEmpty ? (url.host ?? "Saved page") : cleanTitle, urlString: normalizedURL),
            at: 0
        )
        return true
    }

    func removeBookmark(_ bookmark: CloudyBookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
    }

    func resetPreferences() {
        theme = .arctic
        cursorStyle = .windows11
        cursorRenderingMode = .cloudy
        autoEnterGamingMode = true
        cursorSize = 28
        mouseSensitivity = 1
        pointerAcceleration = 0.25
        invertScroll = false
        useDesktopSite = true
        keepScreenAwake = true
        showSessionControls = true
    }

    private func saveBookmarks() {
        guard let data = try? JSONEncoder().encode(bookmarks) else { return }
        defaults.set(data, forKey: Keys.bookmarks)
    }
}
