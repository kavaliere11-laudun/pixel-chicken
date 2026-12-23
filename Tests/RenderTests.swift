import XCTest

/// Every scene draws: each special day (and each special-day prop), each weather, each time of day,
/// at the sizes of the app and the small, medium and large widgets (PixelArt.swift).
final class RenderTests: StoreTestCase {
    func testEverySceneDraws() {
        var days: [Occasion.Today] = Occasion.allCases.filter { $0 != .specialDay }.map { Occasion.Today(occasion: $0) }
        days += SpecialProp.allCases.map { Occasion.Today(occasion: .specialDay, prop: $0) }
        let sizes = [(32, 32), (68, 32), (32, 34), (40, 30)]
        var drawn = 0
        for day in days {
            for sky in [SkyPhase.dawn, .day, .dusk, .night] {
                for weather in WeatherKind.allCases {
                    for (cols, rows) in sizes {
                        let s = DayPlan.preview(sky: sky, weather: weather, cols: cols, date: date(2026, 3, 10),
                                                occasion: day, calendar: london).state
                        let grid = SceneRenderer.full(cols: cols, rows: rows, state: s)
                        XCTAssertEqual(grid.cols, cols)
                        XCTAssertEqual(grid.rows, rows)
                        XCTAssertNotNil(grid.cgImage(), "\(day) \(sky) \(weather) \(cols)x\(rows)")
                        drawn += 1
                    }
                }
            }
        }
        XCTAssertGreaterThan(drawn, 2000)
    }

    func testCoopIsCentredOnTheMediumWidget() {
        XCTAssertEqual(SceneRenderer.coopX(cols: 68), 22)
        XCTAssertEqual(SceneRenderer.coopX(cols: 32), 4)
    }

    func testSpecialDayDressesHerByProp() {
        let salmon = DayPlan.preview(sky: .day, weather: .clear, cols: 68, date: date(2026, 3, 10),
                                     occasion: Occasion.Today(occasion: .specialDay, prop: .salmon), calendar: london).state
        XCTAssertEqual(salmon.hat, .party)
        let hearts = DayPlan.preview(sky: .day, weather: .clear, cols: 68, date: date(2026, 3, 10),
                                     occasion: Occasion.Today(occasion: .specialDay, prop: .hearts), calendar: london).state
        XCTAssertEqual(hearts.hat, .none)
    }

    /// Under a hat her crest is gone in every pose, and nothing else changes.
    func testNoCrestUnderAHat() {
        for frame in [ChickenFrame.stand, .walk, .look, .pant, .peck, .sit, .sleep] {
            let bare = frame.spriteUnderHat
            XCTAssertEqual(bare.count, frame.sprite.count)
            for (y, row) in frame.sprite.enumerated() {
                if frame.crestRows.contains(y) {
                    XCTAssertTrue(row.contains("R"), "\(frame) row \(y)")
                    XCTAssertEqual(bare[y], row.replacingOccurrences(of: "R", with: "."))
                } else {
                    XCTAssertEqual(bare[y], row)
                }
            }
        }
    }
}
