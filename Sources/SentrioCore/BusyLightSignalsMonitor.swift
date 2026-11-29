import AppKit
import Combine
import CoreAudio
import CoreMediaIO
import Foundation
import MediaPlayer

final class BusyLightSignalsMonitor: ObservableObject {
    enum RuntimeMode {
        case live
        case isolated
    }

    @Published private(set) var signals = BusyLightSignals(
        microphoneInUse: false,
        cameraInUse: false,
        screenRecordingInUse: false,
        musicPlaying: false
    )

    private let camera: BusyLightCameraMonitor?
    private let screenRecording: BusyLightScreenRecordingMonitor?
    private let audioActivity: BusyLightAudioActivityMonitor?
    private var cancellables = Set<AnyCancellable>()

    init(
        audio: AudioManager,
        mode: RuntimeMode = .live,
        screenRecordingEnabled: AnyPublisher<Bool, Never> = Just(false).eraseToAnyPublisher()
    ) {
        guard mode == .live else {
            camera = nil
            screenRecording = nil
            audioActivity = nil
            return
        }

        let camera = BusyLightCameraMonitor()
        let screenRecording = BusyLightScreenRecordingMonitor(enabled: screenRecordingEnabled)
        let audioActivity = BusyLightAudioActivityMonitor(audio: audio)

        self.camera = camera
        self.screenRecording = screenRecording
        self.audioActivity = audioActivity

        audioActivity.$signals
            .combineLatest(camera.$isCameraInUse, screenRecording.$isScreenRecordingInUse)
            .map { audio, camera, screen in
                BusyLightSignals(
                    microphoneInUse: audio.microphone,
                    cameraInUse: camera,
                    screenRecordingInUse: screen,
                    musicPlaying: audio.playback
                )
            }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] signals in self?.signals = signals }
            .store(in: &cancellables)
    }
}

// MARK: - Camera

private final class BusyLightCameraMonitor: ObservableObject {
    @Published private(set) var isCameraInUse = false

    private var listenerBlocks: [CMIODeviceID: CMIOObjectPropertyListenerBlock] = [:]
    private var systemListener: CMIOObjectPropertyListenerBlock?
    private let systemObjectID = CMIOObjectID(kCMIOObjectSystemObject)

    init() {
        installSystemListener()
        rebuildDeviceListeners()
        refresh()
    }

    deinit {
        removeSystemListener()
        removeDeviceListeners()
    }

    private func installSystemListener() {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )

        let block: CMIOObjectPropertyListenerBlock = { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.rebuildDeviceListeners()
                self?.refresh()
            }
        }
        if CMIOObjectAddPropertyListenerBlock(systemObjectID, &address, .main, block) == noErr {
            systemListener = block
        }
    }

    private func removeSystemListener() {
        guard let block = systemListener else { return }
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
        CMIOObjectRemovePropertyListenerBlock(systemObjectID, &address, .main, block)
        systemListener = nil
    }

    private func rebuildDeviceListeners() {
        removeDeviceListeners()

        for deviceID in listDevices() {
            installDeviceListener(deviceID: deviceID)
        }
    }

    private func installDeviceListener(deviceID: CMIODeviceID) {
        let objectID = CMIOObjectID(deviceID)
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )

        let block: CMIOObjectPropertyListenerBlock = { [weak self] _, _ in
            DispatchQueue.main.async { self?.refresh() }
        }

        let status = CMIOObjectAddPropertyListenerBlock(objectID, &address, .main, block)
        guard status == noErr else { return }
        listenerBlocks[deviceID] = block
    }

    private func removeDeviceListeners() {
        for (deviceID, block) in listenerBlocks {
            let objectID = CMIOObjectID(deviceID)
            var address = CMIOObjectPropertyAddress(
                mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
                mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
            )
            CMIOObjectRemovePropertyListenerBlock(objectID, &address, .main, block)
        }
        listenerBlocks.removeAll()
    }

    private func refresh() {
        let active = listDevices().contains(where: { isDeviceRunningSomewhere(deviceID: $0) })
        if isCameraInUse != active {
            isCameraInUse = active
        }
    }

    private func listDevices() -> [CMIODeviceID] {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )

        var dataSize: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(systemObjectID, &address, 0, nil, &dataSize) == noErr else { return [] }

        let count = Int(dataSize) / MemoryLayout<CMIODeviceID>.size
        guard count > 0 else { return [] }

        var devices = Array(repeating: CMIODeviceID(), count: count)
        var used: UInt32 = 0
        let status = devices.withUnsafeMutableBytes { buf in
            CMIOObjectGetPropertyData(systemObjectID, &address, 0, nil, dataSize, &used, buf.baseAddress)
        }
        guard status == noErr else { return [] }
        return Array(devices.prefix(Int(used) / MemoryLayout<CMIODeviceID>.size))
    }

    private func isDeviceRunningSomewhere(deviceID: CMIODeviceID) -> Bool {
        let objectID = CMIOObjectID(deviceID)
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )

        var running: UInt32 = 0
        var used: UInt32 = 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        let status = CMIOObjectGetPropertyData(objectID, &address, 0, nil, size, &used, &running)
        return status == noErr && running != 0
    }
}

// MARK: - Core Audio input and playback activity

private final class BusyLightAudioActivityMonitor: ObservableObject {
    struct Signals: Equatable {
        var microphone = false
        var playback = false
    }

    @Published private(set) var signals = Signals()

    private let audio: AudioManager
    private var timer: Timer?
    private var consecutiveActiveSamples = 0
    private var consecutiveInactiveSamples = 0

    private static let activationSamplesRequired = 2
    private static let deactivationSamplesRequired = 3

    init(audio: AudioManager) {
        self.audio = audio
        refresh()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    deinit {
        timer?.invalidate()
    }

    private func refresh() {
        let activity = readProcessActivity()
        // Older macOS versions can report the default input's device activity without process-level data.
        let microphone = activity?.input ?? audio.defaultInput.map {
            let running = uint32Property(objectID: $0.id, selector: kAudioDevicePropertyDeviceIsRunningSomewhere) ?? 0
            return running != 0
        } ?? false
        let next = Signals(microphone: microphone, playback: playbackState(outputActive: activity?.output == true))
        if signals != next {
            signals = next
        }
    }

    private func playbackState(outputActive: Bool) -> Bool {
        if hasNowPlayingSignal() {
            consecutiveActiveSamples = Self.activationSamplesRequired
            consecutiveInactiveSamples = 0
            return true
        }

        if outputActive {
            consecutiveActiveSamples = min(consecutiveActiveSamples + 1, Self.activationSamplesRequired)
            consecutiveInactiveSamples = 0
            return signals.playback || consecutiveActiveSamples == Self.activationSamplesRequired
        }

        consecutiveInactiveSamples = min(consecutiveInactiveSamples + 1, Self.deactivationSamplesRequired)
        consecutiveActiveSamples = 0
        return signals.playback && consecutiveInactiveSamples < Self.deactivationSamplesRequired
    }

    private func hasNowPlayingSignal() -> Bool {
        let nowPlaying = MPNowPlayingInfoCenter.default()
        if nowPlaying.playbackState == .playing {
            return true
        }

        guard let info = nowPlaying.nowPlayingInfo else { return false }
        if let rate = info[MPNowPlayingInfoPropertyPlaybackRate] as? Double {
            return rate > 0.01
        }
        if let rate = info[MPNowPlayingInfoPropertyPlaybackRate] as? Float {
            return rate > 0.01
        }
        if let rate = info[MPNowPlayingInfoPropertyPlaybackRate] as? NSNumber {
            return rate.doubleValue > 0.01
        }
        return false
    }

    private func readProcessActivity() -> BusyLightAudioActivity? {
        guard let processObjectIDs = processObjectIDs() else { return nil }
        var activity = BusyLightAudioActivity()
        let ownPID = ProcessInfo.processInfo.processIdentifier

        for objectID in processObjectIDs {
            activity.include(
                inputRunning: uint32Property(objectID: objectID, selector: kAudioProcessPropertyIsRunningInput),
                outputRunning: uint32Property(objectID: objectID, selector: kAudioProcessPropertyIsRunningOutput),
                processID: int32Property(objectID: objectID, selector: kAudioProcessPropertyPID),
                ownProcessID: ownPID
            )
            if activity.input, activity.output {
                break
            }
        }
        return activity
    }

    private func processObjectIDs() -> [AudioObjectID]? {
        let systemObjectID = AudioObjectID(kAudioObjectSystemObject)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(systemObjectID, &address, 0, nil, &dataSize) == noErr else {
            return nil
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        guard count > 0 else { return [] }

        var processIDs = Array(repeating: AudioObjectID(), count: count)
        var usedSize = dataSize
        let status = processIDs.withUnsafeMutableBytes { buffer -> OSStatus in
            guard let baseAddress = buffer.baseAddress else { return -1 }
            return AudioObjectGetPropertyData(systemObjectID, &address, 0, nil, &usedSize, baseAddress)
        }
        guard status == noErr else { return nil }
        return Array(processIDs.prefix(Int(usedSize) / MemoryLayout<AudioObjectID>.size))
    }

    private func uint32Property(
        objectID: AudioObjectID,
        selector: AudioObjectPropertySelector
    ) -> UInt32? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &size, &value)
        guard status == noErr else { return nil }
        return value
    }

    private func int32Property(
        objectID: AudioObjectID,
        selector: AudioObjectPropertySelector
    ) -> Int32? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: Int32 = 0
        var size = UInt32(MemoryLayout<Int32>.size)
        let status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &size, &value)
        guard status == noErr else { return nil }
        return value
    }
}

// MARK: - Screen recording (best-effort)

enum BusyLightScreenRecordingProcess {
    static func isScreenRecordingUI(bundleIdentifier: String?) -> Bool {
        bundleIdentifier == "com.apple.screencaptureui"
    }
}

private final class BusyLightScreenRecordingMonitor: ObservableObject {
    @Published private(set) var isScreenRecordingInUse = false

    private var observers: [NSObjectProtocol] = []
    private var refreshTimer: Timer?
    #if !SENTRIO_APP_STORE
        private var eventTimer: DispatchSourceTimer?
        private var enabledObservation: AnyCancellable?
        private var samplingID: UUID?
    #endif

    init(enabled: AnyPublisher<Bool, Never>) {
        #if !SENTRIO_APP_STORE
            if ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 {
                enabledObservation = enabled.removeDuplicates()
                    .receive(on: DispatchQueue.main)
                    .sink { [weak self] enabled in self?.updateEventSampling(enabled: enabled) }
                return
            }
        #endif
        observeScreenshotHelper()
    }

    private func observeScreenshotHelper() {
        let nc = NSWorkspace.shared.notificationCenter
        observers.append(nc.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refresh()
        })
        observers.append(nc.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refresh()
        })
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        refreshTimer?.tolerance = 0.2
        refresh()
    }

    deinit {
        let nc = NSWorkspace.shared.notificationCenter
        for o in observers {
            nc.removeObserver(o)
        }
        refreshTimer?.invalidate()
        #if !SENTRIO_APP_STORE
            eventTimer?.cancel()
        #endif
    }

    private func refresh() {
        setRecording(NSWorkspace.shared.runningApplications.contains { app in
            BusyLightScreenRecordingProcess.isScreenRecordingUI(bundleIdentifier: app.bundleIdentifier)
        })
    }

    private func setRecording(_ active: Bool) {
        if isScreenRecordingInUse != active {
            isScreenRecordingInUse = active
        }
    }

    #if !SENTRIO_APP_STORE
        private func updateEventSampling(enabled: Bool) {
            eventTimer?.cancel()
            eventTimer = nil
            samplingID = nil
            guard enabled else {
                setRecording(false)
                return
            }

            let id = UUID()
            samplingID = id
            let timer = DispatchSource.makeTimerSource(queue: DispatchQueue(
                label: "com.sentrio.busylight.screen-recording",
                qos: .utility
            ))
            timer.setEventHandler { [weak self] in
                // The service normally reports activity every five seconds. Bound the read so
                // a missed stop or service restart cannot leave the signal permanently on.
                let since = Date().addingTimeInterval(-14)
                let count = try? BusyLightScreenRecordingEvents.activeSessionCount(since: since)
                DispatchQueue.main.async { [weak self] in
                    guard let self, samplingID == id else { return }
                    setRecording((count ?? 0) > 0)
                }
            }
            timer.schedule(deadline: .now(), repeating: .seconds(3), leeway: .milliseconds(500))
            eventTimer = timer
            timer.resume()
        }
    #endif
}
