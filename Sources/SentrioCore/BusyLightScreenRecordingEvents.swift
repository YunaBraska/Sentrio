import Foundation
#if !SENTRIO_APP_STORE
    import OSLog
#endif

enum BusyLightScreenRecordingEvents {
    static let started = "Success starting new stream="
    static let heartbeat = "Health: captureSession="
    static let stopping = "SCCaptureSession stopAndInvalidate"
    static let released = "SCCaptureSession dealloc"

    private struct Session: Hashable {
        let processID: Int32
        let address: Substring
    }

    static func activeSessionCount(_ events: some Sequence<(processID: Int32, message: String)>) -> Int {
        var sessions: [Session: Bool] = [:]
        for (processID, message) in events {
            if message.contains(stopping) || message.contains(released) {
                if let address = sessionAddress(in: message, after: " session=") {
                    sessions[Session(processID: processID, address: address)] = false
                }
            } else if let address = sessionAddress(in: message, after: started) {
                // Allow the service to reuse an address after releasing the previous stream.
                sessions.removeValue(forKey: Session(processID: processID, address: address))
            } else if let address = sessionAddress(in: message, after: heartbeat),
                      let frameField = message.range(of: " screenframeCount="),
                      let frames = UInt(message[frameField.upperBound...].prefix(while: \.isNumber)),
                      frames > 0
            {
                let session = Session(processID: processID, address: address)
                // Require video frames. A stream can start for system audio alone.
                // Ignore telemetry that arrives after an explicit stop.
                if sessions[session] == nil {
                    sessions[session] = true
                }
            }
        }
        return sessions.values.filter { $0 }.count
    }

    private static func sessionAddress(in message: String, after marker: String) -> Substring? {
        guard let range = message.range(of: marker + "0x") else { return nil }
        let address = message[range.upperBound...].prefix(while: \.isHexDigit)
        return address.isEmpty ? nil : address
    }

    #if !SENTRIO_APP_STORE
        static func activeSessionCount(since: Date) throws -> Int {
            let store = try OSLogStore.local()
            let predicate = NSPredicate(
                format: "process == %@ AND (eventMessage CONTAINS %@ OR eventMessage CONTAINS %@ OR eventMessage CONTAINS %@ OR eventMessage CONTAINS %@)",
                "replayd", started, heartbeat, stopping, released
            )
            let entries = try store.getEntries(at: store.position(date: since), matching: predicate)
            return activeSessionCount(entries.lazy.compactMap {
                guard let entry = $0 as? OSLogEntryLog, entry.date >= since else { return nil }
                return (processID: entry.processIdentifier, message: entry.composedMessage)
            })
        }
    #endif
}
