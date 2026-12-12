@testable import SentrioCore
import XCTest

final class BusyLightAudioActivityTests: XCTestCase {
    func test_tracksInputAndOutputFromDifferentExternalProcesses() {
        var activity = BusyLightAudioActivity()
        activity.include(inputRunning: 1, outputRunning: 0, processID: 12, ownProcessID: 99)
        XCTAssertTrue(activity.input)
        XCTAssertFalse(activity.output)

        activity.include(inputRunning: 0, outputRunning: 1, processID: 34, ownProcessID: 99)
        activity.include(inputRunning: 0, outputRunning: 0, processID: 56, ownProcessID: 99)

        XCTAssertTrue(activity.input)
        XCTAssertTrue(activity.output)
    }

    func test_ignoresSentrioMonitoringAndProcessesWithoutAnIdentity() {
        var activity = BusyLightAudioActivity()
        activity.include(inputRunning: 1, outputRunning: 1, processID: 99, ownProcessID: 99)
        activity.include(inputRunning: 1, outputRunning: 1, processID: nil, ownProcessID: 99)
        activity.include(inputRunning: 1, outputRunning: 1, processID: -1, ownProcessID: 99)
        activity.include(inputRunning: nil, outputRunning: 0, processID: 12, ownProcessID: 99)

        XCTAssertFalse(activity.input)
        XCTAssertFalse(activity.output)
    }

    func test_playbackAloneDoesNotCountAsMicrophoneUse() {
        var activity = BusyLightAudioActivity()
        activity.include(inputRunning: nil, outputRunning: 1, processID: 12, ownProcessID: 99)

        XCTAssertFalse(activity.input)
        XCTAssertTrue(activity.output)
    }
}
