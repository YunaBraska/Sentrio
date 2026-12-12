struct BusyLightAudioActivity: Equatable {
    private(set) var input = false
    private(set) var output = false

    mutating func include(inputRunning: UInt32?, outputRunning: UInt32?, processID: Int32?, ownProcessID: Int32) {
        guard let processID, processID > 0, processID != ownProcessID else { return }
        input = input || inputRunning == 1
        output = output || outputRunning == 1
    }
}
