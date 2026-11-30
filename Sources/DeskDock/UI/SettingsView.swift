import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    var onShow: () -> Void
    var topInset: CGFloat = 28

    var body: some View {
        GeometryReader { _ in
            SettingsContent(settings: settings, onShow: onShow)
                .padding(EdgeInsets(top: topInset, leading: 28, bottom: 24, trailing: 28))
        }
        .background(SettingsBackdrop(accent: settings.accentPrimary))
    }
}

struct SettingsBackdrop: View {
    let accent: Color
    /// The offscreen renderer cannot draw an NSVisualEffectView, so tools ask for a solid fill.
    var opaque = false

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            if opaque {
                scheme == .dark ? Color(hex: "0C0C0F") : Color(hex: "F3F3F5")
            } else {
                VisualEffectView(material: .underWindowBackground, blending: .behindWindow)
                scheme == .dark
                    ? Color.black.opacity(0.24)
                    : Color.white.opacity(0.30)
            }
            LinearGradient(colors: [accent.opacity(scheme == .dark ? 0.10 : 0.07), Color.clear],
                           startPoint: .topLeading,
                           endPoint: .center)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Sections

enum SettingsSection: String, CaseIterable, Identifiable {
    case general
    case appearance
    case clock
    case typography
    case widgets
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .appearance: return "Appearance"
        case .clock: return "Clock"
        case .typography: return "Typography"
        case .widgets: return "Widgets"
        case .about: return "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .appearance: return "paintpalette"
        case .clock: return "clock"
        case .typography: return "textformat"
        case .widgets: return "square.grid.2x2"
        case .about: return "info.circle"
        }
    }
}

// MARK: - Content

struct SettingsContent: View {
    @ObservedObject var settings: AppSettings
    var onShow: () -> Void
    /// Offscreen rendering cannot draw scroll views, so the render tool turns them off.
    var scrollable: Bool = true
    /// Lets the render tool open a specific pane.
    var section: SettingsSection? = nil

    @State private var selection: SettingsSection = .general
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var showingPhotos = false
    @ObservedObject private var widgetService = WidgetService.shared
    @ObservedObject private var location = LocationProvider.shared

    private var activeSection: SettingsSection { section ?? selection }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            HStack(alignment: .top, spacing: 22) {
                sidebar
                detail
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task(id: weatherKey) {
            if settings.weatherUseLocation {
                location.request()
                if location.isAuthorized, let coordinate = location.coordinate {
                    widgetService.refreshWeather(
                        source: .coordinate(latitude: coordinate.latitude,
                                            longitude: coordinate.longitude,
                                            label: location.placeName ?? "My location"),
                        unit: settings.weatherUnit
                    )
                }
            } else {
                widgetService.refreshWeather(source: .city(settings.weatherCity), unit: settings.weatherUnit)
            }
        }
        .onChange(of: settings.weatherUseLocation) { _, enabled in
            if enabled { location.request() }
        }
        .sheet(isPresented: $showingPhotos) {
            PhotosPickerView(selection: $settings.photosSelection)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            appMark
            VStack(alignment: .leading, spacing: 2) {
                Text("DeskDock")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("A full-screen clock face for an idle Mac")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            HStack(spacing: 8) {
                Circle()
                    .fill(settings.autoStandby ? settings.accentPrimary : Color.primary.opacity(0.28))
                    .frame(width: 7, height: 7)
                Text(settings.autoStandby ? "Armed" : "Paused")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Toggle("", isOn: $settings.autoStandby)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(settings.accentPrimary)
            }
        }
    }

    private var appMark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(LinearGradient(colors: settings.backgroundColors,
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(LinearGradient(colors: settings.accentColors,
                                                startPoint: .top,
                                                endPoint: .bottom))
        }
        .frame(width: 36, height: 36)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        }
    }

    // MARK: Sidebar

    private var sidebar: some View {
        VStack(spacing: 3) {
            ForEach(SettingsSection.allCases) { item in
                SidebarButton(section: item,
                              isSelected: activeSection == item,
                              tint: settings.accentPrimary) {
                    selection = item
                }
            }
            Spacer(minLength: 0)
        }
        .padding(7)
        .frame(width: 168, alignment: .top)
        .frame(maxHeight: .infinity, alignment: .top)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        }
    }

    // MARK: Detail

    private var detail: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(activeSection.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)

            if showsPreview {
                preview
            }

            Group {
                if scrollable {
                    ScrollView { detailContent }
                } else {
                    detailContent
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)

            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var detailContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            paneContent
        }
        .frame(maxWidth: 640, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 8)
    }

    private var showsPreview: Bool {
        switch activeSection {
        case .general, .about: return false
        default: return true
        }
    }

    @ViewBuilder
    private var paneContent: some View {
        switch activeSection {
        case .general: generalContent
        case .appearance: appearanceContent
        case .clock: clockContent
        case .typography: typographyContent
        case .widgets: widgetsContent
        case .about: aboutContent
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button(action: onShow) {
                Label("Enter DeskDock", systemImage: "moon.stars.fill")
                    .font(.system(size: 13, weight: .medium))
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(settings.accentPrimary)

            Spacer(minLength: 12)

            Text(settings.shortcutDescription)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 2)
    }

    // MARK: Preview

    private var preview: some View {
        Color.clear
            .aspectRatio(1.6, contentMode: .fit)
            .overlay(
                GeometryReader { geometry in
                    StandbyRootView(settings: settings, startedAt: Date())
                        .frame(width: 1280, height: 800)
                        .scaleEffect(geometry.size.width / 1280, anchor: .topLeading)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.35), radius: 16, y: 8)
            .frame(maxWidth: 360)
    }

    // MARK: General

    private var generalContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsCard(title: "Standby") {
                SettingsRow(title: "Enter standby after",
                            subtitle: "Idle time before the clock face takes over") {
                    HStack(spacing: 10) {
                        GlassSlider(value: $settings.idleDelay, range: 15...1800, step: 15,
                                    tint: settings.accentPrimary)
                            .frame(width: 190)
                        SettingsValue(text: settings.idleDelayLabel)
                    }
                }

                SwitchRow(title: "Wait for media",
                          subtitle: "Step aside while video, music or a call is playing",
                          isOn: $settings.pauseForMedia,
                          tint: settings.accentPrimary)

                SwitchRow(title: "Cover every display",
                          subtitle: "Mirror the same face across connected screens",
                          isOn: $settings.showOnAllDisplays,
                          tint: settings.accentPrimary)
            }

            SettingsCard(title: "Startup") {
                SwitchRow(title: "Launch at login",
                          subtitle: "Start hidden in the menu bar",
                          isOn: Binding(get: { launchAtLogin },
                                        set: { value in
                                            launchAtLogin = value
                                            if !LaunchAtLogin.set(value) {
                                                launchAtLogin = LaunchAtLogin.isEnabled
                                            }
                                        }),
                          tint: settings.accentPrimary)

                SettingsRow(title: "Keyboard shortcut",
                            subtitle: "Works from any app, even while standby is showing") {
                    HStack(spacing: 8) {
                        ShortcutRecorder(settings: settings)
                        Button {
                            settings.hotKeyCode = 1
                            settings.hotKeyLabel = "S"
                            settings.hotKeyModifiers = HotKeyModifier.control | HotKeyModifier.option | HotKeyModifier.command
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 24, height: 24)
                                .background(Circle().fill(Color.primary.opacity(0.07)))
                                .overlay(Circle().strokeBorder(Color.primary.opacity(0.09), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .help("Reset the shortcut")
                    }
                }
            }
        }
    }

    // MARK: Appearance

    private func columnPicker(_ selection: Binding<ColumnKind>) -> some View {
        Picker("", selection: selection) {
            ForEach(ColumnKind.allCases) { kind in
                Text(kind.title).tag(kind)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 170)
    }

    private var appearanceContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsCard(title: "Colors") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Background")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    themeGrid
                    if settings.theme == .custom {
                        customBackgroundControls
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Accent")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    accentGrid
                    if settings.accent == .custom {
                        customAccentControls
                    }
                }
            }

            SettingsCard(title: "Display") {
                SettingsRow(title: "Layout",
                            subtitle: "Each column can show anything") {
                    Picker("", selection: Binding(
                        get: { settings.layout == .oneColumn ? 1 : 0 },
                        set: { settings.layout = $0 == 0 ? .twoColumn : .oneColumn }
                    )) {
                        Text("Two columns").tag(0)
                        Text("One column").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 220)
                }

                SettingsRow(title: settings.layout == .oneColumn ? "Column" : "Left column") {
                    columnPicker($settings.leftColumn)
                }

                if settings.layout != .oneColumn {
                    SettingsRow(title: "Right column") {
                        columnPicker($settings.rightColumn)
                    }
                }

                SettingsRow(title: "Widget size",
                            subtitle: "Fills the column at 100%; the clock, date and weather keep their own scale") {
                    HStack(spacing: 10) {
                        GlassSlider(value: $settings.widgetScale, range: 0.5...1.0, step: 0.05,
                                    tint: settings.accentPrimary)
                            .frame(width: 190)
                        SettingsValue(text: "\(Int((settings.widgetScale * 100).rounded()))%")
                    }
                }

                SettingsRow(title: "Dim after",
                            subtitle: "Slowly darken the face while nobody is there") {
                    HStack(spacing: 10) {
                        GlassSlider(value: $settings.dimAfterMinutes, range: 0...60, step: 1,
                                    tint: settings.accentPrimary)
                            .frame(width: 190)
                        SettingsValue(text: settings.dimAfterMinutes < 1 ? "Never" : "\(Int(settings.dimAfterMinutes)) min")
                    }
                }

                SwitchRow(title: "Burn-in protection",
                          subtitle: "Nudge the face a few pixels every half minute",
                          isOn: $settings.burnInShift,
                          tint: settings.accentPrimary)
            }
        }
    }

    private var themeGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80, maximum: 132), spacing: 10)], spacing: 10) {
            ForEach(Theme.allCases) { theme in
                Button {
                    settings.select(theme: theme)
                } label: {
                    VStack(spacing: 5) {
                        ZStack {
                            if theme == .custom {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                                Image(systemName: "eyedropper.halffull")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            } else {
                                LinearGradient(colors: theme.backgroundColors,
                                               startPoint: .topLeading,
                                               endPoint: .bottomTrailing)
                                if let blob = theme.blobColors.first {
                                    Circle()
                                        .fill(blob)
                                        .frame(width: 40, height: 40)
                                        .blur(radius: 11)
                                        .opacity(0.9)
                                        .offset(x: 24, y: 10)
                                }
                            }
                        }
                        .frame(height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(settings.theme == theme ? settings.accentPrimary : Color.primary.opacity(0.1),
                                              lineWidth: settings.theme == theme ? 2 : 1)
                        }

                        Text(theme.title)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(settings.theme == theme ? 0.92 : 0.5))
                            .lineLimit(1)
                    }
                }
                .buttonStyle(SpringPressStyle(scale: 0.94))
                .help(theme == .custom ? "Pick your own colours" : theme.title)
            }
        }
        .animation(.standBySpring, value: settings.theme)
    }

    private var accentGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 30, maximum: 44), spacing: 9)], spacing: 9) {
            ForEach(Accent.allCases) { accent in
                Button {
                    settings.select(accent: accent)
                } label: {
                    ZStack {
                        if accent == .custom {
                            Circle()
                                .fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .red],
                                                      center: .center))
                            Circle()
                                .fill(Color(hex: "111114"))
                                .padding(6)
                        } else {
                            Circle()
                                .fill(LinearGradient(colors: accent.clockColors,
                                                     startPoint: .topLeading,
                                                     endPoint: .bottomTrailing))
                        }
                        if settings.accent == accent {
                            Circle()
                                .strokeBorder(Color.primary.opacity(0.9), lineWidth: 2)
                                .padding(-3)
                        }
                    }
                    .frame(width: 26, height: 26)
                }
                .buttonStyle(SpringPressStyle(scale: 0.9))
                .help(accent == .custom ? "Pick your own accent" : accent.title)
            }
        }
        .animation(.standBySpring, value: settings.accent)
    }

    private var customBackgroundControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsRow(title: "Top color") {
                ColorPicker("Top color", selection: colorBinding(\.customBackgroundTop), supportsOpacity: false)
                    .labelsHidden()
            }
            SettingsRow(title: "Bottom color") {
                ColorPicker("Bottom color", selection: colorBinding(\.customBackgroundBottom), supportsOpacity: false)
                    .labelsHidden()
            }
            SettingsRow(title: "Glow", subtitle: "Soft light behind the clock") {
                ColorPicker("Glow", selection: colorBinding(\.customGlow), supportsOpacity: false)
                    .labelsHidden()
            }
        }
        .padding(.top, 2)
    }

    private var customAccentControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsRow(title: "Gradient start") {
                ColorPicker("Gradient start", selection: colorBinding(\.customAccentTop), supportsOpacity: false)
                    .labelsHidden()
            }
            SettingsRow(title: "Gradient end") {
                ColorPicker("Gradient end", selection: colorBinding(\.customAccentBottom), supportsOpacity: false)
                    .labelsHidden()
            }
        }
        .padding(.top, 2)
    }

    private func colorBinding(_ keyPath: ReferenceWritableKeyPath<AppSettings, String>) -> Binding<Color> {
        Binding(
            get: { Color(hex: settings[keyPath: keyPath]) },
            set: { settings[keyPath: keyPath] = $0.hexString }
        )
    }

    // MARK: Clock

    private var clockContent: some View {
        SettingsCard(title: "Face") {
            SettingsRow(title: "Style") {
                Picker("", selection: $settings.clockStyle) {
                    ForEach(ClockStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
            }

            SettingsRow(title: "Clock size") {
                HStack(spacing: 10) {
                    GlassSlider(value: $settings.clockScale, range: 0.7...1.3, step: 0.01,
                                tint: settings.accentPrimary)
                        .frame(width: 190)
                    SettingsValue(text: "\(Int((settings.clockScale * 100).rounded()))%")
                }
            }

            HStack(spacing: 24) {
                SwitchRow(title: "24-hour", isOn: $settings.use24Hour, tint: settings.accentPrimary)
                SwitchRow(title: "Seconds", isOn: $settings.showSeconds, tint: settings.accentPrimary)
            }

            HStack(spacing: 24) {
                SwitchRow(title: "Blinking colon", isOn: $settings.showBlinkingColon, tint: settings.accentPrimary)
                SwitchRow(title: "Date line", isOn: $settings.showDate, tint: settings.accentPrimary)
            }

            SwitchRow(title: "Wake hint",
                      subtitle: "Show the shortcut along the bottom of the face",
                      isOn: $settings.showHint,
                      tint: settings.accentPrimary)
        }
    }

    // MARK: Typography

    private var typographyContent: some View {
        SettingsCard(title: "Type") {
            SettingsRow(title: "Font",
                        subtitle: "Applies to the clock, the date line and the dial numerals") {
                Picker("", selection: $settings.clockFont) {
                    ForEach(ClockFont.allCases) { font in
                        Text(font.title).tag(font)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 260)
            }

            SettingsRow(title: "Weight") {
                Picker("", selection: $settings.clockWeight) {
                    ForEach(ClockWeight.allCases) { weight in
                        Text(weight.title).tag(weight)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 148)
            }

            SettingsRow(title: "Letter spacing",
                        subtitle: "Negative values tighten the numerals") {
                HStack(spacing: 10) {
                    GlassSlider(value: $settings.letterSpacing, range: -0.08...0.06, step: 0.005,
                                tint: settings.accentPrimary)
                        .frame(width: 180)
                    SettingsValue(text: String(format: "%.1f", settings.letterSpacing * 100))
                }
            }

            SwitchRow(title: "Tabular digits",
                      subtitle: "Give every numeral the same width so the clock does not shift",
                      isOn: $settings.tabularDigits,
                      tint: settings.accentPrimary)

            SettingsRow(title: "Date size") {
                HStack(spacing: 10) {
                    GlassSlider(value: $settings.dateTextScale, range: 0.7...1.6, step: 0.05,
                                tint: settings.accentPrimary)
                        .frame(width: 190)
                    SettingsValue(text: "\(Int((settings.dateTextScale * 100).rounded()))%")
                }
            }

            SettingsRow(title: "Panel size") {
                HStack(spacing: 10) {
                    GlassSlider(value: $settings.panelTextScale, range: 0.8...1.2, step: 0.05,
                                tint: settings.accentPrimary)
                        .frame(width: 190)
                    SettingsValue(text: "\(Int((settings.panelTextScale * 100).rounded()))%")
                }
            }
        }
    }

    // MARK: Widgets

    private var widgetsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsCard(title: "Weather") {
                SwitchRow(title: "Use my location",
                          subtitle: "Asks macOS for the weather where you are",
                          isOn: $settings.weatherUseLocation,
                          tint: settings.accentPrimary)

                if settings.weatherUseLocation {
                    SettingsRow(title: "Location", subtitle: locationSubtitle) {
                        if location.status == .denied || location.status == .restricted {
                            Button("Open Settings") { location.openPrivacySettings() }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        } else {
                            Text(location.placeName ?? "Finding…")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    SettingsRow(title: "City",
                                subtitle: "Place a Weather column in Appearance") {
                        TextField("City", text: $settings.weatherCity)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 160)
                    }
                }

                SettingsRow(title: "Units") {
                    Picker("", selection: $settings.weatherUnit) {
                        Text("Celsius").tag(WeatherUnit.celsius)
                        Text("Fahrenheit").tag(WeatherUnit.fahrenheit)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 200)
                }

                SettingsRow(title: "Now", subtitle: "Live from Open-Meteo") {
                    Text(weatherStatus)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(widgetService.weather == nil ? Color.secondary : Color.primary)
                        .lineLimit(1)
                }
            }

            SettingsCard(title: "Photos") {
                SettingsRow(title: "Library",
                            subtitle: settings.photosSelection.isEmpty
                                ? "Choose photos from the Photos app"
                                : "\(settings.photosSelection.count) selected · rotating through them") {
                    Button("Choose Photos…") { showingPhotos = true }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }
        }
    }

    private var weatherKey: String {
        if settings.weatherUseLocation, let coordinate = location.coordinate {
            return "\(WeatherSource.coordinate(latitude: coordinate.latitude, longitude: coordinate.longitude, label: "").cacheKey)|\(settings.weatherUnit.rawValue)"
        }
        if settings.weatherUseLocation {
            return "pending-location|\(settings.weatherUnit.rawValue)"
        }
        return "\(WeatherSource.city(settings.weatherCity).cacheKey)|\(settings.weatherUnit.rawValue)"
    }

    private var locationSubtitle: String {
        switch location.status {
        case .denied, .restricted:
            return "Allow access in System Settings → Privacy & Security → Location Services"
        case .notDetermined:
            return "Waiting for permission…"
        default:
            return location.placeName ?? "Finding your location…"
        }
    }

    private var weatherStatus: String {
        if settings.weatherUseLocation, location.coordinate == nil {
            return location.status == .denied || location.status == .restricted
                ? "Location access is off"
                : "Finding your location…"
        }
        if widgetService.sourceKey == weatherKey, let reading = widgetService.weather {
            return "\(reading.temperature)\(settings.weatherUnit.short) · \(WeatherStyle.condition(reading.code))"
        }
        return widgetService.weatherMessage ?? "Fetching…"
    }

    // MARK: About

    private var aboutContent: some View {
        SettingsCard(title: "DeskDock") {
            SettingsRow(title: "Version") {
                Text(AppInfo.version)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            SettingsRow(title: "System") {
                Text(Machine.macOSVersion)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            SettingsRow(title: "Settings file",
                        subtitle: "Every preference lives in one JSON file") {
                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([AppSettings.settingsURL])
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            SettingsRow(title: "Reset to Defaults",
                        subtitle: "Restores every option on every pane") {
                Button("Reset") {
                    settings.resetToDefaults()
                    launchAtLogin = LaunchAtLogin.isEnabled
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }
}

// MARK: - Sidebar row

private struct SidebarButton: View {
    let section: SettingsSection
    let isSelected: Bool
    let tint: Color
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: section.symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 17)
                    .foregroundStyle(isSelected ? tint : Color.secondary)
                Text(section.title)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 9)
            .frame(height: 31)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(background)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SpringPressStyle(scale: 0.98))
        .onHover { hovering = $0 }
    }

    private var background: Color {
        if isSelected { return tint.opacity(0.16) }
        return hovering ? Color.primary.opacity(0.05) : Color.clear
    }
}

// MARK: - Shortcut recorder

struct ShortcutRecorder: View {
    @ObservedObject var settings: AppSettings

    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button {
            recording ? stopRecording() : startRecording()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: recording ? "record.circle" : "command")
                    .font(.system(size: 10, weight: .semibold))
                Text(recording ? "Press keys…" : settings.shortcutDescription)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(recording ? settings.accentPrimary : Color.primary.opacity(0.85))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule(style: .continuous).fill(Color.primary.opacity(recording ? 0.14 : 0.07)))
            .overlay(Capsule(style: .continuous).strokeBorder(Color.primary.opacity(0.11), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        recording = false
    }

    private func handle(_ event: NSEvent) {
        if event.keyCode == 53 {
            stopRecording()
            return
        }

        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        var modifiers = 0
        if flags.contains(.command) { modifiers |= HotKeyModifier.command }
        if flags.contains(.option) { modifiers |= HotKeyModifier.option }
        if flags.contains(.control) { modifiers |= HotKeyModifier.control }
        if flags.contains(.shift) { modifiers |= HotKeyModifier.shift }

        let required = HotKeyModifier.command | HotKeyModifier.option | HotKeyModifier.control
        guard modifiers & required != 0 else {
            NSSound.beep()
            return
        }

        let label = keyLabel(for: event)
        guard !label.isEmpty else {
            NSSound.beep()
            return
        }

        settings.hotKeyCode = Int(event.keyCode)
        settings.hotKeyModifiers = modifiers
        settings.hotKeyLabel = label
        stopRecording()
    }

    private func keyLabel(for event: NSEvent) -> String {
        switch event.keyCode {
        case 49: return "Space"
        case 36: return "Return"
        case 48: return "Tab"
        case 123: return "←"
        case 124: return "→"
        case 125: return "↓"
        case 126: return "↑"
        case 51: return "⌫"
        default: break
        }
        guard let characters = event.charactersIgnoringModifiers, !characters.isEmpty else { return "" }
        return characters.uppercased()
    }
}
