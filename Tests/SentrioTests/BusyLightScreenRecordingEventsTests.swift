import Foundation
@testable import SentrioCore
import XCTest

final class BusyLightScreenRecordingEventsTests: XCTestCase {
    func test_pickerAndScreenshotEventsDoNotStartCapture() {
        XCTAssertFalse(isRecording([
            "fetchShareableContentWithOption complete",
            "updateScreenCaptureDidStart: hasStarted=1",
            "captureScreenshot complete",
            "startCapture: complete",
        ]))
    }

    func test_runningStreamTurnsOffAsSoonAsItsStopEventArrives() {
        let frames = "Health: captureSession=0x1a streamID=<private> screenframeCount=150"
        let stop = "-[SCCaptureSession stopAndInvalidateWithStreamData:userStopped:]:1337 session=0x1a"

        XCTAssertTrue(isRecording([frames]))
        XCTAssertFalse(isRecording([frames, stop]))
        XCTAssertFalse(isRecording([frames, stop, frames]))
    }

    func test_stoppingOneStreamKeepsOtherStreamsActive() {
        XCTAssertTrue(isRecording([
            "Health: captureSession=0x1a streamID=<private> screenframeCount=150",
            "Health: captureSession=0x2b streamID=<private> screenframeCount=110",
            "-[SCCaptureSession dealloc]:387 session=0x1a",
        ]))
    }

    func test_recentEmittedFramesRecoverAnAlreadyRunningStream() {
        XCTAssertTrue(isRecording([
            "Health: captureSession=0x1a streamID=<private> screenframeCount=150",
        ]))
    }

    func test_reusedAddressAcceptsVideoMetadataBeforeStartConfirmation() {
        XCTAssertTrue(isRecording([
            "-[SCCaptureSession dealloc]:387 session=0x1a",
            "-[SCCaptureSession startWithCompletionHandler:]:1212 session=0x1a",
            "-[RPClient captureSessionDidChange:withScreenAspectRatio:]:2486 client=0x2b captureSession=0x1a aspectRatio=1.209110",
            "Success starting new stream=0x1a",
        ]))
    }

    func test_videoAspectRatioAfterStartConfirmationActivatesWithoutWaitingForFrames() {
        XCTAssertTrue(isRecording([
            "Success starting new stream=0x1a",
            "-[RPClient captureSessionDidChange:withScreenAspectRatio:]:2486 client=0x2b captureSession=0x1a aspectRatio=1.000000",
            "Health: captureSession=0x1a streamID=<private> screenframeCount=0 _screenTimeSeconds=0.000000",
        ]))
    }

    func test_healthWithPriorVideoTimestampRecoversAnUnchangingScreen() {
        XCTAssertTrue(isRecording([
            "Health: captureSession=0x1a streamID=<private> screenframeCount=0 _audioFrameCount=0 _screenTimeSeconds=783439.100012",
        ]))
    }

    func test_startAndAudioLogsWithoutVideoDoNotActivateSignal() {
        XCTAssertFalse(isRecording([
            "Success starting new stream=0x1a",
            "-[RPClient captureSessionDidChange:withScreenAspectRatio:]:2486 client=0x2b captureSession=0x1a aspectRatio=0.000000",
            "Health: captureSession=0x1a streamID=<private> screenframeCount=0 _audioFrameCount=100 _screenTimeSeconds=0.000000",
            "-[RPClient captureSessionDidChange:withScreenAspectRatio:]:2486 client=0x2b captureSession=0x3c aspectRatio=1.000000",
        ]))
    }

    func test_lateVideoMetadataAfterStopCannotReactivateStream() {
        XCTAssertFalse(isRecording([
            "Success starting new stream=0x1a",
            "-[SCCaptureSession stopAndInvalidateWithStreamData:userStopped:]:1337 session=0x1a",
            "-[RPClient captureSessionDidChange:withScreenAspectRatio:]:2486 client=0x2b captureSession=0x1a aspectRatio=1.000000",
        ]))
    }

    func test_emptyOrMalformedEvidenceDoesNotActivateSignal() {
        XCTAssertFalse(isRecording([]))
        XCTAssertFalse(isRecording([
            "Success starting new stream=0x1a",
            "Success starting new stream=<private>",
            "Health: captureSession=0x1a streamID=<private> screenframeCount=0",
            "Health: captureSession=0x2b streamID=<private> screenframeCount=<private>",
        ]))
    }

    func test_lastEventWinsWhenAnAddressIsReused() {
        XCTAssertTrue(isRecording([
            "Health: captureSession=0x1a streamID=<private> screenframeCount=150",
            "-[SCCaptureSession dealloc]:387 session=0x1a",
            "Success starting new stream=0x1a",
            "Health: captureSession=0x1a streamID=<private> screenframeCount=120",
        ]))
    }

    func test_stopFromAnotherDaemonDoesNotAffectTheActiveStream() {
        let count = BusyLightScreenRecordingEvents.activeSessionCount([
            (processID: 5, message: "Health: captureSession=0x1a screenframeCount=150"),
            (processID: 9, message: "-[SCCaptureSession dealloc]:387 session=0x1a"),
        ])
        XCTAssertEqual(count, 1)
    }

    private func isRecording(_ messages: [String]) -> Bool {
        BusyLightScreenRecordingEvents.activeSessionCount(messages.map { (processID: 5, message: $0) }) > 0
    }
}
