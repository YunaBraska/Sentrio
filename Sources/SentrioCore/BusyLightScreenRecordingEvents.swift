import Foundation
#if !SENTRIO_APP_STORE
    import OSLog
#endif

enum BusyLightScreenRecordingEvents {
    private static let starting = "SCCaptureSession startWithCompletionHandler:"
    private static let started = "Success starting new stream="
    private static let videoFormat = "captureSessionDidChange:withScreenAspectRatio:"
    private static let heartbeat = "Health: captureSession="
    private static let stopping = "SCCaptureSession stopAndInvalidate"
    private static let released = "SCCaptureSession dealloc"

    private struct Session: Hashable {
        let processID: Int32
        let address: Substring
    }

    private enum State {
        case videoBeforeStart
        case started
        case active
        case stopped
    }

    static func activeSessionCount(_ events: some Sequence<(processID: Int32, message: String)>) -> Int {
        var sessions: [Session: State] = [:]
        for (processID, message) in events {
            if message.contains(stopping) || message.contains(released) {
                if let address = sessionAddress(in: message, after: " session=") {
                    sessions[Session(processID: processID, address: address)] = .stopped
                }
            } else if message.contains(starting), let address = sessionAddress(in: message, after: " session=") {
                // A new start can reuse an address before its success callback arrives.
                sessions.removeValue(forKey: Session(processID: processID, address: address))
            } else if let address = sessionAddress(in: message, after: started) {
                let session = Session(processID: processID, address: address)
                switch sessions[session] {
                case .videoBeforeStart, .active:
                    sessions[session] = .active
                default:
                    sessions[session] = .started
                }
            } else if message.contains(videoFormat),
                      let address = sessionAddress(in: message, after: " captureSession="),
                      hasPositiveValue(in: message, after: " aspectRatio=")
            {
                let session = Session(processID: processID, address: address)
                switch sessions[session] {
                case .started:
                    sessions[session] = .active
                case nil:
                    sessions[session] = .videoBeforeStart
                default:
                    break
                }
            } else if let address = sessionAddress(in: message, after: heartbeat),
                      hasPositiveValue(in: message, after: " screenframeCount=")
                      || hasPositiveValue(in: message, after: " _screenTimeSeconds=")
            {
                let session = Session(processID: processID, address: address)
                // The last video timestamp persists even when no new pixels change.
                if sessions[session] != .stopped {
                    sessions[session] = .active
                }
            }
        }
        return sessions.values.count { $0 == .active }
    }

    private static func hasPositiveValue(in message: String, after marker: String) -> Bool {
        guard let range = message.range(of: marker),
              let value = Double(message[range.upperBound...].prefix(while: { !$0.isWhitespace }))
        else { return false }
        return value.isFinite && value > 0
    }

    private static func sessionAddress(in message: String, after marker: String) -> Substring? {
        guard let range = message.range(of: marker + "0x") else { return nil }
        let address = message[range.upperBound...].prefix(while: \.isHexDigit)
        return address.isEmpty ? nil : address
    }

    #if !SENTRIO_APP_STORE
        private static let predicate = NSPredicate(
            format: "process == %@ AND (eventMessage CONTAINS %@ OR eventMessage CONTAINS %@ OR eventMessage CONTAINS %@ OR eventMessage CONTAINS %@ OR eventMessage CONTAINS %@ OR eventMessage CONTAINS %@)",
            "replayd", starting, started, videoFormat, heartbeat, stopping, released
        )

        static func activeSessionCount(since: Date) throws -> Int {
            let store = try OSLogStore.local()
            let entries = try store.getEntries(at: store.position(date: since), matching: predicate)
            return activeSessionCount(entries.lazy.compactMap {
                guard let entry = $0 as? OSLogEntryLog, entry.date >= since else { return nil }
                return (processID: entry.processIdentifier, message: entry.composedMessage)
            })
        }
    #endif
}
