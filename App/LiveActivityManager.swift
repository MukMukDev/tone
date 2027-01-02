import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(UIKit)
import UIKit
#endif

@MainActor
enum LiveActivityManager {
    #if canImport(ActivityKit)
    private static var lastState: ToneActivityAttributes.ContentState?
    private static var lastSoundbarName: String?
    private static var disconnectWorkItem: DispatchWorkItem?
    #if canImport(UIKit)
    private static var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    #endif

    static func sync(
        enabled: Bool,
        isReady: Bool,
        soundbarName: String,
        state: SoundbarState
    ) {
        guard #available(iOS 16.2, *) else { return }
        guard enabled else {
            endAll()
            return
        }
        guard isReady else {
            handleDisconnect(immediate: false)
            return
        }
        cancelPendingDisconnect()
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let styleName: String = {
            switch state.profile {
            case .music: return "Music"
            case .voice: return "Voice"
            case .movie: return "Movie"
            case .stadium: return "Stadium"
            case nil: return "—"
            }
        }()

        let modeName: String = {
            switch state.listeningMode {
            case .off: return "off"
            case .auto: return "auto"
            case .night: return "night"
            case nil: return "off"
            }
        }()

        let sourceName: String = {
            if let code = state.sourceCode {
                return SoundbarInput(rawValue: code)?.name ?? String(format: "0x%04X", Int(code))
            }
            return "—"
        }()

        let contentState = ToneActivityAttributes.ContentState(
            soundStyle: styleName,
            autoVolumeMode: modeName,
            source: sourceName,
            audioFormat: state.audioFormatLabel,
            bass: state.bass,
            treble: state.treble
        )

        let existing = Activity<ToneActivityAttributes>.activities
        if let current = existing.first(where: { $0.attributes.soundbarName == soundbarName }) {
            // Clean up any stray duplicates
            for other in existing where other.id != current.id {
                Task { await other.end(nil, dismissalPolicy: .immediate) }
            }
            if lastState == contentState && lastSoundbarName == soundbarName {
                return
            }
            lastState = contentState
            lastSoundbarName = soundbarName
            let content = ActivityContent(state: contentState, staleDate: nil)
            Task { await current.update(content) }
            return
        }

        // End activities for a different soundbar before starting a new one
        for other in existing {
            Task { await other.end(nil, dismissalPolicy: .immediate) }
        }

        let attributes = ToneActivityAttributes(soundbarName: soundbarName)
        let content = ActivityContent(state: contentState, staleDate: nil)
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
            lastState = contentState
            lastSoundbarName = soundbarName
        } catch {
            // Ignore silently if Live Activities are disabled or throttled
        }
    }

    static func handleDisconnect(immediate: Bool) {
        guard #available(iOS 16.2, *) else { return }
        guard !Activity<ToneActivityAttributes>.activities.isEmpty else { return }
        if immediate {
            endAll()
            return
        }
        guard disconnectWorkItem == nil else { return }

        #if canImport(UIKit)
        let isBackground = UIApplication.shared.applicationState == .background
        if backgroundTaskID == .invalid {
            backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "EndToneLiveActivity") {
                Task { @MainActor in
                    endAll()
                }
            }
        }
        let delay: TimeInterval = isBackground ? 2.0 : 10.0
        #else
        let delay: TimeInterval = 10.0
        #endif

        let work = DispatchWorkItem {
            disconnectWorkItem = nil
            endAll()
        }
        disconnectWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private static func cancelPendingDisconnect() {
        disconnectWorkItem?.cancel()
        disconnectWorkItem = nil
        endBackgroundTaskIfNeeded()
    }

    static func endAll() {
        guard #available(iOS 16.2, *) else { return }
        disconnectWorkItem?.cancel()
        disconnectWorkItem = nil
        lastState = nil
        lastSoundbarName = nil
        let activities = Activity<ToneActivityAttributes>.activities
        guard !activities.isEmpty else {
            endBackgroundTaskIfNeeded()
            return
        }
        #if canImport(UIKit)
        if backgroundTaskID == .invalid {
            backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "EndToneLiveActivity") {
                Task { @MainActor in
                    endBackgroundTaskIfNeeded()
                }
            }
        }
        #endif
        Task { @MainActor in
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            endBackgroundTaskIfNeeded()
        }
    }

    private static func endBackgroundTaskIfNeeded() {
        #if canImport(UIKit)
        if backgroundTaskID != .invalid {
            let id = backgroundTaskID
            backgroundTaskID = .invalid
            UIApplication.shared.endBackgroundTask(id)
        }
        #endif
    }
    #else
    static func sync(enabled: Bool, isReady: Bool, soundbarName: String, state: SoundbarState) {}
    static func handleDisconnect(immediate: Bool) {}
    static func endAll() {}
    #endif
}
