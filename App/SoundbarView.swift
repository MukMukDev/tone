import SwiftUI
#if canImport(AVFoundation)
import AVFoundation
#endif
#if canImport(UIKit)
import UIKit
#endif

private enum Haptics {
    #if canImport(AVFoundation)
    private static let audioQueue = DispatchQueue(label: "app.tone.audio", qos: .userInteractive)

    private static let configureSession: Void = {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
    }()

    private static let clickPlayer: AVAudioPlayer? = {
        _ = configureSession
        let sampleRate = 44_100
        let frameCount = Int(Double(sampleRate) * 0.018) // 18 ms crisp bright click
        var pcm = [Int16](repeating: 0, count: frameCount)
        for i in 0..<frameCount {
            let t = Double(i) / Double(sampleRate)
            let attack = min(1.0, t / 0.0006)
            let decay = exp(-t * 320.0)
            let tone = 0.65 * sin(2.0 * .pi * 3400.0 * t)
                + 0.35 * sin(2.0 * .pi * 5800.0 * t)
            let sample = max(-1.0, min(1.0, tone * attack * decay * 0.9))
            pcm[i] = Int16(sample * Double(Int16.max))
        }
        let dataSize = UInt32(frameCount * 2)
        var wav = Data()
        wav.append(contentsOf: "RIFF".utf8)
        wav.append(withUnsafeBytes(of: (36 + dataSize).littleEndian) { Data($0) })
        wav.append(contentsOf: "WAVEfmt ".utf8)
        wav.append(withUnsafeBytes(of: UInt32(16).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt32(sampleRate).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt32(sampleRate * 2).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(2).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(16).littleEndian) { Data($0) })
        wav.append(contentsOf: "data".utf8)
        wav.append(withUnsafeBytes(of: dataSize.littleEndian) { Data($0) })
        pcm.withUnsafeBufferPointer { buf in
            wav.append(UnsafeBufferPointer(start: UnsafeRawPointer(buf.baseAddress!).assumingMemoryBound(to: UInt8.self),
                                           count: Int(dataSize)))
        }
        let player = try? AVAudioPlayer(data: wav)
        player?.volume = 0.85
        player?.prepareToPlay()
        return player
    }()

    private static let tonePlayer: AVAudioPlayer? = {
        _ = configureSession
        let sampleRate = 44_100
        let duration = 0.48
        let frameCount = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: frameCount)
        for i in 0..<frameCount {
            let t = Double(i) / Double(sampleRate)
            let attack = min(1.0, t / 0.045)
            let release = t > 0.14 ? exp(-(t - 0.14) * 9.5) : 1.0
            let wave = 0.88 * sin(2.0 * .pi * 440.0 * t)
                + 0.12 * sin(2.0 * .pi * 880.0 * t)
            let sample = max(-1.0, min(1.0, wave * attack * release * 0.42))
            pcm[i] = Int16(sample * Double(Int16.max))
        }
        let dataSize = UInt32(frameCount * 2)
        var wav = Data()
        wav.append(contentsOf: "RIFF".utf8)
        wav.append(withUnsafeBytes(of: (36 + dataSize).littleEndian) { Data($0) })
        wav.append(contentsOf: "WAVEfmt ".utf8)
        wav.append(withUnsafeBytes(of: UInt32(16).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt32(sampleRate).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt32(sampleRate * 2).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(2).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(16).littleEndian) { Data($0) })
        wav.append(contentsOf: "data".utf8)
        wav.append(withUnsafeBytes(of: dataSize.littleEndian) { Data($0) })
        pcm.withUnsafeBufferPointer { buf in
            wav.append(UnsafeBufferPointer(start: UnsafeRawPointer(buf.baseAddress!).assumingMemoryBound(to: UInt8.self),
                                           count: Int(dataSize)))
        }
        let player = try? AVAudioPlayer(data: wav)
        player?.volume = 0.7
        player?.prepareToPlay()
        return player
    }()

    private static let styleSwitchPlayer: AVAudioPlayer? = {
        _ = configureSession
        guard let url = Bundle.main.url(forResource: "style-switch", withExtension: "wav") else {
            return nil
        }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 0.75
        player?.prepareToPlay()
        return player
    }()
    #endif

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }

    static func click() {
        impact(.light)
        #if canImport(AVFoundation)
        audioQueue.async {
            if let player = clickPlayer {
                player.currentTime = 0
                player.play()
            }
        }
        #endif
    }

    static func referenceTone() {
        impact(.soft)
        #if canImport(AVFoundation)
        audioQueue.async {
            if let player = tonePlayer {
                player.currentTime = 0
                player.play()
            }
        }
        #endif
    }

    static func styleSwitch() {
        impact(.medium)
        #if canImport(AVFoundation)
        audioQueue.async {
            if let player = styleSwitchPlayer {
                player.currentTime = 0
                player.play()
            }
        }
        #endif
    }

    static func selection() {
        #if canImport(UIKit)
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
        #endif
    }
}

private enum Plex {
    enum Face: String {
        case extraLight = "IBMPlexMono-ExtraLight"
        case regular = "IBMPlexMono-Regular"
        case medium = "IBMPlexMono-Medium"
        case semibold = "IBMPlexMono-SemiBold"
        case bold = "IBMPlexMono-Bold"
    }

    static func body(_ face: Face = .regular) -> Font {
        .custom(face.rawValue, size: 17, relativeTo: .body)
    }

    static func caption(_ face: Face = .regular) -> Font {
        .custom(face.rawValue, size: 12, relativeTo: .caption)
    }

    static func subheadline(_ face: Face = .regular) -> Font {
        .custom(face.rawValue, size: 15, relativeTo: .subheadline)
    }

    static func display(_ size: CGFloat) -> Font {
        .custom(Face.extraLight.rawValue, fixedSize: size)
    }
}
import UniformTypeIdentifiers

private struct PacketLogFile: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    let data: Data

    init(_ log: String) {
        data = Data(log.utf8)
    }

    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = bytes
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

extension ListeningMode {
    var label: LocalizedStringKey {
        switch self {
        case .off: "Off"
        case .auto: "On"
        case .night: "Nightmode"
        }
    }

    var title: LocalizedStringKey { label }
}

struct SoundbarView: View {
    @ObservedObject var model: SoundbarViewModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("tone.theme") private var theme = Theme.system
    @AppStorage("tone.waveformStyle") private var waveformStyle = WaveformStyle.dots
    @AppStorage("tone.typographyFamily") private var typographyFamily = TypographyFamily.rajdhani
    @AppStorage("tone.soundStyleWeight") private var soundStyleWeight = SoundStyleWeight.light
    @AppStorage("tone.nightSchedule.enabled") private var nightScheduleEnabled = false
    @AppStorage("tone.nightSchedule.start") private var nightScheduleStart = 22 * 60
    @AppStorage("tone.nightSchedule.end") private var nightScheduleEnd = 7 * 60
    @AppStorage("tone.liveActivity.enabled") private var liveActivityEnabled = true
    @AppStorage("tone.showTouches") private var showTouches = false
    @ScaledMetric(relativeTo: .largeTitle) private var wordmarkSize = 40.0
    @State private var activeDrawer: Drawer?
    @State private var drawerVisible = false
    @State private var editing: SoundbarDevice?
    @State private var exportLog: PacketLogFile?
    @State private var exportFailed = false
    @State private var draft = ""
    @State private var showHeaderButtons = true
    @State private var headerPage = 1
    @State private var headerIsDragging = false
    @State private var signatureLit = false
    @FocusState private var renameFocused: Bool
    @Namespace private var appearanceNamespace

    private enum Drawer: Equatable {
        case devices, settings, source
    }

    private var colors: ThemeTokens { theme.tokens(for: colorScheme) }
    private var heroColors: ThemeTokens { colors }

    var body: some View {
        mainScrollView
            .overlay {
                #if canImport(UIKit)
                SlideInDrawerOverlay(
                    isPresented: drawerVisible,
                    reduceMotion: reduceMotion,
                    onDismiss: { closeDrawer() }
                ) {
                    drawerContent
                }
                .ignoresSafeArea()
                #else
                if let drawer = activeDrawer {
                    ZStack(alignment: .trailing) {
                        Color.black.opacity(drawerVisible ? 0.48 : 0)
                            .ignoresSafeArea()
                            .onTapGesture { closeDrawer() }
                        drawerPanel(drawer)
                            .frame(maxWidth: 420, maxHeight: .infinity)
                            .background(colors.background)
                    }
                }
                #endif
            }
            .font(Plex.body())
        .allowsTightening(false)
        .background {
            appBackground
            #if canImport(UIKit)
            TouchVisualizerBridge(enabled: showTouches)
                .allowsHitTesting(false)
            #endif
        }
        .foregroundStyle(colors.ink)
        .preferredColorScheme(theme.preferredColorScheme)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.applyNightScheduleIfNeeded()
                syncLiveActivity()
            }
        }
        .onChange(of: isReadyForDisplay) { _, ready in
            syncLiveActivity()
            if ready && ProcessInfo.processInfo.arguments.contains("-ToneDemoSettings") {
                openDrawer(.settings)
            }
        }
        .onChange(of: model.state) { _, _ in syncLiveActivity() }
        .onChange(of: model.currentDevice?.name) { _, _ in syncLiveActivity() }
        .onChange(of: liveActivityEnabled) { _, _ in syncLiveActivity() }
        .onChange(of: typographyFamily) { _, _ in syncLiveActivity() }
        .onChange(of: soundStyleWeight) { _, _ in syncLiveActivity() }
    }

    private func syncLiveActivity() {
        LiveActivityManager.sync(
            enabled: liveActivityEnabled,
            isReady: isReadyForDisplay,
            soundbarName: model.currentDevice?.name ?? "Soundbar",
            state: model.state,
            typographyFamily: typographyFamily.rawValue,
            soundStyleWeight: soundStyleWeight.rawValue
        )
    }

    @ViewBuilder
    private var appBackground: some View {
        if theme.isGlass {
            GlassBackground().ignoresSafeArea()
        } else {
            colors.background.ignoresSafeArea()
        }
    }

    private var mainScrollView: some View {
        VStack(spacing: 0) {
            stickyHeader
            scrollContainer
                .clipped()
                .refreshable {
                    await refreshAsync()
                }
        }
        .task(id: isReadyForDisplay) {
            guard isReadyForDisplay else {
                headerPage = 1
                return
            }
            headerPage = 1
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled, !drawerVisible, activeDrawer == nil, !headerIsDragging, headerPage == 1 else { return }
            headerPage = 0
        }
        .task(id: "\(headerPage)-\(headerIsDragging)-\(drawerVisible)") {
            guard isReadyForDisplay, headerPage == 1, !headerIsDragging, !drawerVisible else { return }
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            guard !Task.isCancelled, !drawerVisible, activeDrawer == nil, !headerIsDragging, headerPage == 1 else { return }
            headerPage = 0
        }
    }

    private var isReadyForDisplay: Bool {
        model.connection == .ready && model.initialSyncDone
    }

    @ViewBuilder
    private var scrollContainer: some View {
        let base = ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if isReadyForDisplay {
                    soundStyleSection
                    lowerControls
                        .padding(.horizontal, 24)
                        .padding(.top, 18)
                        .padding(.bottom, 28)
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity)
                } else {
                    disconnectedView
                        .padding(.horizontal, 24)
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: isReadyForDisplay)
            .background {
                GeometryReader { geo in
                    Color.clear.preference(
                        key: ScrollOffsetKey.self,
                        value: -geo.frame(in: .named("mainScroll")).minY
                    )
                }
            }
        }
        .coordinateSpace(name: "mainScroll")

        if #available(iOS 18.0, *) {
            base.onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top
            } action: { _, newOffset in
                handleScrollOffset(newOffset)
            }
        } else {
            base.onPreferenceChange(ScrollOffsetKey.self) { offset in
                handleScrollOffset(offset)
            }
        }
    }

    private func handleScrollOffset(_ offset: CGFloat) {
        let clamped = max(0, offset)
        let shouldShow = clamped <= 10
        if shouldShow != showHeaderButtons {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                showHeaderButtons = shouldShow
            }
        }
    }

    private var stickyHeader: some View {
        header
            .padding(.top, 10)
            .padding(.bottom, 14)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .foregroundStyle(heroColors.ink)
            .background {
                if !theme.isGlass {
                    colors.background.ignoresSafeArea(edges: .top)
                }
            }
            .zIndex(1)
    }

    private var soundStyleSection: some View {
        soundStyleBlock
            .padding(.top, 12)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .foregroundStyle(heroColors.ink)
    }

    private var soundStyleBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Sound Style")
                    .font(Plex.caption())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let profile = model.state.profile,
                   let index = SoundProfile.allCases.firstIndex(of: profile) {
                    pageDots(count: SoundProfile.allCases.count, active: index, palette: heroColors)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
            ZStack(alignment: .leading) {
                if let profile = model.state.profile {
                    SoundStyleGraph(profile: profile, tint: heroColors.ink, style: waveformStyle)
                        .frame(height: 86)
                        .padding(.horizontal, 24)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    SoundStylePager(
                        profile: profile,
                        enabled: model.connection == .ready && !model.busy,
                        tint: heroColors.ink,
                        family: typographyFamily,
                        weight: soundStyleWeight,
                        reduceMotion: reduceMotion,
                        onToggleWeight: {
                            Haptics.click()
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                                soundStyleWeight = soundStyleWeight.toggled
                            }
                        }
                    ) { next in
                        Haptics.click()
                        model.setProfile(next)
                    }
                    .frame(height: 86)
                } else {
                    Text("—")
                        .font(typographyFamily.soundStyleFont(size: 82, weight: soundStyleWeight))
                        .padding(.horizontal, 24)
                }
            }
        }
    }

    private var lowerControls: some View {
        VStack(alignment: .leading, spacing: 30) {
            if let issue = model.issue {
                Text(issue).font(.custom(Plex.Face.regular.rawValue, size: 13, relativeTo: .footnote)).foregroundStyle(colors.muted)
            }
            VStack(spacing: 6) {
                autoVolumeRow
                switchRow("Surround Sound", model.state.surround.map { $0 != .off }) {
                    model.setSurround($0 ? .virtualX : .off)
                }
                switchRow("Dialogue Enhancement", switchValue(model.state.dialogueCode)) {
                    model.setDialogue(enabled: $0)
                }
            }
            if model.state.bass != nil || model.state.treble != nil {
                VStack(spacing: 24) {
                    toneRow("Bass", .bass)
                    toneRow("Treble", .treble)
                }
            }
            VStack(spacing: 6) {
                switchRow("LED Light", switchValue(model.state.ledCode)) {
                    model.setLED(enabled: $0)
                }
                Button {
                    openDrawer(.source)
                } label: {
                    HStack(spacing: 12) {
                        Text("Source")
                        Spacer(minLength: 0)
                        if let code = model.state.sourceCode {
                            Text(verbatim: SoundbarInput(rawValue: code)?.name ?? String(format: "0x%04X", Int(code)))
                                .fixedSize()
                                .foregroundStyle(colors.ink)
                        } else {
                            Text("—")
                                .fixedSize()
                                .foregroundStyle(colors.muted)
                        }
                    }
                    .font(Plex.body())
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(model.connection != .ready)
                .allowsHitTesting(!model.busy)

                HStack(spacing: 12) {
                    Text("Audio Format")
                        .foregroundStyle(colors.ink)
                    Spacer(minLength: 0)
                    if let format = model.state.audioFormatLabel {
                        Text(verbatim: format)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(colors.muted)
                    } else {
                        Text("—")
                            .fixedSize()
                            .foregroundStyle(colors.muted)
                    }
                }
                .font(Plex.body())
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityElement(children: .combine)
            }
            footer
        }
    }

    private var autoVolumeRow: some View {
        let mode = model.state.listeningMode
        return Button {
            if let mode {
                Haptics.click()
                model.setMode(mode.next)
            }
        } label: {
            HStack(spacing: 12) {
                Text("Auto Volume").multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if let mode {
                    Group {
                        switch mode {
                        case .off:
                            Circle()
                                .strokeBorder(colors.muted, lineWidth: 1.5)
                                .frame(width: 12, height: 12)
                        case .auto:
                            Circle()
                                .fill(colors.ink)
                                .frame(width: 12, height: 12)
                        case .night:
                            Image(systemName: "moon.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(colors.ink)
                        }
                    }
                    .frame(width: 16, height: 16, alignment: .center)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: mode)
                } else {
                    Text("—")
                        .fixedSize()
                        .foregroundStyle(colors.muted)
                }
            }
            .font(Plex.body())
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(mode == nil || model.connection != .ready)
        .allowsHitTesting(!model.busy)
        .accessibilityLabel(Text("Auto Volume"))
        .accessibilityValue(mode.map { Text($0.title) } ?? Text("—"))
    }

    private var disconnectedView: some View {
        let isWorking = [.starting, .scanning, .connecting, .subscribing, .reconnecting, .ready].contains(model.connection)
        let title: LocalizedStringKey = {
            if model.selection == nil && isWorking { return "No soundbar connected" }
            switch model.connection {
            case .starting, .connecting, .subscribing, .ready:
                return "Connecting"
            default:
                return model.connection.title
            }
        }()
        return VStack(spacing: 44) {
            PulsingStatusText(title: title, animate: isWorking && model.selection != nil)
                .foregroundStyle(colors.ink)
            if model.selection == nil {
                Button {
                    openDrawer(.devices)
                } label: {
                    Text("Choose a soundbar")
                        .font(Plex.subheadline(.semibold))
                        .padding(.horizontal, 22)
                        .frame(minHeight: 44)
                        .foregroundStyle(colors.background)
                        .background(colors.ink, in: Capsule())
                }
                .buttonStyle(.plain)
            } else if model.showSavedChoices && isWorking {
                VStack(spacing: 44) {
                    if !model.devices.isEmpty {
                        VStack(spacing: 20) {
                            ForEach(model.devices) { device in
                                let isCurrent = model.selection == device.id
                                let isReachable = model.reachableSavedIDs.contains(device.id)
                                Button {
                                    Haptics.selection()
                                    model.select(device)
                                } label: {
                                    HStack(spacing: 8) {
                                        if isReachable {
                                            Circle()
                                                .fill(isCurrent ? colors.background : colors.ink)
                                                .frame(width: 6, height: 6)
                                        }
                                        Text(device.name)
                                            .font(Plex.subheadline(isCurrent ? .semibold : .regular))
                                    }
                                    .padding(.horizontal, 22)
                                    .frame(minHeight: 44)
                                    .foregroundStyle(isCurrent ? colors.background : colors.ink)
                                    .background(
                                        Capsule()
                                            .fill(isCurrent ? colors.ink : colors.surface)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Button {
                        openDrawer(.devices)
                    } label: {
                        Text("Other soundbar…")
                            .font(Plex.caption(.regular))
                            .foregroundStyle(colors.muted)
                            .frame(minHeight: 36)
                    }
                    .buttonStyle(.plain)
                }
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: model.showSavedChoices)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 120)
    }

    @MainActor
    private func refreshAsync() async {
        guard model.connection == .ready, !model.busy else { return }
        model.refresh()
        while model.busy {
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
    }

    private var header: some View {
        let showMenus = isReadyForDisplay && showHeaderButtons
        let menuInteractive = showMenus && headerPage == 1 && !headerIsDragging
        return PagedHeaderTrack(page: $headerPage, isDragging: $headerIsDragging, reduceMotion: reduceMotion) {
            // Left page (0): pure tone. wordmark
            HStack(alignment: .center) {
                wordmark
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } right: {
            // Right page (1): tone. + soundbar name + burger menu
            HStack(alignment: .center, spacing: 10) {
                wordmark
                Spacer(minLength: 8)
                HStack(spacing: 8) {
                    deviceButton
                    Button {
                        openDrawer(.settings)
                    } label: {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(heroColors.ink)
                            .frame(width: 36, height: 36)
                            .background(heroColors.surface, in: Circle())
                            .frame(height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Settings")
                }
                .opacity(showMenus ? 1 : 0)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: showMenus)
                .allowsHitTesting(menuInteractive)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 48)
    }

    private var wordmark: some View {
        Button {
            Haptics.styleSwitch()
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                typographyFamily = typographyFamily.next
            }
        } label: {
            Text("tone.")
                .font(typographyFamily.wordmarkFont(size: wordmarkSize))
                .allowsTightening(false)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(heroColors.wordmark)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!headerIsDragging)
        .accessibilityAddTraits(.isHeader)
        .accessibilityHint("Plays a 440 Hz reference tone and switches typography family")
    }

    private var deviceButton: some View {
        Button {
            openDrawer(.devices)
        } label: {
            Group {
                if let device = model.currentDevice {
                    Text(device.name)
                        .lineLimit(1)
                } else {
                    Text("Soundbar")
                }
            }
            .font(Plex.caption(.regular))
            .foregroundStyle(heroColors.ink)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(heroColors.surface, in: Capsule())
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens soundbar selection")
    }

    private var dottedSeparator: some View {
        Color.clear
            .frame(height: 2)
            .accessibilityHidden(true)
    }

    private func pageDots(count: Int, active: Int, palette: ThemeTokens) -> some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill(index == active ? palette.ink : palette.line)
                    .frame(width: 5, height: 5)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: active)
        .accessibilityHidden(true)
    }

    private func toneRow(_ title: LocalizedStringKey, _ query: PhilipsProtocol.ToneQuery) -> some View {
        let level = model.displayedLevel(for: query)
        return ToneSlider(title: title, level: level, busy: model.busy,
                          ink: colors.ink, muted: colors.muted,
                          isGlass: theme.isGlass) {
            model.setTone(query, level: $0)
        }
        .disabled(model.connection != .ready || level == nil)
        .allowsHitTesting(!model.busy)
    }

    private func switchValue(_ code: UInt16?) -> Bool? {
        switch code {
        case 1: false
        case 2: true
        default: nil
        }
    }

    private func switchRow(_ title: LocalizedStringKey, _ enabled: Bool?,
                           change: @escaping (Bool) -> Void) -> some View {
        Button {
            if let enabled {
                Haptics.click()
                change(!enabled)
            }
        } label: {
            HStack(spacing: 12) {
                Text(title).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if let enabled {
                    Circle()
                        .fill(enabled ? colors.ink : Color.clear)
                        .overlay(
                            Circle()
                                .strokeBorder(enabled ? colors.ink : colors.muted, lineWidth: 1.5)
                        )
                        .frame(width: 12, height: 12)
                        .frame(width: 16, height: 16, alignment: .center)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: enabled)
                } else {
                    Text("—")
                        .fixedSize()
                        .foregroundStyle(colors.muted)
                }
            }
            .font(Plex.body())
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(enabled == nil || model.connection != .ready)
        .allowsHitTesting(!model.busy)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(enabled.map { $0 ? "On" : "Off" } ?? "—"))
    }

    // MARK: - Right-Side Slide-In Drawer

    private func openDrawer(_ drawer: Drawer) {
        if drawer == .devices { model.scanNearby(true) }
        activeDrawer = drawer
        drawerVisible = true
    }

    private func closeDrawer() {
        renameFocused = false
        model.scanNearby(false)
        drawerVisible = false
        let delay: Double = reduceMotion ? 0 : 0.34
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard !drawerVisible else { return }
            activeDrawer = nil
            editing = nil
        }
    }

    private func drawerTitle(_ drawer: Drawer) -> LocalizedStringKey {
        if drawer == .devices && editing != nil { return "Rename" }
        switch drawer {
        case .devices: return "Soundbars"
        case .settings: return "Settings"
        case .source: return "Source"
        }
    }

    private var drawerContent: some View {
        ZStack {
            if theme.isGlass {
                GlassBackground()
                    .overlay(Color.black.opacity(0.22))
                    .ignoresSafeArea()
            } else {
                colors.background
                    .ignoresSafeArea()
            }
            if let drawer = activeDrawer {
                drawerPanel(drawer)
            }
        }
        .font(Plex.body())
        .allowsTightening(false)
        .foregroundStyle(colors.ink)
        .preferredColorScheme(theme.preferredColorScheme)
    }

    private func drawerPanel(_ drawer: Drawer) -> some View {
        let isRenamePage = drawer == .devices && editing != nil
        let isDarkSurface = !theme.isGlass && (theme == .carbon || (theme == .system && colorScheme == .dark))
        return ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                HStack(alignment: .center) {
                    Text(drawerTitle(drawer))
                        .font(.custom(Plex.Face.medium.rawValue, size: 34, relativeTo: .largeTitle))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        if isRenamePage {
                            renameFocused = false
                            withAnimation(reduceMotion ? nil : .timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.34)) {
                                editing = nil
                            }
                        } else {
                            closeDrawer()
                        }
                    } label: {
                        Image(systemName: isRenamePage ? "arrow.left" : "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color(white: 0.08))
                            .frame(width: 44, height: 44)
                            .background(isDarkSurface ? colors.ink : Color.white, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isRenamePage ? "Back" : "Done")
                }

                switch drawer {
                case .devices:
                    if let device = editing {
                        renamePage(for: device)
                    } else {
                        quickDeviceList
                    }
                case .source:
                    sourceDrawerList
                case .settings:
                    settings
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 36)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { drag in
                    if drag.translation.width > 60 && abs(drag.translation.width) > abs(drag.translation.height) {
                        if isRenamePage {
                            renameFocused = false
                            withAnimation(reduceMotion ? nil : .timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.34)) {
                                editing = nil
                            }
                        } else {
                            closeDrawer()
                        }
                    }
                }
        )
    }

    private var sourceDrawerList: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(SoundbarInput.allCases, id: \.rawValue) { input in
                let selected = input.rawValue == model.state.sourceCode
                Button {
                    Haptics.impact(.light)
                    closeDrawer()
                    model.selectInput(input)
                } label: {
                    HStack(spacing: 12) {
                        Text(verbatim: input.name)
                            .foregroundStyle(selected ? colors.ink : colors.muted)
                        Spacer(minLength: 0)
                        if selected {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(colors.ink)
                        }
                    }
                    .font(Plex.body())
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private var quickDeviceList: some View {
        VStack(alignment: .leading, spacing: 28) {
            if !model.devices.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader("SAVED")
                    ForEach(model.devices) { device in
                        deviceRow(device, dismissOnSelect: true, allowRename: true)
                    }
                }
            }
            let nearby = model.nearby.filter { candidate in
                !model.devices.contains { $0.id == candidate.id }
            }
            if !nearby.isEmpty || model.devices.isEmpty {
                if !model.devices.isEmpty { dottedSeparator }
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader("NEARBY")
                    if nearby.isEmpty {
                        Text(model.connection == .bluetoothOff || model.connection == .unauthorized
                             || model.connection == .unsupported ? model.connection.title : "Searching for nearby soundbars…")
                            .font(Plex.subheadline()).foregroundStyle(colors.muted)
                    }
                    ForEach(nearby) { deviceRow($0, dismissOnSelect: true) }
                }
            }
        }
    }

    private func renamePage(for device: SoundbarDevice) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(device.name + " · " + device.shortID)
                .font(Plex.caption())
                .foregroundStyle(colors.muted)

            TextField("Soundbar name", text: $draft)
                .textFieldStyle(.plain)
                .font(Plex.body())
                .focused($renameFocused)
                .submitLabel(.done)
                .onSubmit {
                    model.rename(device.id, to: draft)
                    renameFocused = false
                    withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.9)) {
                        editing = nil
                    }
                }
                .padding(.horizontal, 20)
                .frame(minHeight: 52)
                .background(colors.surface, in: Capsule())

            HStack(spacing: 10) {
                Spacer()
                Button {
                    renameFocused = false
                    withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.9)) {
                        editing = nil
                    }
                } label: {
                    Text("Cancel")
                        .font(Plex.subheadline(.medium))
                        .frame(minWidth: 96, minHeight: 44)
                        .foregroundStyle(colors.ink)
                        .background(colors.surface, in: Capsule())
                }
                .buttonStyle(.plain)
                Button {
                    model.rename(device.id, to: draft)
                    renameFocused = false
                    withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.9)) {
                        editing = nil
                    }
                } label: {
                    Text("Save")
                        .font(Plex.subheadline(.semibold))
                        .frame(minWidth: 96, minHeight: 44)
                        .foregroundStyle(colors.background)
                        .background(colors.ink, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .onAppear {
            renameFocused = true
        }
    }

    private var signatureText: String {
        if model.state.listeningMode == .night {
            return "quiet hours."
        }
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11: return "good morning."
        case 11..<18: return "made for listening."
        case 18..<22: return "good evening."
        default: return "late night listening."
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            PluckableString(
                tint: signatureLit ? colors.ink : colors.muted.opacity(0.5),
                onPluck: triggerSignatureTone
            )
            .frame(width: 140, height: 28)

            Button {
                triggerSignatureTone()
            } label: {
                Text(verbatim: signatureText)
                    .font(Plex.caption())
                    .foregroundStyle(signatureLit ? colors.ink : colors.muted.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(signatureText))
            .accessibilityHint("Plays a 440 Hz reference tone")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }

    private func triggerSignatureTone() {
        Haptics.referenceTone()
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
            signatureLit = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) {
                signatureLit = false
            }
        }
    }

    private func timeBinding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                let cal = Calendar.current
                let h = max(0, min(23, minutes.wrappedValue / 60))
                let m = max(0, min(59, minutes.wrappedValue % 60))
                return cal.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes.wrappedValue = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
                model.applyNightScheduleIfNeeded(force: true)
            }
        )
    }

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(Plex.caption())
            .foregroundStyle(colors.muted)
    }

    private func deviceRow(_ device: SoundbarDevice, dismissOnSelect: Bool = true, allowRename: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center, spacing: 8) {
                Button {
                    Haptics.selection()
                    model.select(device)
                    if dismissOnSelect { closeDrawer() }
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        Text(device.name)
                            .font(Plex.body())
                        Spacer(minLength: 0)
                        if model.selection == device.id {
                            Circle()
                                .fill(colors.ink)
                                .frame(width: 12, height: 12)
                                .frame(width: 16, height: 16, alignment: .center)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.selection == device.id ? .isSelected : [])

                if allowRename {
                    Button {
                        Haptics.selection()
                        draft = device.alias ?? ""
                        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.88)) {
                            editing = device
                        }
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(colors.muted)
                            .frame(width: 44, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Rename \(device.name)"))
                }
            }

            Button {
                Haptics.selection()
                model.select(device)
                if dismissOnSelect { closeDrawer() }
            } label: {
                Text(device.shortID)
                    .font(Plex.caption())
                    .foregroundStyle(colors.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 32) {
            VStack(alignment: .leading, spacing: 14) {
                sectionHeader("APPEARANCE")
                WrappingFlowLayout(horizontalSpacing: 10, verticalSpacing: 10) {
                    ForEach(Theme.allCases, id: \.rawValue) { option in
                        let isSelected = theme == option
                        Button {
                            Haptics.selection()
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                                theme = option
                            }
                        } label: {
                            Text(option.title)
                                .font(Plex.subheadline(isSelected ? .semibold : .regular))
                                .padding(.horizontal, 18)
                                .frame(minHeight: 40)
                                .foregroundStyle(isSelected ? colors.background : colors.ink)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? colors.ink : colors.surface)
                                )
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
            }

            dottedSeparator

            VStack(alignment: .leading, spacing: 14) {
                sectionHeader("WAVEFORM")
                WrappingFlowLayout(horizontalSpacing: 10, verticalSpacing: 10) {
                    ForEach(WaveformStyle.allCases, id: \.rawValue) { option in
                        let isSelected = waveformStyle == option
                        Button {
                            Haptics.selection()
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                                waveformStyle = option
                            }
                        } label: {
                            Text(option.title)
                                .font(Plex.subheadline(isSelected ? .semibold : .regular))
                                .padding(.horizontal, 18)
                                .frame(minHeight: 40)
                                .foregroundStyle(isSelected ? colors.background : colors.ink)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? colors.ink : colors.surface)
                                )
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
            }

            dottedSeparator

            VStack(alignment: .leading, spacing: 14) {
                sectionHeader("SOUND STYLE")
                WrappingFlowLayout(horizontalSpacing: 10, verticalSpacing: 10) {
                    ForEach(SoundStyleWeight.allCases, id: \.rawValue) { option in
                        let isSelected = soundStyleWeight == option
                        Button {
                            Haptics.selection()
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                                soundStyleWeight = option
                            }
                        } label: {
                            Text(option.title)
                                .font(Plex.subheadline(isSelected ? .semibold : .regular))
                                .padding(.horizontal, 18)
                                .frame(minHeight: 40)
                                .foregroundStyle(isSelected ? colors.background : colors.ink)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? colors.ink : colors.surface)
                                )
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
            }

            dottedSeparator

            VStack(alignment: .leading, spacing: 14) {
                sectionHeader("NIGHTMODE SCHEDULE")
                Toggle("Automatic Nightmode", isOn: $nightScheduleEnabled)
                    .font(Plex.body())
                    .toggleStyle(ToneSwitch(ink: colors.ink, surface: colors.background))
                    .onChange(of: nightScheduleEnabled) { _, enabled in
                        if enabled { model.applyNightScheduleIfNeeded(force: true) }
                    }
                if nightScheduleEnabled {
                    HStack {
                        Text("From")
                            .font(Plex.body())
                        Spacer()
                        DatePicker(
                            "From",
                            selection: timeBinding($nightScheduleStart),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                    }
                    .frame(minHeight: 44)

                    HStack {
                        Text("Until")
                            .font(Plex.body())
                        Spacer()
                        DatePicker(
                            "Until",
                            selection: timeBinding($nightScheduleEnd),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                    }
                    .frame(minHeight: 44)

                    Text("Automatically switches Auto Volume to Nightmode when connecting during this window.")
                        .font(Plex.caption())
                        .foregroundStyle(colors.muted)
                }
            }

            dottedSeparator

            VStack(alignment: .leading, spacing: 14) {
                sectionHeader("LIVE ACTIVITY")
                Toggle("Lock Screen & Dynamic Island", isOn: $liveActivityEnabled)
                    .font(Plex.body())
                    .toggleStyle(ToneSwitch(ink: colors.ink, surface: colors.background))
                Text("Shows your connected soundbar, Sound Style, and Nightmode on the Lock Screen for quick access.")
                    .font(Plex.caption())
                    .foregroundStyle(colors.muted)
            }

            dottedSeparator

            VStack(alignment: .leading, spacing: 14) {
                sectionHeader("DIAGNOSTICS")
                Toggle("Show touches", isOn: $showTouches)
                    .font(Plex.body())
                    .toggleStyle(ToneSwitch(ink: colors.ink, surface: colors.background))
                Toggle("Bluetooth packet log", isOn: $model.debugEnabled)
                    .font(Plex.body())
                    .toggleStyle(ToneSwitch(ink: colors.ink, surface: colors.background))
                if model.debugEnabled {
                    Button("Query source and LED") { model.querySourceAndLight() }
                        .disabled(model.connection != .ready || model.busy)
                    if let source = model.state.sourceCode {
                        Text(verbatim: String(format: "Source · %04X", Int(source)))
                    }
                    if let led = model.state.ledCode {
                        Text(verbatim: String(format: "LED · %04X", Int(led)))
                    }
                    if let profile = model.state.profileCode {
                        Text(verbatim: String(format: "EQ · %04X", Int(profile)))
                            .font(Plex.caption())
                    }
                    if let code = model.state.dialogueCode {
                        Text("Dialogue control value: \(String(format: "%04X", Int(code)))")
                            .font(Plex.caption())
                    }
                    if let codec = model.state.audioCodec {
                        Text(verbatim: String(format: "Audio · %04X / %04X",
                                              Int(codec.rawValue), Int(model.state.audioChannels ?? 0)))
                            .font(Plex.caption())
                    }
                    if let issue = model.issue { Text(issue) }
                    if !model.trace.isEmpty {
                        Button {
                            exportLog = PacketLogFile(model.packetLog)
                        } label: {
                            Label("Export Bluetooth log", systemImage: "square.and.arrow.up")
                                .font(Plex.subheadline(.medium))
                                .padding(.horizontal, 16)
                                .frame(minHeight: 40)
                                .background(colors.surface, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .fileExporter(isPresented: Binding(
                            get: { exportLog != nil },
                            set: { if !$0 { exportLog = nil } }
                        ), document: exportLog, contentType: .plainText, defaultFilename: "Tone-BLE") { result in
                            if case .failure = result { exportFailed = true }
                        }
                        .alert("Export failed", isPresented: $exportFailed) {
                            Button("OK", role: .cancel) {}
                        }
                    }
                    if model.trace.isEmpty {
                        Text("No packets captured yet.").foregroundStyle(colors.muted)
                    }
                    ForEach(Array(model.trace.enumerated()).reversed(), id: \.offset) { entry in
                        Text(entry.element).font(Plex.caption()).textSelection(.enabled)
                    }
                }
            }
        }
    }
}

#if canImport(UIKit)
private final class HeaderScrollView: UIScrollView {
    var leftView: UIView?
    var rightView: UIView?
    var currentPage: Int = 1
    private var laidOutWidth: CGFloat = 0
    private var displayLink: CADisplayLink?
    private var animStartTime: CFTimeInterval = 0
    private var animDuration: CFTimeInterval = 0.75
    private var animStartX: CGFloat = 0
    private var animTargetX: CGFloat = 0

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        guard w > 0, h > 0 else { return }
        if abs(laidOutWidth - w) > 0.5 {
            laidOutWidth = w
            leftView?.frame = CGRect(x: 0, y: 0, width: w, height: h)
            rightView?.frame = CGRect(x: w, y: 0, width: w, height: h)
            contentSize = CGSize(width: w * 2, height: h)
            setContentOffset(CGPoint(x: CGFloat(currentPage) * w, y: 0), animated: false)
        }
    }

    override func touchesShouldCancel(in view: UIView) -> Bool {
        true
    }

    func animateToPage(_ page: Int, duration: CFTimeInterval = 0.75) {
        stopSlideAnimation()
        let w = bounds.width
        guard w > 0 else { return }
        currentPage = page
        animStartX = contentOffset.x
        animTargetX = CGFloat(page) * w
        guard abs(animTargetX - animStartX) > 0.5 else { return }
        animDuration = duration
        animStartTime = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(stepSlideAnimation))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stopSlideAnimation() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func stepSlideAnimation() {
        let elapsed = CACurrentMediaTime() - animStartTime
        let t = min(1.0, max(0.0, elapsed / animDuration))
        // Smooth cubic ease-in-out
        let eased = t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
        let x = animStartX + (animTargetX - animStartX) * CGFloat(eased)
        contentOffset = CGPoint(x: x, y: 0)
        if t >= 1.0 {
            stopSlideAnimation()
            Haptics.click()
        }
    }

    deinit {
        displayLink?.invalidate()
    }
}

private struct PagedHeaderTrack<Left: View, Right: View>: UIViewRepresentable {
    @Binding var page: Int
    @Binding var isDragging: Bool
    let reduceMotion: Bool
    let left: Left
    let right: Right

    init(page: Binding<Int>, isDragging: Binding<Bool>, reduceMotion: Bool,
         @ViewBuilder left: () -> Left,
         @ViewBuilder right: () -> Right) {
        _page = page
        _isDragging = isDragging
        self.reduceMotion = reduceMotion
        self.left = left()
        self.right = right()
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        var parent: PagedHeaderTrack
        var leftHost: UIHostingController<Left>!
        var rightHost: UIHostingController<Right>!
        var lastPage: Int

        init(_ parent: PagedHeaderTrack) {
            self.parent = parent
            self.lastPage = parent.page
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            (scrollView as? HeaderScrollView)?.stopSlideAnimation()
            if !parent.isDragging {
                DispatchQueue.main.async { self.parent.isDragging = true }
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            syncPage(scrollView)
            DispatchQueue.main.async { self.parent.isDragging = false }
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if !decelerate {
                syncPage(scrollView)
                DispatchQueue.main.async { self.parent.isDragging = false }
            }
        }

        private func syncPage(_ scrollView: UIScrollView) {
            let width = scrollView.bounds.width
            guard width > 0 else { return }
            let current = max(0, min(1, Int(round(scrollView.contentOffset.x / width))))
            if let sv = scrollView as? HeaderScrollView {
                sv.currentPage = current
            }
            if current != lastPage {
                lastPage = current
                Haptics.click()
                parent.page = current
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> HeaderScrollView {
        let scrollView = HeaderScrollView()
        scrollView.isPagingEnabled = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = true
        scrollView.alwaysBounceVertical = false
        scrollView.delaysContentTouches = false
        scrollView.canCancelContentTouches = true
        scrollView.backgroundColor = .clear
        scrollView.currentPage = page
        scrollView.delegate = context.coordinator

        let leftHost = UIHostingController(rootView: left)
        leftHost.view.backgroundColor = .clear
        let rightHost = UIHostingController(rootView: right)
        rightHost.view.backgroundColor = .clear

        scrollView.leftView = leftHost.view
        scrollView.rightView = rightHost.view
        scrollView.addSubview(leftHost.view)
        scrollView.addSubview(rightHost.view)
        context.coordinator.leftHost = leftHost
        context.coordinator.rightHost = rightHost
        return scrollView
    }

    func updateUIView(_ scrollView: HeaderScrollView, context: Context) {
        let coord = context.coordinator
        coord.parent = self
        coord.leftHost.rootView = left
        coord.rightHost.rootView = right

        if coord.lastPage != page {
            coord.lastPage = page
            scrollView.currentPage = page
            if scrollView.bounds.width > 0 {
                scrollView.animateToPage(page, duration: 0.75)
            }
        }
    }
}
#else
private struct PagedHeaderTrack<Left: View, Right: View>: View {
    @Binding var page: Int
    @Binding var isDragging: Bool
    let reduceMotion: Bool
    let left: Left
    let right: Right

    init(page: Binding<Int>, isDragging: Binding<Bool>, reduceMotion: Bool,
         @ViewBuilder left: () -> Left,
         @ViewBuilder right: () -> Right) {
        _page = page
        _isDragging = isDragging
        self.reduceMotion = reduceMotion
        self.left = left()
        self.right = right()
    }

    var body: some View {
        if page == 0 { left } else { right }
    }
}
#endif

#if canImport(UIKit)
private final class MultiPageScrollView: UIScrollView {
    var pageViews: [UIView] = []
    var currentPage: Int = 0
    private var laidOutWidth: CGFloat = 0
    private var displayLink: CADisplayLink?
    private var animStartTime: CFTimeInterval = 0
    private var animDuration: CFTimeInterval = 0.45
    private var animStartX: CGFloat = 0
    private var animTargetX: CGFloat = 0

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        guard w > 0, h > 0, !pageViews.isEmpty else { return }
        if abs(laidOutWidth - w) > 0.5 {
            laidOutWidth = w
            for (idx, view) in pageViews.enumerated() {
                view.frame = CGRect(x: CGFloat(idx) * w, y: 0, width: w, height: h)
            }
            contentSize = CGSize(width: w * CGFloat(pageViews.count), height: h)
            setContentOffset(CGPoint(x: CGFloat(currentPage) * w, y: 0), animated: false)
        }
    }

    override func touchesShouldCancel(in view: UIView) -> Bool {
        true
    }

    private var animCompletion: (() -> Void)?

    func animateToPage(_ page: Int, duration: CFTimeInterval = 0.45, completion: (() -> Void)? = nil) {
        stopSlideAnimation()
        let w = bounds.width
        guard w > 0 else { return }
        currentPage = page
        animStartX = contentOffset.x
        animTargetX = CGFloat(page) * w
        guard abs(animTargetX - animStartX) > 0.5 else {
            completion?()
            return
        }
        animDuration = duration
        animStartTime = CACurrentMediaTime()
        animCompletion = completion
        let link = CADisplayLink(target: self, selector: #selector(stepSlideAnimation))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stopSlideAnimation() {
        displayLink?.invalidate()
        displayLink = nil
        animCompletion = nil
    }

    @objc private func stepSlideAnimation() {
        let elapsed = CACurrentMediaTime() - animStartTime
        let t = min(1.0, max(0.0, elapsed / animDuration))
        let eased = t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
        let x = animStartX + (animTargetX - animStartX) * CGFloat(eased)
        contentOffset = CGPoint(x: x, y: 0)
        if t >= 1.0 {
            let done = animCompletion
            stopSlideAnimation()
            done?()
        }
    }

    deinit {
        displayLink?.invalidate()
    }
}

private enum SoundStyleWeight: String, CaseIterable {
    case light, bold

    var title: LocalizedStringKey {
        switch self {
        case .light: "Light"
        case .bold: "Bold"
        }
    }

    var toggled: Self {
        self == .light ? .bold : .light
    }
}

private enum TypographyFamily: String, CaseIterable {
    case rajdhani, mono, rounded, inriaSerif

    func wordmarkFont(size: CGFloat) -> Font {
        switch self {
        case .mono:
            .custom(Plex.Face.bold.rawValue, size: size * 0.92)
        case .rounded:
            .system(size: size, weight: .bold, design: .rounded)
        case .inriaSerif:
            .custom("InriaSerif-Bold", size: size * 1.04)
        case .rajdhani:
            .custom("Rajdhani-Bold", size: size * 1.08)
        }
    }

    func soundStyleFont(size: CGFloat, weight: SoundStyleWeight) -> Font {
        switch (self, weight) {
        case (.mono, .light):
            Plex.display(size)
        case (.mono, .bold):
            .custom(Plex.Face.bold.rawValue, fixedSize: size)
        case (.rounded, .light):
            .system(size: size, weight: .thin, design: .rounded)
        case (.rounded, .bold):
            .system(size: size, weight: .bold, design: .rounded)
        case (.inriaSerif, .light):
            .custom("InriaSerif-Light", fixedSize: size * 1.04)
        case (.inriaSerif, .bold):
            .custom("InriaSerif-Bold", fixedSize: size * 1.04)
        case (.rajdhani, .light):
            .custom("Rajdhani-Light", fixedSize: size * 1.08)
        case (.rajdhani, .bold):
            .custom("Rajdhani-Bold", fixedSize: size * 1.08)
        }
    }

    var next: Self {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 0
        return all[(idx + 1) % all.count]
    }
}

private struct SoundStylePageLabel: View {
    let profile: SoundProfile
    let tint: Color
    let family: TypographyFamily
    let weight: SoundStyleWeight

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach([82, 78, 74, 70, 66, 62, 58, 54, 50, 46, 42, 38, 34, 30], id: \.self) { size in
                ZStack(alignment: .leading) {
                    ForEach(SoundProfile.allCases, id: \.self) { item in
                        Text(item.label)
                            .hidden()
                            .accessibilityHidden(true)
                    }
                    Text(profile.label)
                }
                .font(family.soundStyleFont(size: CGFloat(size), weight: weight))
                .allowsTightening(false)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: true)
            }
        }
        .foregroundStyle(tint)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.leading, 20)
        .padding(.trailing, 24)
    }
}

private struct SoundStylePager: UIViewRepresentable {
    let profile: SoundProfile
    let enabled: Bool
    let tint: Color
    let family: TypographyFamily
    let weight: SoundStyleWeight
    let reduceMotion: Bool
    let onToggleWeight: () -> Void
    let choose: (SoundProfile) -> Void

    private static let profiles = SoundProfile.allCases
    // Infinite wrap-around pages: [lastClone, p0, p1, p2, p3, firstClone]
    private static var loopProfiles: [SoundProfile] {
        [profiles.last!] + profiles + [profiles.first!]
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        var parent: SoundStylePager
        var hosts: [UIHostingController<SoundStylePageLabel>] = []
        var lastRealIndex: Int

        init(_ parent: SoundStylePager) {
            self.parent = parent
            self.lastRealIndex = Self.realIndex(of: parent.profile)
        }

        static func realIndex(of profile: SoundProfile) -> Int {
            SoundStylePager.profiles.firstIndex(of: profile) ?? 0
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            (scrollView as? MultiPageScrollView)?.stopSlideAnimation()
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            syncPage(scrollView)
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if !decelerate { syncPage(scrollView) }
        }

        private func syncPage(_ scrollView: UIScrollView) {
            let width = scrollView.bounds.width
            guard width > 0 else { return }
            let count = SoundStylePager.profiles.count
            let rawPage = max(0, min(count + 1, Int(round(scrollView.contentOffset.x / width))))
            let realIndex: Int
            let wrappedPage: Int
            if rawPage == 0 {
                realIndex = count - 1
                wrappedPage = count
            } else if rawPage == count + 1 {
                realIndex = 0
                wrappedPage = 1
            } else {
                realIndex = rawPage - 1
                wrappedPage = rawPage
            }
            if wrappedPage != rawPage {
                scrollView.setContentOffset(CGPoint(x: CGFloat(wrappedPage) * width, y: 0), animated: false)
            }
            if let sv = scrollView as? MultiPageScrollView {
                sv.currentPage = wrappedPage
            }
            if realIndex != lastRealIndex {
                lastRealIndex = realIndex
                parent.choose(SoundStylePager.profiles[realIndex])
            }
        }

        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard parent.enabled, let sv = recognizer.view as? MultiPageScrollView else { return }
            let count = SoundStylePager.profiles.count
            let nextRealIndex = (lastRealIndex + 1) % count
            let animateTargetPage = lastRealIndex + 2 // moves smoothly forward, even from last -> clone of first
            let settledPage = nextRealIndex + 1
            lastRealIndex = nextRealIndex
            if parent.reduceMotion {
                sv.currentPage = settledPage
                sv.setContentOffset(CGPoint(x: CGFloat(settledPage) * sv.bounds.width, y: 0), animated: false)
            } else {
                sv.animateToPage(animateTargetPage, duration: 0.42) {
                    if animateTargetPage != settledPage {
                        sv.currentPage = settledPage
                        sv.setContentOffset(CGPoint(x: CGFloat(settledPage) * sv.bounds.width, y: 0), animated: false)
                    }
                }
            }
            parent.choose(SoundStylePager.profiles[nextRealIndex])
        }

        @objc func handleLongPress(_ recognizer: UILongPressGestureRecognizer) {
            guard recognizer.state == .began else { return }
            parent.onToggleWeight()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MultiPageScrollView {
        let scrollView = MultiPageScrollView()
        scrollView.isPagingEnabled = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = true
        scrollView.alwaysBounceVertical = false
        scrollView.isDirectionalLockEnabled = true
        scrollView.delaysContentTouches = false
        scrollView.canCancelContentTouches = true
        scrollView.backgroundColor = .clear
        scrollView.currentPage = Coordinator.realIndex(of: profile) + 1
        scrollView.delegate = context.coordinator

        let longPress = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleLongPress(_:)))
        longPress.minimumPressDuration = 0.45
        scrollView.addGestureRecognizer(longPress)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.require(toFail: longPress)
        scrollView.addGestureRecognizer(tap)

        var views: [UIView] = []
        for item in Self.loopProfiles {
            let host = UIHostingController(rootView: SoundStylePageLabel(profile: item, tint: tint, family: family, weight: weight))
            host.view.backgroundColor = .clear
            scrollView.addSubview(host.view)
            context.coordinator.hosts.append(host)
            views.append(host.view)
        }
        scrollView.pageViews = views
        return scrollView
    }

    func updateUIView(_ scrollView: MultiPageScrollView, context: Context) {
        let coord = context.coordinator
        coord.parent = self
        scrollView.isScrollEnabled = enabled
        for (idx, item) in Self.loopProfiles.enumerated() where idx < coord.hosts.count {
            coord.hosts[idx].rootView = SoundStylePageLabel(profile: item, tint: tint, family: family, weight: weight)
        }
        let targetRealIndex = Coordinator.realIndex(of: profile)
        // Wait until any in-flight BLE write finishes so the pager never snaps back to the old profile.
        if enabled, coord.lastRealIndex != targetRealIndex {
            coord.lastRealIndex = targetRealIndex
            let targetPage = targetRealIndex + 1
            scrollView.currentPage = targetPage
            if scrollView.bounds.width > 0 {
                if reduceMotion {
                    scrollView.setContentOffset(CGPoint(x: CGFloat(targetPage) * scrollView.bounds.width, y: 0), animated: false)
                } else {
                    scrollView.animateToPage(targetPage, duration: 0.42)
                }
            }
        }
    }
}
#else
private struct SoundStylePager: View {
    let profile: SoundProfile
    let enabled: Bool
    let tint: Color
    let family: TypographyFamily
    let weight: SoundStyleWeight
    let reduceMotion: Bool
    let onToggleWeight: () -> Void
    let choose: (SoundProfile) -> Void

    var body: some View {
        ModeCarousel(title: "Sound Style", mode: profile, choose: choose)
            .padding(.horizontal, 24)
            .disabled(!enabled)
    }
}
#endif

private struct PluckableString: View {
    let tint: Color
    let onPluck: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pluckedAt: Date?
    @State private var vibrating = false
    @State private var pullOffset: CGFloat = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !vibrating || reduceMotion)) { timeline in
            let bend: CGFloat = {
                if pullOffset != 0 { return pullOffset }
                guard vibrating, !reduceMotion, let start = pluckedAt else { return 0 }
                let t = timeline.date.timeIntervalSince(start)
                if t > 0.95 { return 0 }
                return 14.0 * exp(-t * 5.8) * sin(t * 38.0)
            }()

            Canvas { context, size in
                var path = Path()
                let midY = size.height / 2
                path.move(to: CGPoint(x: 0, y: midY))
                path.addQuadCurve(
                    to: CGPoint(x: size.width, y: midY),
                    control: CGPoint(x: size.width / 2, y: midY + bend)
                )
                context.stroke(
                    path,
                    with: .color(tint),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                )
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            pluck()
        }
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { drag in
                    pullOffset = max(-16, min(16, drag.translation.height * 0.7))
                }
                .onEnded { _ in
                    pullOffset = 0
                    pluck()
                }
        )
        .accessibilityLabel("Sound string")
        .accessibilityHint("Plucks the string and plays a 440 Hz reference tone")
    }

    private func pluck() {
        onPluck()
        guard !reduceMotion else { return }
        pluckedAt = Date()
        vibrating = true
        let stamp = pluckedAt
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if pluckedAt == stamp { vibrating = false }
        }
    }
}

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct PulsingStatusText: View {
    let title: LocalizedStringKey
    let animate: Bool

    var body: some View {
        if animate {
            Text(title)
                .font(Plex.display(38))
                .multilineTextAlignment(.center)
                .phaseAnimator([false, true]) { content, bright in
                    content.opacity(bright ? 1.0 : 0.35)
                } animation: { _ in
                    .easeInOut(duration: 0.85)
                }
        } else {
            Text(title)
                .font(Plex.display(38))
                .multilineTextAlignment(.center)
                .opacity(0.72)
        }
    }
}

private enum WaveformStyle: String, CaseIterable {
    case dots, line

    var title: LocalizedStringKey {
        switch self {
        case .dots: "Dots"
        case .line: "Line"
        }
    }
}

private struct SoundStyleGraph: View {
    let profile: SoundProfile
    let tint: Color
    let style: WaveformStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var curve: EQCurve {
        switch profile {
        case .music:
            EQCurve(p0: 0.58, p1: 0.72, p2: 0.48, p3: 0.52, p4: 0.68, p5: 0.62)
        case .voice:
            EQCurve(p0: 0.25, p1: 0.34, p2: 0.68, p3: 0.84, p4: 0.56, p5: 0.28)
        case .movie:
            EQCurve(p0: 0.82, p1: 0.78, p2: 0.42, p3: 0.58, p4: 0.74, p5: 0.76)
        case .stadium:
            EQCurve(p0: 0.44, p1: 0.66, p2: 0.78, p3: 0.64, p4: 0.80, p5: 0.70)
        }
    }

    var body: some View {
        Group {
            switch style {
            case .dots:
                EQDotMatrixView(curve: curve, tint: tint)
            case .line:
                ZStack {
                    EQCurveFillShape(curve: curve)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.13), tint.opacity(0.0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    EQCurveStrokeShape(curve: curve)
                        .stroke(tint.opacity(0.22), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: profile)
    }
}

private struct EQCurve: Equatable {
    var p0, p1, p2, p3, p4, p5: CGFloat
    var points: [CGFloat] { [p0, p1, p2, p3, p4, p5] }

    func value(at u: CGFloat) -> CGFloat {
        let clamped = min(1, max(0, u))
        let pts = points
        let scaled = clamped * CGFloat(pts.count - 1)
        let idx = min(pts.count - 2, Int(floor(scaled)))
        let t = scaled - CGFloat(idx)
        let s = t * t * (3.0 - 2.0 * t)
        return pts[idx] * (1.0 - s) + pts[idx + 1] * s
    }
}

private struct EQCurveAnimatableData: VectorArithmetic {
    var p0, p1, p2, p3, p4, p5: Double

    static var zero: Self { Self(p0: 0, p1: 0, p2: 0, p3: 0, p4: 0, p5: 0) }

    static func + (lhs: Self, rhs: Self) -> Self {
        Self(p0: lhs.p0 + rhs.p0, p1: lhs.p1 + rhs.p1, p2: lhs.p2 + rhs.p2,
             p3: lhs.p3 + rhs.p3, p4: lhs.p4 + rhs.p4, p5: lhs.p5 + rhs.p5)
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        Self(p0: lhs.p0 - rhs.p0, p1: lhs.p1 - rhs.p1, p2: lhs.p2 - rhs.p2,
             p3: lhs.p3 - rhs.p3, p4: lhs.p4 - rhs.p4, p5: lhs.p5 - rhs.p5)
    }

    mutating func scale(by rhs: Double) {
        p0 *= rhs; p1 *= rhs; p2 *= rhs; p3 *= rhs; p4 *= rhs; p5 *= rhs
    }

    var magnitudeSquared: Double {
        p0 * p0 + p1 * p1 + p2 * p2 + p3 * p3 + p4 * p4 + p5 * p5
    }
}

private struct EQDotMatrixView: View, Animatable {
    var curve: EQCurve
    let tint: Color

    var animatableData: EQCurveAnimatableData {
        get { EQCurveAnimatableData(p0: curve.p0, p1: curve.p1, p2: curve.p2, p3: curve.p3, p4: curve.p4, p5: curve.p5) }
        set { curve = EQCurve(p0: newValue.p0, p1: newValue.p1, p2: newValue.p2, p3: newValue.p3, p4: newValue.p4, p5: newValue.p5) }
    }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let spacing: CGFloat = 3.2
            let dotSize: CGFloat = 1.4
            let radius = dotSize / 2.0

            let cols = max(1, Int(floor((size.width - dotSize) / spacing)) + 1)
            let rows = max(1, Int(floor((size.height - dotSize) / spacing)) + 1)
            let offsetX = (size.width - CGFloat(cols - 1) * spacing) / 2.0
            let offsetY = (size.height - CGFloat(rows - 1) * spacing) / 2.0

            for col in 0..<cols {
                let cx = offsetX + CGFloat(col) * spacing
                let u = cols > 1 ? CGFloat(col) / CGFloat(cols - 1) : 0.5
                let val = curve.value(at: u)
                let topY = size.height - (0.12 + val * 0.76) * size.height

                for row in 0..<rows {
                    let cy = offsetY + CGFloat(row) * spacing
                    guard cy >= topY else { continue }

                    let isCrest = (cy - topY) < spacing
                    let depth = (cy - topY) / max(1, size.height - topY)
                    let bottomFade = max(0, 1.0 - pow(cy / size.height, 2.4))
                    let baseAlpha: Double = isCrest
                        ? 0.78
                        : 0.58 * pow(max(0, 1.0 - Double(depth)), 1.15)
                    let alpha = baseAlpha * Double(bottomFade)
                    guard alpha > 0.01 else { continue }

                    let dotRect = CGRect(x: cx - radius, y: cy - radius, width: dotSize, height: dotSize)
                    context.fill(Path(ellipseIn: dotRect), with: .color(tint.opacity(alpha)))
                }
            }
        }
    }
}

private func smoothEQPath(in rect: CGRect, values: [CGFloat], closed: Bool) -> Path {
    var path = Path()
    guard values.count >= 2 else { return path }
    let stepX = rect.width / CGFloat(values.count - 1)
    let pts = values.enumerated().map { idx, val in
        CGPoint(x: rect.minX + CGFloat(idx) * stepX,
                y: rect.maxY - (0.12 + val * 0.76) * rect.height)
    }
    path.move(to: pts[0])
    for i in 0..<(pts.count - 1) {
        let midX = (pts[i].x + pts[i + 1].x) / 2
        path.addCurve(
            to: pts[i + 1],
            control1: CGPoint(x: midX, y: pts[i].y),
            control2: CGPoint(x: midX, y: pts[i + 1].y)
        )
    }
    if closed {
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
    }
    return path
}

private struct EQCurveStrokeShape: Shape {
    var curve: EQCurve

    var animatableData: EQCurveAnimatableData {
        get { EQCurveAnimatableData(p0: curve.p0, p1: curve.p1, p2: curve.p2, p3: curve.p3, p4: curve.p4, p5: curve.p5) }
        set { curve = EQCurve(p0: newValue.p0, p1: newValue.p1, p2: newValue.p2, p3: newValue.p3, p4: newValue.p4, p5: newValue.p5) }
    }

    func path(in rect: CGRect) -> Path {
        smoothEQPath(in: rect, values: curve.points, closed: false)
    }
}

private struct EQCurveFillShape: Shape {
    var curve: EQCurve

    var animatableData: EQCurveAnimatableData {
        get { EQCurveAnimatableData(p0: curve.p0, p1: curve.p1, p2: curve.p2, p3: curve.p3, p4: curve.p4, p5: curve.p5) }
        set { curve = EQCurve(p0: newValue.p0, p1: newValue.p1, p2: newValue.p2, p3: newValue.p3, p4: newValue.p4, p5: newValue.p5) }
    }

    func path(in rect: CGRect) -> Path {
        smoothEQPath(in: rect, values: curve.points, closed: true)
    }
}

private struct ToneSwitch: ToggleStyle {
    var showLabel = true
    let ink: Color
    let surface: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        HStack {
            if showLabel { configuration.label }
            Spacer(minLength: 12)
            Capsule()
                .fill(configuration.isOn ? ink : ink.opacity(0.13))
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(configuration.isOn ? surface : ink).padding(4)
                }
                .frame(width: 54, height: 32)
                .frame(height: 44)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: configuration.isOn)
        }
        .contentShape(Rectangle())
        .onTapGesture { configuration.isOn.toggle() }
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

private struct ToneSlider: View {
    let title: LocalizedStringKey
    let level: Int?
    let busy: Bool
    let ink: Color
    let muted: Color
    var isGlass: Bool = false
    let commit: (Int) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @State private var draft: Int?
    private enum DragAxis { case undecided, horizontal, vertical }
    @State private var dragging = false
    @State private var dragAxis: DragAxis = .undecided

    private var currentStep: Int {
        draft ?? level ?? 0
    }

    private func formatted(_ step: Int) -> String {
        if step > 0 { return "+\(step)" }
        if step < 0 { return "−\(abs(step))" }
        return "0"
    }

    private var grooveFill: Color {
        if isGlass { return Color.white.opacity(0.14) }
        return colorScheme == .dark ? Color.black.opacity(0.55) : Color.black.opacity(0.11)
    }

    private var grooveTopShadow: Color {
        if isGlass { return Color.black.opacity(0.28) }
        return colorScheme == .dark ? Color.black.opacity(0.75) : Color.black.opacity(0.28)
    }

    private var grooveBottomHighlight: Color {
        if isGlass { return Color.white.opacity(0.32) }
        return colorScheme == .dark ? Color.white.opacity(0.15) : Color.white.opacity(0.75)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(Plex.body())
                Spacer(minLength: 0)
                if let shown = draft ?? level {
                    Text(verbatim: formatted(shown))
                        .font(Plex.caption())
                        .foregroundStyle(dragging ? ink : muted)
                        .padding(.trailing, 7)
                }
            }
            .padding(.bottom, 4)
            .accessibilityHidden(true)

            GeometryReader { geo in
                let thumbWidth: CGFloat = 28
                let thumbHeight: CGFloat = 20
                let grooveHeight: CGFloat = 6
                let usableWidth = max(1, geo.size.width - thumbWidth)
                let fraction = CGFloat(currentStep + 5) / 10.0
                let thumbX = fraction * usableWidth

                ZStack(alignment: .leading) {
                    // Recessed groove (inset track)
                    Capsule()
                        .fill(grooveFill)
                        .overlay {
                            // Inner shadow on top edge + subtle highlight on bottom edge
                            Capsule()
                                .stroke(grooveTopShadow, lineWidth: 1.5)
                                .blur(radius: 1.2)
                                .offset(y: 1.0)
                                .mask(Capsule())
                        }
                        .overlay {
                            Capsule()
                                .stroke(grooveBottomHighlight, lineWidth: 1)
                                .offset(y: -0.5)
                                .mask(
                                    VStack(spacing: 0) {
                                        Color.clear
                                        Color.black.frame(height: grooveHeight / 2)
                                    }
                                    .mask(Capsule())
                                )
                        }
                        .frame(height: grooveHeight)

                    // Pixel-centered thumb (optically lifted 1.5 pt to balance bottom shadow)
                    Capsule()
                        .fill(!isGlass && colorScheme == .dark ? ink : Color.white)
                        .frame(width: thumbWidth, height: thumbHeight)
                        .shadow(color: .black.opacity(0.28), radius: 3, x: 0, y: 1.5)
                        .offset(x: thumbX, y: -1.5)
                }
                .frame(width: geo.size.width, height: 34, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { location in
                    guard isEnabled else { return }
                    let clamped = min(max(location.x - thumbWidth / 2, 0), usableWidth)
                    let step = Int((clamped / usableWidth * 10.0).rounded()) - 5
                    if step != level {
                        draft = step
                        commit(step)
                    }
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 8)
                        .onChanged { drag in
                            guard isEnabled else { return }
                            if dragAxis == .undecided {
                                dragAxis = abs(drag.translation.width) >= abs(drag.translation.height)
                                    ? .horizontal
                                    : .vertical
                            }
                            guard dragAxis == .horizontal else { return }
                            dragging = true
                            let clamped = min(max(drag.location.x - thumbWidth / 2, 0), usableWidth)
                            let step = Int((clamped / usableWidth * 10.0).rounded()) - 5
                            if step != draft {
                                draft = step
                            }
                        }
                        .onEnded { _ in
                            let wasHorizontal = dragAxis == .horizontal
                            dragAxis = .undecided
                            dragging = false
                            guard wasHorizontal else { return }
                            if let draft, draft != level {
                                commit(draft)
                            } else {
                                draft = nil
                            }
                        }
                )
            }
            .frame(height: 34)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(title))
            .accessibilityValue(Text((draft ?? level).map { String($0) } ?? "—"))
            .accessibilityAdjustableAction { direction in
                guard isEnabled else { return }
                let next = min(5, max(-5, currentStep + (direction == .increment ? 1 : -1)))
                if next != level {
                    draft = next
                    Haptics.click()
                    commit(next)
                }
            }
            .onChange(of: draft) { old, next in
                if next != nil, next != old { Haptics.click() }
            }

            ZStack {
                HStack {
                    Text("−5")
                    Spacer()
                    Text("+5")
                }
                Text("0").font(Plex.caption(.bold))
            }
            .font(Plex.caption())
            .foregroundStyle(muted)
            .padding(.horizontal, 7)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
        }
        .onChange(of: level) {
            if level == nil {
                draft = nil
                dragging = false
            } else if !dragging {
                draft = nil
            }
        }
        .onChange(of: busy) {
            if !busy, !dragging {
                draft = nil
            }
        }
    }
}

private protocol CarouselOption: Hashable {
    var label: LocalizedStringKey { get }
    var title: LocalizedStringKey { get }
    var next: Self { get }
    var previous: Self { get }
}

extension ListeningMode: CarouselOption {}

private struct ModeCarousel<Option: CarouselOption>: View {
    let title: LocalizedStringKey
    let mode: Option
    let choose: (Option) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    @GestureState private var translation: CGFloat = 0
    @State private var forward = true

    private func move(_ ahead: Bool) {
        guard enabled else { return }
        forward = ahead
        choose(ahead ? mode.next : mode.previous)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach([82, 78, 74, 70, 66, 62, 58, 54, 50, 46, 42, 38, 34, 30], id: \.self) { size in
                ZStack(alignment: .leading) {
                    ForEach(SoundProfile.allCases, id: \.self) { item in
                        Text(item.label)
                            .hidden()
                            .accessibilityHidden(true)
                    }
                    Text(mode.label)
                        .id(mode)
                        .transition(reduceMotion ? .opacity : .push(from: forward ? .trailing : .leading))
                }
                .font(Plex.display(CGFloat(size)))
                .allowsTightening(false)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: true)
                .frame(minHeight: 86)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .offset(x: reduceMotion ? 0 : translation)
        .clipped()
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: mode)
        .contentShape(Rectangle())
        .onTapGesture { move(true) }
        .simultaneousGesture(DragGesture(minimumDistance: 12)
            .updating($translation) { drag, offset, _ in
                if enabled && abs(drag.translation.width) > abs(drag.translation.height) {
                    offset = max(-32, min(32, drag.translation.width * 0.3))
                }
            }
            .onEnded { drag in
                let dx = drag.translation.width
                guard abs(dx) >= 32, abs(dx) > abs(drag.translation.height) else { return }
                move(dx < 0)
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(mode.title))
        .accessibilityAdjustableAction { direction in move(direction == .increment) }
    }
}

extension SoundProfile: CarouselOption {
    var label: LocalizedStringKey {
        switch self {
        case .voice: "Voice"
        case .music: "Music"
        case .movie: "Movie"
        case .stadium: "Stadium"
        }
    }

    var title: LocalizedStringKey { label }
}

private struct WrappingFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 10
    var verticalSpacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            usedWidth = max(usedWidth, x + size.width)
            rowHeight = max(rowHeight, size.height)
            x += size.width + horizontalSpacing
        }
        return CGSize(width: min(usedWidth, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + horizontalSpacing
        }
    }
}

#if canImport(UIKit)
private struct TouchVisualizerBridge: UIViewRepresentable {
    let enabled: Bool

    func makeUIView(context: Context) -> TouchVisualizerAnchorView {
        let view = TouchVisualizerAnchorView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.setEnabled(enabled)
        return view
    }

    func updateUIView(_ uiView: TouchVisualizerAnchorView, context: Context) {
        uiView.setEnabled(enabled)
    }

    static func dismantleUIView(_ uiView: TouchVisualizerAnchorView, coordinator: ()) {
        uiView.tearDown()
    }
}

private final class TouchVisualizerAnchorView: UIView {
    private var isEnabled = false
    private weak var attachedWindow: UIWindow?
    private var overlayView: UIView?
    private var recognizer: TouchObserverGestureRecognizer?

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        if enabled {
            attachIfNeeded()
        } else {
            tearDown()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if isEnabled {
            attachIfNeeded()
        } else {
            tearDown()
        }
    }

    private func attachIfNeeded() {
        guard let window else { return }
        if attachedWindow === window, recognizer != nil, overlayView != nil {
            return
        }
        tearDown()

        let overlay = UIView(frame: window.bounds)
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.isUserInteractionEnabled = false
        overlay.backgroundColor = .clear
        window.addSubview(overlay)

        let observer = TouchObserverGestureRecognizer(overlay: overlay)
        window.addGestureRecognizer(observer)

        attachedWindow = window
        overlayView = overlay
        recognizer = observer
    }

    func tearDown() {
        if let window = attachedWindow, let recognizer {
            window.removeGestureRecognizer(recognizer)
        }
        recognizer?.clearAllDots()
        overlayView?.removeFromSuperview()
        attachedWindow = nil
        overlayView = nil
        recognizer = nil
    }

    deinit {
        tearDown()
    }
}

private final class TouchObserverGestureRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    private weak var overlay: UIView?
    private var dots: [ObjectIdentifier: UIView] = [:]

    init(overlay: UIView) {
        self.overlay = overlay
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        requiresExclusiveTouchType = false
        delegate = self
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let overlay else { return }
        overlay.superview?.bringSubviewToFront(overlay)
        for touch in touches {
            let key = ObjectIdentifier(touch)
            let dot = makeDot(at: touch.location(in: overlay))
            overlay.addSubview(dot)
            dots[key] = dot
            dot.alpha = 0
            dot.transform = CGAffineTransform(scaleX: 0.65, y: 0.65)
            UIView.animate(withDuration: 0.12, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
                dot.alpha = 1
                dot.transform = .identity
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let overlay else { return }
        for touch in touches {
            let key = ObjectIdentifier(touch)
            dots[key]?.center = touch.location(in: overlay)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        removeDots(for: touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        removeDots(for: touches)
    }

    func clearAllDots() {
        for dot in dots.values {
            dot.removeFromSuperview()
        }
        dots.removeAll()
    }

    private func removeDots(for touches: Set<UITouch>) {
        for touch in touches {
            let key = ObjectIdentifier(touch)
            guard let dot = dots.removeValue(forKey: key) else { continue }
            UIView.animate(
                withDuration: 0.22,
                delay: 0,
                options: [.curveEaseOut, .allowUserInteraction],
                animations: {
                    dot.alpha = 0
                    dot.transform = CGAffineTransform(scaleX: 1.35, y: 1.35)
                },
                completion: { _ in
                    dot.removeFromSuperview()
                }
            )
        }
    }

    private func makeDot(at point: CGPoint) -> UIView {
        let size: CGFloat = 42
        let dot = UIView(frame: CGRect(x: 0, y: 0, width: size, height: size))
        dot.center = point
        dot.isUserInteractionEnabled = false
        dot.backgroundColor = UIColor(white: 0.5, alpha: 0.28)
        dot.layer.cornerRadius = size / 2
        dot.layer.borderWidth = 1.5
        dot.layer.borderColor = UIColor(white: 1.0, alpha: 0.85).cgColor
        dot.layer.shadowColor = UIColor.black.cgColor
        dot.layer.shadowOpacity = 0.28
        dot.layer.shadowRadius = 4
        dot.layer.shadowOffset = .zero
        return dot
    }
}

private struct SlideInDrawerOverlay<Content: View>: UIViewRepresentable {
    let isPresented: Bool
    let reduceMotion: Bool
    let onDismiss: () -> Void
    let content: Content

    init(
        isPresented: Bool,
        reduceMotion: Bool,
        onDismiss: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.isPresented = isPresented
        self.reduceMotion = reduceMotion
        self.onDismiss = onDismiss
        self.content = content()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onDismiss: onDismiss)
    }

    func makeUIView(context: Context) -> SlideInDrawerHostView {
        let hostView = SlideInDrawerHostView()
        let hostingController = UIHostingController(rootView: content)
        hostingController.view.backgroundColor = .clear
        hostingController.view.clipsToBounds = true
        hostView.attach(contentView: hostingController.view, onDismiss: {
            context.coordinator.onDismiss()
        })
        context.coordinator.hostingController = hostingController
        hostView.setPresented(isPresented, animated: false)
        return hostView
    }

    func updateUIView(_ uiView: SlideInDrawerHostView, context: Context) {
        context.coordinator.onDismiss = onDismiss
        uiView.setPresented(isPresented, animated: true) {
            context.coordinator.hostingController?.rootView = content
        }
    }

    final class Coordinator {
        var onDismiss: () -> Void
        var hostingController: UIHostingController<Content>?

        init(onDismiss: @escaping () -> Void) {
            self.onDismiss = onDismiss
        }
    }
}

private final class SlideInDrawerHostView: UIView, UIGestureRecognizerDelegate {
    private let leadingInset: CGFloat = 52
    private let scrimView = UIView()
    private let panelContainer = UIView()
    private var contentView: UIView?
    private var onDismiss: (() -> Void)?
    private var isCurrentlyPresented = false
    private var isDragging = false

    private var displayLink: CADisplayLink?
    private var animStartTime: CFTimeInterval = 0
    private var animDuration: CFTimeInterval = 0.40
    private var animStartX: CGFloat = 0
    private var animTargetX: CGFloat = 0
    private var animStartAlpha: CGFloat = 0
    private var animTargetAlpha: CGFloat = 0
    private var animEaseOutOnly = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false

        scrimView.backgroundColor = .black
        scrimView.alpha = 0
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleScrimTap))
        scrimView.addGestureRecognizer(tap)
        addSubview(scrimView)

        panelContainer.isHidden = true
        panelContainer.backgroundColor = .clear
        panelContainer.layer.masksToBounds = false
        panelContainer.layer.shadowColor = UIColor.black.cgColor
        panelContainer.layer.shadowOpacity = 0.32
        panelContainer.layer.shadowRadius = 22
        panelContainer.layer.shadowOffset = CGSize(width: -8, height: 0)
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        panelContainer.addGestureRecognizer(pan)
        addSubview(panelContainer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        displayLink?.invalidate()
    }

    func attach(contentView: UIView, onDismiss: @escaping () -> Void) {
        self.contentView = contentView
        self.onDismiss = onDismiss
        contentView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        contentView.frame = panelContainer.bounds
        panelContainer.addSubview(contentView)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrimView.frame = bounds
        guard bounds.width > leadingInset, bounds.height > 0 else { return }
        UIView.performWithoutAnimation {
            // The panel always occupies its open layout. Only its translation changes.
            let size = CGSize(width: bounds.width - leadingInset, height: bounds.height)
            panelContainer.bounds = CGRect(origin: .zero, size: size)
            panelContainer.center = CGPoint(x: leadingInset + size.width / 2, y: bounds.midY)
            contentView?.frame = panelContainer.bounds
            if displayLink == nil && !isDragging {
                movePanel(to: isCurrentlyPresented ? leadingInset : closedX)
            }
        }
        if pendingPresentation {
            pendingPresentation = false
            presentFromRight(animated: animatePresentation)
        }
    }

    private var closedX: CGFloat { bounds.width + 32 }
    private var pendingPresentation = false
    private var animatePresentation = false

    private func movePanel(to x: CGFloat) {
        panelContainer.transform = CGAffineTransform(translationX: x - leadingInset, y: 0)
    }

    func setPresented(_ presented: Bool, animated: Bool, updateContent: () -> Void = {}) {
        guard presented != isCurrentlyPresented else {
            updateContent()
            return
        }
        stopAnimation()
        isCurrentlyPresented = presented
        isUserInteractionEnabled = presented
        pendingPresentation = false

        if presented {
            panelContainer.isHidden = true
            movePanel(to: closedX)
            scrimView.alpha = 0
            updateContent()
            animatePresentation = animated
            pendingPresentation = true
            setNeedsLayout()
        } else {
            updateContent()
            if animated && !panelContainer.isHidden {
                startAnimation(toX: closedX, alpha: 0, duration: 0.30, easeOutOnly: false)
            } else {
                movePanel(to: closedX)
                scrimView.alpha = 0
                panelContainer.isHidden = true
            }
        }
    }

    private func presentFromRight(animated: Bool) {
        UIView.performWithoutAnimation {
            movePanel(to: animated ? closedX : leadingInset)
            contentView?.layoutIfNeeded()
            panelContainer.isHidden = false
        }
        guard animated else {
            scrimView.alpha = 0.48
            return
        }
        startAnimation(toX: leadingInset, alpha: 0.48, duration: 0.42, easeOutOnly: true)
    }

    private func startAnimation(toX: CGFloat, alpha: CGFloat, duration: CFTimeInterval, easeOutOnly: Bool) {
        stopAnimation()
        animStartX = leadingInset + panelContainer.transform.tx
        animTargetX = toX
        animStartAlpha = scrimView.alpha
        animTargetAlpha = alpha
        animDuration = duration
        animEaseOutOnly = easeOutOnly
        animStartTime = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(stepAnimation))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopAnimation() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func stepAnimation() {
        let elapsed = CACurrentMediaTime() - animStartTime
        let t = min(1.0, max(0.0, elapsed / animDuration))
        let eased: Double
        if animEaseOutOnly {
            // Smooth cubic ease-out
            eased = 1.0 - pow(1.0 - t, 3.0)
        } else {
            // Smooth cubic ease-in-out
            eased = t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
        }
        let x = animStartX + (animTargetX - animStartX) * CGFloat(eased)
        let a = animStartAlpha + (animTargetAlpha - animStartAlpha) * CGFloat(eased)
        movePanel(to: x)
        scrimView.alpha = a
        if t >= 1.0 {
            panelContainer.isHidden = !isCurrentlyPresented
            stopAnimation()
        }
    }

    @objc private func handleScrimTap() {
        onDismiss?()
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        let velocity = pan.velocity(in: self)
        return velocity.x > 0 && abs(velocity.x) > abs(velocity.y)
    }

    @objc private func handlePan(_ pan: UIPanGestureRecognizer) {
        let width = max(1, bounds.width - leadingInset)
        let translation = max(0, pan.translation(in: self).x)
        switch pan.state {
        case .began:
            stopAnimation()
            isDragging = true
        case .changed:
            movePanel(to: leadingInset + translation)
            let progress = min(1, translation / width)
            scrimView.alpha = 0.48 * (1 - progress)
        case .ended, .cancelled:
            isDragging = false
            let velocity = pan.velocity(in: self).x
            if translation > width * 0.28 || velocity > 500 {
                onDismiss?()
            } else {
                startAnimation(toX: leadingInset, alpha: 0.48, duration: 0.26, easeOutOnly: true)
            }
        default:
            break
        }
    }
}
#endif
