import XCTest

/// Runs only against a disposable CI simulator: this test changes its Home Screen.
final class SpringBoardTests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let app = XCUIApplication(bundleIdentifier: "io.github.helloasv.FrameDate")
    private let appNames = ["日帧", "FrameDate"]
    private let widgetNames = ["日帧 · 日子与日签", "日帧", "FrameDate"]
    private var deadline = Date.distantPast
    private var stage = "start"

    private enum CaptureError: Error { case unavailable(String) }
    private enum Size: String { case small, medium }

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        executionTimeAllowance = 100
        deadline = Date().addingTimeInterval(85)
    }

    override func tearDown() {
        record("final-\(stage)")
        super.tearDown()
    }

    func testCaptureHomeWidgets() throws {
        // App and WidgetKit independently load the same bundled capture fixture.
        app.launch()
        guard app.wait(for: .runningForeground, timeout: 8) else {
            throw CaptureError.unavailable("The capture app did not launch")
        }
        XCUIDevice.shared.press(.home)
        guard springboard.wait(for: .runningForeground, timeout: 5) else {
            throw CaptureError.unavailable("SpringBoard did not become foreground")
        }
        record("home-before-placement")

        try place(.medium)
        finishEditing()
        record("medium-after-placement")
        guard app.state != .runningForeground else {
            throw CaptureError.unavailable("The widget opened the app instead of remaining on Home")
        }
        recordPopulation("medium")
        screenshot("home-widget-medium")

        // A failed optional small attempt must never discard the medium evidence.
        if remaining > 25 {
            do {
                try place(.small)
                finishEditing()
                record("small-after-placement")
                recordPopulation("small")
                screenshot("home-widget-small")
            } catch {
                record("optional-small-unavailable")
                note("optional-small-result", String(describing: error))
            }
        } else {
            note("optional-small-result", "Skipped: preserving the per-device time budget")
        }
    }

    private var remaining: TimeInterval { max(0, deadline.timeIntervalSinceNow) }

    private func button(_ names: [String], timeout: TimeInterval = 2) -> XCUIElement? {
        let candidate = springboard.buttons.matching(NSPredicate(format: "label IN %@ OR identifier IN %@", names, names)).firstMatch
        return candidate.waitForExistence(timeout: min(timeout, remaining)) && candidate.isHittable ? candidate : nil
    }

    private func icon() -> XCUIElement? {
        let candidate = springboard.icons.matching(NSPredicate(format: "label IN %@", appNames)).firstMatch
        return candidate.waitForExistence(timeout: min(3, remaining)) && candidate.isHittable ? candidate : nil
    }

    private func place(_ size: Size) throws {
        guard remaining > 12 else { throw CaptureError.unavailable("Placement time budget exhausted") }
        stage = "\(size.rawValue)-opening-gallery"
        do {
            try openGallery()
            try selectWidget(size)
        } catch {
            record("\(size.rawValue)-gallery-unavailable")
            // iOS 18+ can convert the app icon directly through its size menu.
            XCUIDevice.shared.press(.home)
            try convertIcon(size)
        }
    }

    private func openGallery() throws {
        guard let appIcon = icon() else { throw CaptureError.unavailable("App icon missing on current Home page") }
        appIcon.press(forDuration: 1.2)
        record("icon-context-menu")
        guard let edit = button(["Edit Home Screen", "编辑主屏幕", "編輯主畫面"]) else {
            throw CaptureError.unavailable("Edit Home Screen menu item missing")
        }
        edit.tap()
        // iOS 18/26 uses Edit > Add Widget; older systems expose Add directly.
        if let editMenu = button(["Edit", "编辑", "編輯"], timeout: 1) { editMenu.tap() }
        guard let add = button(["Add Widget", "Add Widgets", "添加小组件", "加入小工具", "添加", "Add"]) else {
            throw CaptureError.unavailable("Add Widget control missing")
        }
        add.tap()
        record("widget-gallery")
    }

    private func selectWidget(_ size: Size) throws {
        let search = springboard.searchFields.firstMatch
        guard search.waitForExistence(timeout: min(4, remaining)) else {
            throw CaptureError.unavailable("Widget gallery search field missing")
        }
        search.tap()
        search.typeText("日帧")
        let result = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label IN %@", widgetNames)).firstMatch
        guard result.waitForExistence(timeout: min(5, remaining)), result.isHittable else {
            throw CaptureError.unavailable("日帧 widget search result missing")
        }
        result.tap()
        guard button(["Add Widget", "添加小组件", "加入小工具"], timeout: 4) != nil else {
            throw CaptureError.unavailable("Widget family preview missing")
        }
        record("\(size.rawValue)-family-preview-before-selection")
        let labels = size == .medium
            ? ["Medium", "Medium Widget", "中号", "中型", "中型小组件"]
            : ["Small", "Small Widget", "小号", "小型", "小型小组件"]
        if let family = button(labels, timeout: 0.5) {
            family.tap()
        } else if size == .medium {
            // StaticConfiguration declares [systemSmall, systemMedium]. The
            // fresh gallery starts at Small; one horizontal page selects Medium.
            // The swipe belongs to the visible gallery, never to Home Screen.
            let pager = springboard.scrollViews.firstMatch
            if pager.exists && pager.isHittable { pager.swipeLeft() }
            else { springboard.swipeLeft() }
        }
        record("\(size.rawValue)-family-preview-selected")
        guard let add = button(["Add Widget", "添加小组件", "加入小工具"]) else {
            throw CaptureError.unavailable("Add Widget disappeared after family selection")
        }
        add.tap()
        guard add.waitForNonExistence(timeout: min(4, remaining)) else {
            throw CaptureError.unavailable("Widget gallery did not dismiss after Add Widget")
        }
        stage = "\(size.rawValue)-placed-via-gallery"
        note("\(size.rawValue)-placement-method", "Widget gallery: \(size.rawValue)")
    }

    private func convertIcon(_ size: Size) throws {
        guard remaining > 7, let appIcon = icon() else {
            throw CaptureError.unavailable("Icon conversion fallback unavailable")
        }
        appIcon.press(forDuration: 1.2)
        record("\(size.rawValue)-conversion-menu")
        let labels = size == .medium
            ? ["Medium", "Medium Widget", "Medium widget", "中号", "中型", "中型小组件"]
            : ["Small", "Small Widget", "Small widget", "小号", "小型", "小型小组件"]
        guard let family = button(labels, timeout: 2) else {
            throw CaptureError.unavailable("No labelled \(size.rawValue) icon conversion control; see SpringBoard hierarchy")
        }
        family.tap()
        stage = "\(size.rawValue)-placed-via-icon"
        note("\(size.rawValue)-placement-method", "App icon conversion: \(size.rawValue)")
    }

    private func finishEditing() {
        // Two passes handle a remaining gallery sheet followed by Home editing.
        for _ in 0..<2 {
            if let done = button(["Done", "完成"], timeout: 1) { done.tap() }
            else { break }
        }
        XCUIDevice.shared.press(.home)
    }

    private func recordPopulation(_ size: String) {
        let title = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "去海边看日出")).firstMatch
        let exposed = title.waitForExistence(timeout: min(5, remaining))
        note("\(size)-population-accessibility", exposed
             ? "SpringBoard exposes the seeded event title 去海边看日出."
             : "SpringBoard does not expose the seeded title. Inspect the actual Home screenshot; population is not asserted by accessibility.")
    }

    private func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func note(_ name: String, _ text: String) {
        let attachment = XCTAttachment(string: text)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func record(_ name: String) {
        note("debug-\(name)-springboard", springboard.debugDescription)
        screenshot("debug-\(name)")
    }
}
