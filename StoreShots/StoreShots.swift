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

    func test1HomeScreen() {
        stage("day.clear.none")
        XCUIDevice.shared.press(.home)
        sleep(2)
        trace("home")
        at(0.5, 0.72).press(forDuration: 2.5)
        sleep(1)
        trace("editing")
        tap(["Edit", "Modifier"])
        trace("edit-menu")
        tap(["Add Widget", "Ajouter un widget", "Ajouter des widgets"])
        sleep(3)
        trace("gallery")
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 6) { field.tap(); sleep(1); field.typeText("Pixel") }
        sleep(3)
        trace("search")
        tap(["Pixel Chicken"])
        sleep(3)
        trace("sizes")
        for _ in 0..<2 { at(0.8, 0.5).press(forDuration: 0.05, thenDragTo: at(0.15, 0.5)); sleep(2) }
        trace("large")
        tap(["Add Widget", "Ajouter le widget", "Ajouter un widget"])
        sleep(3)
        trace("added")
        if !tap(["Done", "OK", "Terminé"], wait: 4) { XCUIDevice.shared.press(.home) }
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(6)
        trace("done")
        shot("home-day")
        for (name, scene) in [("dusk", "dusk.clear.none"), ("night", "night.clear.none"), ("rain", "day.rain.none"),
                              ("snow", "day.snow.none"), ("halloween", "dusk.clear.halloween"), ("christmas", "night.snow.christmas")] {
            stage(scene)
            sleep(3)
            shot("home-" + name)
        }
    }

    func test2LockScreen() {
        stage("day.clear.none")
        let lock = NSSelectorFromString("pressLockButton")
        guard XCUIDevice.shared.responds(to: lock) else { return trace("no-lock-button") }
        XCUIDevice.shared.perform(lock)
        sleep(2)
        XCUIDevice.shared.perform(lock)
        sleep(2)
        trace("lock")
        shot("lock-plain")
        at(0.5, 0.55).press(forDuration: 2.5)
        sleep(3)
        trace("lock-editing")
        tap(["Customize", "Customise", "Personnaliser"])
        sleep(3)
        trace("lock-customise")
        tap(["Lock Screen", "Écran verrouillé"], wait: 3)
        sleep(3)
        trace("lock-editor")
    }
}
