import XCTest
import AVFoundation
@testable import Echo

final class SantaMinuteTests: XCTestCase {
    func testAutoplayIsReservedForAnExplicitFirstJourney() {
        XCTAssertTrue(MinuteScreening.automatic(seen: false, restoring: false, reduced: false, voiceOver: false))
        for bit in 1...15 {
            XCTAssertFalse(MinuteScreening.automatic(seen: bit & 1 != 0, restoring: bit & 2 != 0,
                                                     reduced: bit & 4 != 0, voiceOver: bit & 8 != 0))
        }
    }

    func testBothCaptionsFollowTheSameClock() {
        var previous = 0.0
        for line in MinuteLine.script {
            XCTAssertGreaterThanOrEqual(line.start, previous)
            XCTAssertGreaterThan(line.end, line.start)
            XCTAssertLessThanOrEqual(line.end, MinuteFilm.seconds)
            XCTAssertFalse(line.ru.isEmpty || line.en.isEmpty)
            XCTAssertEqual(MinuteLine.active(at: line.start), line)
            XCTAssertNotEqual(MinuteLine.active(at: line.end), line)
            previous = line.end
        }
        XCTAssertNil(MinuteLine.active(at: 10))
        XCTAssertNil(MinuteLine.active(at: 17))
    }

    @MainActor
    func testFilmCanPlayOfflineWithEveryAudioPreference() async throws {
        for name in ["TillyPortrait", "MinuteDial", "EchoSleigh"] {
            let still = try XCTUnwrap(UIImage(named: name))
            XCTAssertEqual(still.size.width * 16, still.size.height * 9, accuracy: 1)
        }
        for music in [false,true] {
            for sound in [false,true] {
                let item = try await MinuteFilm.item(music: music, sound: sound)
                let duration = try await item.asset.load(.duration)
                let video = try await item.asset.loadTracks(withMediaType: .video)
                let audio = try await item.asset.loadTracks(withMediaType: .audio)
                XCTAssertEqual(duration.seconds, 17, accuracy: 0.055)
                XCTAssertEqual(video.count, 1)
                XCTAssertEqual(audio.count, (music ? 1 : 0) + (sound ? 1 : 0))
            }
        }
    }
}
