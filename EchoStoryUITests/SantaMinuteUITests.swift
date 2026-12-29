import XCTest

/// Isolated preview books prevent test runs from touching a real saved journey.
final class SantaMinuteUITests: XCTestCase {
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
}
