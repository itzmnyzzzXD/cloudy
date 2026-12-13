import XCTest
@testable import Cloudy

final class CloudySettingsTests: XCTestCase {
    @MainActor
    func testBookmarkIsStoredAndReloaded() throws {
        let suiteName = "CloudySettingsTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = CloudySettings(defaults: defaults)
        let url = try XCTUnwrap(URL(string: "https://example.com/game"))

        XCTAssertTrue(settings.addBookmark(title: "My game", url: url))
        XCTAssertEqual(settings.bookmarks.count, 1)

        let reloaded = CloudySettings(defaults: defaults)
        XCTAssertEqual(reloaded.bookmarks.first?.title, "My game")
        XCTAssertEqual(reloaded.bookmarks.first?.url, url)
    }

    @MainActor
    func testBookmarkRejectsUnsafeAndDuplicateURLs() throws {
        let suiteName = "CloudySettingsTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = CloudySettings(defaults: defaults)
        let safeURL = try XCTUnwrap(URL(string: "https://example.com/game"))
        let unsafeURL = try XCTUnwrap(URL(string: "javascript:alert(1)"))

        XCTAssertTrue(settings.addBookmark(title: "Game", url: safeURL))
        XCTAssertFalse(settings.addBookmark(title: "Duplicate", url: safeURL))
        XCTAssertFalse(settings.addBookmark(title: "Unsafe", url: unsafeURL))
        XCTAssertEqual(settings.bookmarks.count, 1)
    }

    @MainActor
    func testPreferencesAreClampedAndPersisted() throws {
        let suiteName = "CloudySettingsTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(50.0, forKey: "cloudy.mouseSensitivity")
        defaults.set(-10.0, forKey: "cloudy.cursorSize")
        defaults.set("violet", forKey: "cloudy.theme")

        let settings = CloudySettings(defaults: defaults)

        XCTAssertEqual(settings.mouseSensitivity, 2.5)
        XCTAssertEqual(settings.cursorSize, 16)
        XCTAssertEqual(settings.theme, .violet)

        settings.mouseSensitivity = 1.35
        let reloaded = CloudySettings(defaults: defaults)
        XCTAssertEqual(reloaded.mouseSensitivity, 1.35, accuracy: 0.001)
    }

    @MainActor
    func testGamingCursorAndAutomaticModePreferencesPersistAndReset() throws {
        let suiteName = "CloudyGamingPreferences-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = CloudySettings(defaults: defaults)
        XCTAssertEqual(settings.cursorRenderingMode, .cloudy)
        XCTAssertTrue(settings.autoEnterGamingMode)

        settings.cursorRenderingMode = .robloxLike
        settings.autoEnterGamingMode = false

        let reloaded = CloudySettings(defaults: defaults)
        XCTAssertEqual(reloaded.cursorRenderingMode, .robloxLike)
        XCTAssertFalse(reloaded.autoEnterGamingMode)

        reloaded.resetPreferences()
        XCTAssertEqual(reloaded.cursorRenderingMode, .cloudy)
        XCTAssertTrue(reloaded.autoEnterGamingMode)
    }

    @MainActor
    func testPointerAccelerationPersistsAndResets() throws {
        let suiteName = "CloudySettingsTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = CloudySettings(defaults: defaults)
        settings.pointerAcceleration = 0.8

        let reloaded = CloudySettings(defaults: defaults)
        XCTAssertEqual(reloaded.pointerAcceleration, 0.8, accuracy: 0.001)

        reloaded.resetPreferences()
        XCTAssertEqual(reloaded.pointerAcceleration, 0.25, accuracy: 0.001)
    }

    func testRustInputCoreABIAndPointerTransform() {
        XCTAssertEqual(cloudy_core_abi_version(), 1)

        let result = cloudy_transform_delta(10, -4, 2, 0)
        XCTAssertEqual(result.dx, 20, accuracy: 0.001)
        XCTAssertEqual(result.dy, -8, accuracy: 0.001)

        let bounded = cloudy_transform_delta(100_000, 0, 2.5, 1)
        XCTAssertLessThanOrEqual(bounded.dx, 500)
        XCTAssertGreaterThanOrEqual(bounded.dx, -500)
    }

    @MainActor
    func testCursorAppearancePreferencesPersistClampAndReset() throws {
        let suiteName = "CloudyCursorAppearance-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(2.0, forKey: "cloudy.cursorOpacity")
        defaults.set(3.0, forKey: "cloudy.reticleScale")
        defaults.set("rose", forKey: "cloudy.cursorAccent")

        let settings = CloudySettings(defaults: defaults)
        XCTAssertEqual(settings.cursorAccent, .rose)
        XCTAssertEqual(settings.cursorOpacity, 1)
        XCTAssertEqual(settings.reticleScale, 1.75)
        XCTAssertTrue(settings.showAimReticle)

        settings.cursorAccent = .lime
        settings.cursorOpacity = 0.7
        settings.reticleScale = 1.25
        settings.showAimReticle = false

        let reloaded = CloudySettings(defaults: defaults)
        XCTAssertEqual(reloaded.cursorAccent, .lime)
        XCTAssertEqual(reloaded.cursorOpacity, 0.7, accuracy: 0.001)
        XCTAssertEqual(reloaded.reticleScale, 1.25, accuracy: 0.001)
        XCTAssertFalse(reloaded.showAimReticle)

        reloaded.resetPreferences()
        XCTAssertEqual(reloaded.cursorAccent, .cyan)
        XCTAssertEqual(reloaded.cursorOpacity, 1)
        XCTAssertEqual(reloaded.reticleScale, 1)
        XCTAssertTrue(reloaded.showAimReticle)
    }

    @MainActor
    func testResetKeepsSavedBookmarks() throws {
        let suiteName = "CloudySettingsTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = CloudySettings(defaults: defaults)
        let url = try XCTUnwrap(URL(string: "https://example.com"))
        XCTAssertTrue(settings.addBookmark(title: "Example", url: url))

        settings.theme = .amber
        settings.resetPreferences()

        XCTAssertEqual(settings.theme, .arctic)
        XCTAssertEqual(settings.bookmarks.count, 1)
    }
}
