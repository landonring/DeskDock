import SwiftUI
import AppKit
import Combine

// MARK: - Choices

enum ClockStyle: String, CaseIterable, Identifiable, Codable {
    case digital
    case analog

    var id: String { rawValue }
    var title: String { self == .digital ? "Digital" : "Analog" }
}

enum ClockFont: String, CaseIterable, Identifiable, Codable {
    case rounded
    case standard
    case serif
    case monospaced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rounded: return "Rounded"
        case .standard: return "Standard"
        case .serif: return "Serif"
        case .monospaced: return "Mono"
        }
    }

    var design: Font.Design {
        switch self {
        case .rounded: return .rounded
        case .standard: return .default
        case .serif: return .serif
        case .monospaced: return .monospaced
        }
    }
}

enum ClockWeight: String, CaseIterable, Identifiable, Codable {
    case light
    case regular
    case medium
    case semibold
    case bold
    case heavy
    case black

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var weight: Font.Weight {
        switch self {
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case .black: return .black
        }
    }
}

enum StandbyLayout: String, CaseIterable, Identifiable, Codable {
    case twoColumn
    case oneColumn
    /// Earlier arrangements, kept so existing settings files still decode.
    case hero
    case stacked
    case minimal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .twoColumn: return "Two columns"
        case .oneColumn: return "One column"
        case .hero: return "Hero"
        case .stacked: return "Stacked"
        case .minimal: return "Minimal"
        }
    }
}

enum Theme: String, CaseIterable, Identifiable, Codable {
    case pureBlack
    case graphite
    case midnight
    case nebula
    case aurora
    case ocean
    case sunset
    case forest
    case bw
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pureBlack: return "Pure Black"
        case .graphite: return "Graphite"
        case .midnight: return "Midnight"
        case .nebula: return "Nebula"
        case .aurora: return "Aurora"
        case .ocean: return "Ocean"
        case .sunset: return "Sunset"
        case .forest: return "Forest"
        case .bw: return "Black & White"
        case .custom: return "Custom"
        }
    }

    var backgroundColors: [Color] {
        switch self {
        case .pureBlack: return [Color(hex: "000000"), Color(hex: "000000")]
        case .graphite: return [Color(hex: "191A1F"), Color(hex: "070708")]
        case .midnight: return [Color(hex: "0B1030"), Color(hex: "04050C")]
        case .nebula: return [Color(hex: "1A0B36"), Color(hex: "08040F")]
        case .aurora: return [Color(hex: "041C1A"), Color(hex: "03100D")]
        case .ocean: return [Color(hex: "041626"), Color(hex: "020508")]
        case .sunset: return [Color(hex: "2A0A12"), Color(hex: "0A0508")]
        case .forest: return [Color(hex: "0A180D"), Color(hex: "040805")]
        case .bw: return [Color(hex: "000000"), Color(hex: "000000")]
        case .custom: return [Color(hex: "141419"), Color(hex: "000000")]
        }
    }

    var blobColors: [Color] {
        switch self {
        case .pureBlack: return []
        case .graphite: return [Color(hex: "6E7480"), Color(hex: "3A3E48")]
        case .midnight: return [Color(hex: "3E5BFF"), Color(hex: "00C2FF")]
        case .nebula: return [Color(hex: "7B2FFF"), Color(hex: "FF2D9B"), Color(hex: "2E5BFF")]
        case .aurora: return [Color(hex: "00E1A8"), Color(hex: "0A7CFF"), Color(hex: "B4FF39")]
        case .ocean: return [Color(hex: "0A84FF"), Color(hex: "32D6FF"), Color(hex: "5E5CE6")]
        case .sunset: return [Color(hex: "FF5A2D"), Color(hex: "FF2D7A"), Color(hex: "7A2BFF")]
        case .forest: return [Color(hex: "2BD96B"), Color(hex: "0E7A4A")]
        case .bw: return [Color(hex: "3C3C40"), Color(hex: "1C1C1E")]
        case .custom: return [Color(hex: "0A84FF")]
        }
    }

    var isDarkFlat: Bool { self == .pureBlack }
}

enum Accent: String, CaseIterable, Identifiable, Codable {
    case aqua
    case blue
    case violet
    case pink
    case orange
    case green
    case mono
    case candy
    case sunrise
    case ice
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aqua: return "Aqua"
        case .blue: return "Blue"
        case .violet: return "Violet"
        case .pink: return "Pink"
        case .orange: return "Orange"
        case .green: return "Green"
        case .mono: return "B&W"
        case .candy: return "Candy"
        case .sunrise: return "Sunrise"
        case .ice: return "Ice"
        case .custom: return "Custom"
        }
    }

    var clockColors: [Color] {
        switch self {
        case .aqua: return [Color(hex: "6FE9FF"), Color(hex: "0A84FF")]
        case .blue: return [Color(hex: "64B5FF"), Color(hex: "0A4CFF")]
        case .violet: return [Color(hex: "D08BFF"), Color(hex: "6E2BFF")]
        case .pink: return [Color(hex: "FF8AC2"), Color(hex: "FF2D55")]
        case .orange: return [Color(hex: "FFD166"), Color(hex: "FF7A00")]
        case .green: return [Color(hex: "9BFFB8"), Color(hex: "10B981")]
        case .mono: return [Color(hex: "FFFFFF"), Color(hex: "A9AEBB")]
        case .candy: return [Color(hex: "FF2D55"), Color(hex: "FF9F0A"), Color(hex: "FFD60A")]
        case .sunrise: return [Color(hex: "FFD60A"), Color(hex: "FF7A00"), Color(hex: "FF2D55")]
        case .ice: return [Color(hex: "B5F5FF"), Color(hex: "32D6FF"), Color(hex: "5E5CE6")]
        case .custom: return [Color(hex: "6FE9FF"), Color(hex: "0A84FF")]
        }
    }

    var primary: Color {
        let colors = clockColors
        return colors[colors.count / 2]
    }
}

enum HotKeyModifier {
    static let command = 256
    static let shift = 512
    static let option = 2048
    static let control = 4096
}

// MARK: - Settings

final class AppSettings: ObservableObject {

    // Timing
    @Published var autoStandby: Bool = true { didSet { persist() } }
    /// Steps the face aside while video, music or a call is playing.
    @Published var pauseForMedia: Bool = true { didSet { persist() } }
    @Published var idleDelay: Double = 180 { didSet { persist() } }
    @Published var showOnAllDisplays: Bool = true { didSet { persist() } }

    // Shortcut
    @Published var hotKeyCode: Int = 1 { didSet { persist() } }
    @Published var hotKeyLabel: String = "S" { didSet { persist() } }
    @Published var hotKeyModifiers: Int = HotKeyModifier.control | HotKeyModifier.option | HotKeyModifier.command { didSet { persist() } }

    // Look
    @Published var theme: Theme = .nebula { didSet { persist() } }
    @Published var accent: Accent = .aqua { didSet { persist() } }

    // Custom colours, stored as hex so the gradient survives a relaunch
    @Published var customBackgroundTop: String = "141419" { didSet { persist() } }
    @Published var customBackgroundBottom: String = "000000" { didSet { persist() } }
    @Published var customGlow: String = "0A84FF" { didSet { persist() } }
    @Published var customAccentTop: String = "6FE9FF" { didSet { persist() } }
    @Published var customAccentBottom: String = "0A84FF" { didSet { persist() } }
    @Published var layout: StandbyLayout = .twoColumn { didSet { persist() } }
    @Published var leftColumn: ColumnKind = .time { didSet { persist() } }
    @Published var rightColumn: ColumnKind = .date { didSet { persist() } }
    @Published var clockStyle: ClockStyle = .digital { didSet { persist() } }
    @Published var clockScale: Double = 1.0 { didSet { persist() } }
    @Published var clockFont: ClockFont = .rounded { didSet { persist() } }
    @Published var clockWeight: ClockWeight = .heavy { didSet { persist() } }
    @Published var letterSpacing: Double = -0.035 { didSet { persist() } }
    @Published var tabularDigits: Bool = false { didSet { persist() } }
    @Published var dateTextScale: Double = 1.0 { didSet { persist() } }
    @Published var panelTextScale: Double = 1.0 { didSet { persist() } }
    /// 1.0 fills the column; lower values shrink the card inside it.
    @Published var widgetScale: Double = 1.0 { didSet { persist() } }
    @Published var use24Hour: Bool = false { didSet { persist() } }
    @Published var showSeconds: Bool = false { didSet { persist() } }
    @Published var showBlinkingColon: Bool = true { didSet { persist() } }
    @Published var showDate: Bool = true { didSet { persist() } }
    @Published var showHint: Bool = true { didSet { persist() } }
    @Published var dimAfterMinutes: Double = 10 { didSet { persist() } }
    @Published var burnInShift: Bool = true { didSet { persist() } }

    // Panels
    @Published var showCalendar: Bool = true { didSet { persist() } }
    @Published var showBattery: Bool = true { didSet { persist() } }
    @Published var showStorage: Bool = true { didSet { persist() } }
    @Published var showYear: Bool = true { didSet { persist() } }
    @Published var showMachine: Bool = false { didSet { persist() } }

    // Widgets
    @Published var showBatteriesWidget: Bool = true { didSet { persist() } }
    @Published var showWeatherWidget: Bool = false { didSet { persist() } }
    @Published var weatherCity: String = "Cupertino" { didSet { persist() } }
    @Published var weatherUseLocation: Bool = false { didSet { persist() } }
    @Published var weatherUnit: WeatherUnit = .deviceDefault { didSet { persist() } }
    @Published var photosSelection: [String] = [] { didSet { persist() } }

    private var isHydrating = false
    private var pendingSave: DispatchWorkItem?
    /// Render tools work on a throwaway copy and must never write the user's settings.
    var savesToDisk = true

    static var dataDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/DeskDock", isDirectory: true)
    }

    static var settingsURL: URL {
        dataDirectory.appendingPathComponent("settings.json")
    }

    private static var legacyDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/StandBy", isDirectory: true)
    }

    /// Carry the old StandBy settings across the rename, once.
    private static func migrateLegacySettingsIfNeeded() {
        let manager = FileManager.default
        let legacy = legacyDirectory.appendingPathComponent("settings.json")
        guard !manager.fileExists(atPath: settingsURL.path),
              manager.fileExists(atPath: legacy.path) else { return }
        try? manager.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        try? manager.copyItem(at: legacy, to: settingsURL)
    }

    init(load: Bool = true) {
        if load {
            Self.migrateLegacySettingsIfNeeded()
            hydrate()
        }
    }

    // MARK: Persistence

    private struct Stored: Codable {
        var autoStandby: Bool?
        var pauseForMedia: Bool?
        var idleDelay: Double?
        var showOnAllDisplays: Bool?
        var hotKeyCode: Int?
        var hotKeyLabel: String?
        var hotKeyModifiers: Int?
        var theme: Theme?
        var accent: Accent?
        var customBackgroundTop: String?
        var customBackgroundBottom: String?
        var customGlow: String?
        var customAccentTop: String?
        var customAccentBottom: String?
        var layout: StandbyLayout?
        var leftColumn: ColumnKind?
        var rightColumn: ColumnKind?
        var clockStyle: ClockStyle?
        var clockScale: Double?
        var clockFont: ClockFont?
        var clockWeight: ClockWeight?
        var letterSpacing: Double?
        var tabularDigits: Bool?
        var dateTextScale: Double?
        var panelTextScale: Double?
        var widgetScale: Double?
        var use24Hour: Bool?
        var showSeconds: Bool?
        var showBlinkingColon: Bool?
        var showDate: Bool?
        var showHint: Bool?
        var dimAfterMinutes: Double?
        var burnInShift: Bool?
        var showCalendar: Bool?
        var showBattery: Bool?
        var showStorage: Bool?
        var showYear: Bool?
        var showMachine: Bool?
        var showWeatherWidget: Bool?
        var showBatteriesWidget: Bool?
        var weatherCity: String?
        var weatherUseLocation: Bool?
        var weatherUnit: WeatherUnit?
        var photosSelection: [String]?
    }

    private func hydrate() {
        guard let data = try? Data(contentsOf: Self.settingsURL),
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return }

        isHydrating = true
        if let value = stored.autoStandby { autoStandby = value }
        if let value = stored.pauseForMedia { pauseForMedia = value }
        if let value = stored.idleDelay { idleDelay = value }
        if let value = stored.showOnAllDisplays { showOnAllDisplays = value }
        if let value = stored.hotKeyCode { hotKeyCode = value }
        if let value = stored.hotKeyLabel { hotKeyLabel = value }
        if let value = stored.hotKeyModifiers { hotKeyModifiers = value }
        if let value = stored.theme { theme = value }
        if let value = stored.accent { accent = value }
        if let value = stored.customBackgroundTop { customBackgroundTop = value }
        if let value = stored.customBackgroundBottom { customBackgroundBottom = value }
        if let value = stored.customGlow { customGlow = value }
        if let value = stored.customAccentTop { customAccentTop = value }
        if let value = stored.customAccentBottom { customAccentBottom = value }
        if let value = stored.layout {
            switch value {
            case .hero, .stacked, .minimal: layout = .twoColumn
            default: layout = value
            }
        }
        if let value = stored.leftColumn { leftColumn = value }
        if let value = stored.rightColumn { rightColumn = value }
        if let value = stored.clockStyle { clockStyle = value }
        if let value = stored.clockScale { clockScale = value }
        if let value = stored.clockFont { clockFont = value }
        if let value = stored.clockWeight { clockWeight = value }
        if let value = stored.letterSpacing { letterSpacing = value }
        if let value = stored.tabularDigits { tabularDigits = value }
        if let value = stored.dateTextScale { dateTextScale = value }
        if let value = stored.panelTextScale { panelTextScale = value }
        if let value = stored.widgetScale { widgetScale = value }
        if let value = stored.use24Hour { use24Hour = value }
        if let value = stored.showSeconds { showSeconds = value }
        if let value = stored.showBlinkingColon { showBlinkingColon = value }
        if let value = stored.showDate { showDate = value }
        if let value = stored.showHint { showHint = value }
        if let value = stored.dimAfterMinutes { dimAfterMinutes = value }
        if let value = stored.burnInShift { burnInShift = value }
        if let value = stored.showCalendar { showCalendar = value }
        if let value = stored.showBattery { showBattery = value }
        if let value = stored.showStorage { showStorage = value }
        if let value = stored.showYear { showYear = value }
        if let value = stored.showMachine { showMachine = value }
        if let value = stored.showBatteriesWidget { showBatteriesWidget = value }
        if let value = stored.showWeatherWidget { showWeatherWidget = value }
        if let value = stored.weatherCity { weatherCity = value }
        if let value = stored.weatherUseLocation { weatherUseLocation = value }
        if let value = stored.weatherUnit { weatherUnit = value }
        if let value = stored.photosSelection { photosSelection = value }
        isHydrating = false
    }

    private func persist() {
        guard !isHydrating, savesToDisk else { return }
        pendingSave?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.write() }
        pendingSave = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: item)
    }

    private func write() {
        let stored = Stored(
            autoStandby: autoStandby,
            pauseForMedia: pauseForMedia,
            idleDelay: idleDelay,
            showOnAllDisplays: showOnAllDisplays,
            hotKeyCode: hotKeyCode,
            hotKeyLabel: hotKeyLabel,
            hotKeyModifiers: hotKeyModifiers,
            theme: theme,
            accent: accent,
            customBackgroundTop: customBackgroundTop,
            customBackgroundBottom: customBackgroundBottom,
            customGlow: customGlow,
            customAccentTop: customAccentTop,
            customAccentBottom: customAccentBottom,
            layout: layout,
            leftColumn: leftColumn,
            rightColumn: rightColumn,
            clockStyle: clockStyle,
            clockScale: clockScale,
            clockFont: clockFont,
            clockWeight: clockWeight,
            letterSpacing: letterSpacing,
            tabularDigits: tabularDigits,
            dateTextScale: dateTextScale,
            panelTextScale: panelTextScale,
            widgetScale: widgetScale,
            use24Hour: use24Hour,
            showSeconds: showSeconds,
            showBlinkingColon: showBlinkingColon,
            showDate: showDate,
            showHint: showHint,
            dimAfterMinutes: dimAfterMinutes,
            burnInShift: burnInShift,
            showCalendar: showCalendar,
            showBattery: showBattery,
            showStorage: showStorage,
            showYear: showYear,
            showMachine: showMachine,
            showWeatherWidget: showWeatherWidget,
            showBatteriesWidget: showBatteriesWidget,
            weatherCity: weatherCity,
            weatherUseLocation: weatherUseLocation,
            weatherUnit: weatherUnit,
            photosSelection: photosSelection
        )

        do {
            try FileManager.default.createDirectory(at: Self.dataDirectory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(stored).write(to: Self.settingsURL, options: .atomic)
        } catch {
            NSLog("DeskDock: could not save settings: \(error.localizedDescription)")
        }
    }

    // MARK: Derived values

    var idleDelayLabel: String {
        Self.durationLabel(idleDelay)
    }

    // MARK: Resolved colours

    var backgroundColors: [Color] {
        guard theme == .custom else { return theme.backgroundColors }
        return [Color(hex: customBackgroundTop), Color(hex: customBackgroundBottom)]
    }

    var glowColors: [Color] {
        guard theme == .custom else { return theme.blobColors }
        return [Color(hex: customGlow)]
    }

    var accentColors: [Color] {
        guard accent == .custom else { return accent.clockColors }
        return [Color(hex: customAccentTop), Color(hex: customAccentBottom)]
    }

    var accentPrimary: Color {
        guard accent == .custom else { return accent.primary }
        return Color(hex: customAccentTop)
    }

    var isFlatBackground: Bool {
        if theme == .pureBlack { return true }
        guard theme == .custom else { return false }
        return customBackgroundTop.caseInsensitiveCompare(customBackgroundBottom) == .orderedSame
    }

    /// Selecting Custom seeds the wells with the palette you were already looking at.
    func select(theme newTheme: Theme) {
        if newTheme == .custom && theme != .custom {
            let colors = backgroundColors
            customBackgroundTop = colors[0].hexString
            customBackgroundBottom = (colors.count > 1 ? colors[1] : colors[0]).hexString
            if let glow = glowColors.first { customGlow = glow.hexString }
        }
        theme = newTheme
    }

    func select(accent newAccent: Accent) {
        if newAccent == .custom && accent != .custom {
            let colors = accentColors
            customAccentTop = colors[0].hexString
            customAccentBottom = (colors.count > 1 ? colors[colors.count - 1] : colors[0]).hexString
        }
        accent = newAccent
    }

    var shortcutDescription: String {
        var text = ""
        if hotKeyModifiers & HotKeyModifier.control != 0 { text += "⌃" }
        if hotKeyModifiers & HotKeyModifier.option != 0 { text += "⌥" }
        if hotKeyModifiers & HotKeyModifier.shift != 0 { text += "⇧" }
        if hotKeyModifiers & HotKeyModifier.command != 0 { text += "⌘" }
        return text + hotKeyLabel
    }

    func resetToDefaults() {
        isHydrating = true
        autoStandby = true
        pauseForMedia = true
        idleDelay = 180
        showOnAllDisplays = true
        hotKeyCode = 1
        hotKeyLabel = "S"
        hotKeyModifiers = HotKeyModifier.control | HotKeyModifier.option | HotKeyModifier.command
        theme = .nebula
        accent = .aqua
        customBackgroundTop = "141419"
        customBackgroundBottom = "000000"
        customGlow = "0A84FF"
        customAccentTop = "6FE9FF"
        customAccentBottom = "0A84FF"
        layout = .twoColumn
        leftColumn = .time
        rightColumn = .date
        clockStyle = .digital
        clockScale = 1.0
        clockFont = .rounded
        clockWeight = .heavy
        letterSpacing = -0.035
        tabularDigits = false
        dateTextScale = 1.0
        panelTextScale = 1.0
        widgetScale = 1.0
        use24Hour = false
        showSeconds = false
        showBlinkingColon = true
        showDate = true
        showHint = true
        dimAfterMinutes = 10
        burnInShift = true
        showCalendar = true
        showBattery = true
        showStorage = true
        showYear = true
        showMachine = false
        showWeatherWidget = false
        showBatteriesWidget = true
        weatherCity = "Cupertino"
        weatherUseLocation = false
        weatherUnit = .deviceDefault
        photosSelection = []
        isHydrating = false
        write()
    }

    static func durationLabel(_ seconds: Double) -> String {
        if seconds < 60 {
            let value = Int(seconds.rounded())
            return "\(value) sec"
        }
        let minutes = seconds / 60
        if minutes < 60 {
            if minutes.rounded() == minutes {
                return "\(Int(minutes)) min"
            }
            return String(format: "%.1f min", minutes)
        }
        let hours = minutes / 60
        if hours.rounded() == hours {
            return "\(Int(hours)) hr"
        }
        return String(format: "%.1f hr", hours)
    }
}

// MARK: - Color

extension Color {
    init(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }

    /// Six uppercase hex digits, ready for the settings file.
    var hexString: String {
        let color = NSColor(self).usingColorSpace(.sRGB) ?? NSColor.black
        let red = Int((color.redComponent * 255).rounded())
        let green = Int((color.greenComponent * 255).rounded())
        let blue = Int((color.blueComponent * 255).rounded())
        return String(format: "%02X%02X%02X", red, green, blue)
    }
}
