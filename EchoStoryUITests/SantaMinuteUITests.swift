import XCTest

/// Isolated preview books prevent test runs from touching a real saved journey.
final class SantaMinuteUITests: XCTestCase {
    @MainActor
    func testEndlessNightUnlockAndFlight() {
        let app = XCUIApplication()
        app.launchArguments = ["-nightGate", "-russian", "-sampleAlbum", "29"]
        app.launch()
        XCTAssertTrue(app.buttons["В путешествие"].waitForExistence(timeout: 22))
        XCTAssertFalse(app.buttons["Начать ночь"].exists)
        app.launchArguments = ["-nightGate", "-russian", "-sampleAlbum", "30"]
        app.launch()
        let start = app.buttons["Начать ночь"]
        XCTAssertTrue(start.waitForExistence(timeout: 22))
        XCTAssertTrue(app.buttons["Открыть альбом"].exists)
        start.tap()
        let count = app.descendants(matching: .any)["Подарков доставлено"]
        XCTAssertTrue(count.waitForExistence(timeout: 15))
        XCTAssertEqual(count.value as? String, "0 / 5")
        XCTAssertTrue(app.buttons["Пауза"].exists)
    }

    @MainActor
    func testMedalCollectionShowsUnlockConditions() {
        let app = XCUIApplication()
        app.launchArguments = ["-records", "-russian", "-sampleAlbum", "5"]
        app.launch()
        let collection = app.buttons["records.medals"]
        XCTAssertTrue(collection.waitForExistence(timeout: 18))
        collection.tap()
        let express = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", "Доставь три подарка за пять секунд")).firstMatch
        XCTAssertTrue(express.waitForExistence(timeout: 5))
    }

    @MainActor
    func testBookPauseAndSkipReturnToReading() {
        let app = XCUIApplication()
        app.launchArguments = ["-minuteBook", "-russian"]
        app.launch()
        let movie = app.buttons["Смотреть мультфильм"]
        XCTAssertTrue(movie.waitForExistence(timeout: 12))
        movie.tap()
        let pause = app.buttons["Пауза"]
        XCTAssertTrue(pause.waitForExistence(timeout: 5))
        pause.tap()
        let resume = app.buttons["Продолжить"]
        XCTAssertTrue(resume.waitForExistence(timeout: 4))
        resume.tap()
        app.buttons["Пропустить"].tap()
        XCTAssertTrue(movie.waitForExistence(timeout: 4))
        XCTAssertTrue(movie.isHittable)
    }

    @MainActor
    func testPrologueReachesRovaniemi() {
        let app = XCUIApplication()
        app.launchArguments = ["-minuteIntro", "-russian", "-flightTrace"]
        app.launch()
        XCTAssertTrue(app.buttons["Пропустить"].waitForExistence(timeout: 12))
        let counter = app.descendants(matching: .any)["Подарков доставлено"]
        XCTAssertFalse(counter.waitForExistence(timeout: 6), "Film ended early")
        XCTAssertTrue(counter.waitForExistence(timeout: 22))
        XCTAssertEqual(counter.value as? String, "0 / 5")
        XCTAssertFalse(app.buttons["Пропустить"].exists)
    }

    @MainActor
    func testFirstDeliveryWithTouchSteering() {
        let app = XCUIApplication()
        app.launchArguments = ["-santa", "rov", "-russian"]
        app.launch()
        let hint = app.staticTexts["Потяни за оленя в золотом круге"]
        XCTAssertTrue(hint.waitForExistence(timeout: 15))
        let count = app.descendants(matching: .any)["Подарков доставлено"]
        XCTAssertEqual(count.value as? String, "0 / 5")

        // Rovaniemi's first chimney is at (180, 350) on the 1000 × 1500
        // map. The pause button gives us the top inset on any iPhone.
        let screen = app.frame
        let top = app.buttons["Пауза"].frame.midY + 27
        let bottom = screen.maxY - 30
        let scale = min(screen.width / 1000, (bottom - top) / 1500)
        let target = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: screen.width / 2 - 320 * scale,
                                 dy: (top + bottom) / 2 - screen.minY + 400 * scale))
        target.press(forDuration: 3.0)
        XCTAssertFalse(hint.exists)
        XCTAssertEqual(count.value as? String, "1 / 5")
    }
}
