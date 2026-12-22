import XCTest

/// The App Store pictures: the real widgets on the simulator's own Home and Lock Screens (.github/workflows/store.yml).
/// Each step leaves a picture and the list of what's on screen, so a change in iOS is easy to find.
final class StoreShots: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let out = ProcessInfo.processInfo.environment["SHOTS"] ?? NSTemporaryDirectory()
    private let french = ProcessInfo.processInfo.environment["SHOTLANG"] == "fr"
    private var step = 0

    override func setUp() { continueAfterFailure = true }

    private func shot(_ name: String) {
        let url = URL(fileURLWithPath: out).appendingPathComponent(name + ".png")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
    }

    private func trace(_ name: String) {
        step += 1
        let n = String(format: "trace/%02d-%@", step, name)
        shot(n)
        try? springboard.debugDescription.write(toFile: out + "/" + n + ".txt", atomically: true, encoding: .utf8)
    }

    /// The first element whose label is (or starts with) one of these.
    @discardableResult
    private func tap(_ labels: [String], wait: TimeInterval = 6) -> Bool {
        let format = labels.map { _ in "label == %@ OR label ENDSWITH %@" }.joined(separator: " OR ")
        let q = NSPredicate(format: format, argumentArray: labels.flatMap { [$0, " " + $0] })
        let end = Date().addingTimeInterval(wait)
        repeat {
            for query in [springboard.buttons, springboard.cells, springboard.icons, springboard.staticTexts, springboard.otherElements] {
                let e = query.matching(q).firstMatch
                if e.exists {
                    if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap() }
                    sleep(2)
                    return true
                }
            }
            usleep(400_000)
        } while Date() < end
        return false
    }

    private func at(_ x: Double, _ y: Double) -> XCUICoordinate {
        springboard.coordinate(withNormalizedOffset: .init(dx: x, dy: y))
    }

    /// Opens the app with these launch options (they also stage what the widgets show), then goes Home.
    private func stage(_ scene: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", french ? "(fr)" : "(en)", "-AppleLocale", french ? "fr_FR" : "en_GB",
                               "-PCCountry", french ? "france" : "uk", "-PCPass", "1", "-PCWidget", scene]
        app.launch()
        sleep(4)
        XCUIDevice.shared.press(.home)
        sleep(5)
    }

    private func press(_ name: String) {
        let s = NSSelectorFromString(name)
        if XCUIDevice.shared.responds(to: s) { XCUIDevice.shared.perform(s) }
    }

    private func lockAndWake() {
        press("pressLockButton"); sleep(3)
        press("pressLockButton"); sleep(3)
    }

    /// First, because opening the editor also loads the simulator's wallpaper.
    func test1LockScreen() {
        stage("day.clear.none")
        lockAndWake()                                   // (seen once and opened: the simulator's own notices go away)
        XCUIDevice.shared.press(.home); sleep(3)
        lockAndWake()
        trace("lock")
        let editing = springboard.descendants(matching: .any)["editing-done"].firstMatch
        for i in 0..<5 where !editing.exists {           // (the long press isn't always taken)
            at(0.5, 0.55).press(forDuration: 2.5 + Double(i % 2)); sleep(2)
            tap(["Customize", "Customise", "Personnaliser"], wait: 7)
            if !editing.waitForExistence(timeout: 5) {
                trace("lock-try\(i)")
                if i > 0 { lockAndWake() }
            }
        }
        sleep(2)
        trace("lock-editor")
        at(0.5, 0.795).tap(); sleep(4)
        trace("lock-widgets")
        for i in 0..<6 {
            let row = springboard.descendants(matching: .any).matching(NSPredicate(format: "label == 'Pixel Chicken'")).firstMatch
            if row.exists && row.frame.midY < springboard.frame.height * 0.95 && row.frame.midY > 0 {
                row.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap(); break
            }
            at(0.5, 0.88).press(forDuration: 0.05, thenDragTo: at(0.5, 0.55)); sleep(2)
            trace("lock-scroll\(i)")
        }
        sleep(3)
        trace("lock-chicken")
        for names in [["Panorama · left half", "Panorama · moitié gauche"], ["Panorama · right half", "Panorama · moitié droite"]] {
            for _ in 0..<4 {
                let w = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", names[0], names[1])).firstMatch
                if w.exists && w.frame.midX > 0 && w.frame.midX < springboard.frame.width {
                    trace("lock-found")
                    at(0.5, 0.706).tap()                 // her picture, under the name
                    sleep(3); break
                }
                at(0.85, 0.8).press(forDuration: 0.05, thenDragTo: at(0.2, 0.8)); sleep(2)
            }
            trace("lock-added")
        }
        at(0.905, 0.477).tap(); sleep(2)                  // back to the list, then the list away
        trace("lock-list")
        at(0.5, 0.468).press(forDuration: 0.05, thenDragTo: at(0.5, 0.97)); sleep(2)
        if !editing.exists { at(0.5, 0.2).tap(); sleep(2) }
        trace("lock-closed")
        if editing.exists { editing.tap() }
        sleep(4)
        trace("lock-set")
        tap(["Set as Wallpaper Pair", "Définir comme paire de fonds d’écran", "Définir en tant que paire"], wait: 3); sleep(4)
        XCUIDevice.shared.press(.home); sleep(3)
        for (name, scene) in [("day", "day.clear.none"), ("night", "night.clear.none")] {
            stage(scene)
            lockAndWake(); sleep(4)
            shot("lock-" + name)
            XCUIDevice.shared.press(.home); sleep(3)
        }
    }

    private func firstPage() {
        for _ in 0..<2 { XCUIDevice.shared.press(.home); sleep(2) }
    }

    func test2HomeScreen() {
        stage("day.clear.none")
        firstPage()
        trace("home")
        at(0.5, 0.72).press(forDuration: 2.5); sleep(1)
        // the simulator's own Maps and Calendar widgets
        for _ in 0..<2 {
            let w = springboard.icons.matching(NSPredicate(format: "value BEGINSWITH 'Widget'")).firstMatch
            guard w.exists else { break }
            w.buttons["DeleteButton"].firstMatch.tap(); sleep(2)
            trace("remove")
            let alert = springboard.alerts.firstMatch
            let ok = NSPredicate(format: "label IN {'Remove', 'Delete', 'Supprimer', 'Retirer', 'Remove Stack', 'Remove Widget'}")
            let b = alert.exists ? alert.buttons.matching(ok).firstMatch : springboard.buttons.matching(ok).firstMatch
            if b.exists { b.tap() }
            sleep(2)
        }
        trace("removed")
        tap(["Edit", "Modifier"])
        tap(["Add Widget", "Ajouter un widget"]); sleep(3)
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 6) { field.tap(); sleep(1); field.typeText("Pixel") }
        sleep(3)
        tap(["Pixel Chicken"]); sleep(3)
        for _ in 0..<2 {                                 // small, medium, large
            let dots = springboard.pageIndicators.matching(NSPredicate(format: "value CONTAINS '3'")).allElementsBoundByIndex.last
            let before = dots?.value as? String
            dots?.coordinate(withNormalizedOffset: .init(dx: 0.8, dy: 0.5)).tap(); sleep(2)
            if (dots?.value as? String) == before {
                at(0.85, 0.5).press(forDuration: 0.02, thenDragTo: at(0.1, 0.5), withVelocity: .fast, thenHoldForDuration: 0); sleep(2)
            }
        }
        trace("large")
        tap(["Add Widget", "Ajouter le widget"]); sleep(3)
        trace("added")
        if !tap(["Done", "OK", "Terminé"], wait: 4) { XCUIDevice.shared.press(.home) }
        sleep(2)
        for (name, scene) in [("day", "day.clear.none"), ("dusk", "dusk.clear.none"), ("night", "night.clear.none"),
                              ("rain", "day.rain.none"), ("snow", "day.snow.none"), ("halloween", "dusk.clear.halloween")] {
            stage(scene)
            firstPage(); sleep(3)
            shot("home-" + name)
        }
    }
}
