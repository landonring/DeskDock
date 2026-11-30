import SwiftUI

// MARK: - Root

struct StandbyRootView: View {
    @ObservedObject var settings: AppSettings
    var startedAt: Date = Date()
    var frozenDate: Date? = nil
    var showsHint: Bool = true

    @State private var appeared = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                StandbyBackground(colors: settings.backgroundColors,
                                  glow: settings.glowColors,
                                  isFlat: settings.isFlatBackground)
                driftingContent(size: geometry.size)
                if showsHint && settings.showHint && settings.layout != .minimal {
                    StandbyHint(settings: settings)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .padding(.bottom, max(22, geometry.size.height * 0.028))
                }
                if settings.dimAfterMinutes > 0 {
                    DimOverlay(startedAt: startedAt, afterMinutes: settings.dimAfterMinutes)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .opacity(showsFullOpacity ? 1 : 0)
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
        .onAppear {
            guard frozenDate == nil else { return }
            withAnimation(.easeOut(duration: 0.55)) { appeared = true }
        }
    }

    private var showsFullOpacity: Bool {
        frozenDate != nil || appeared
    }

    // MARK: Content

    @ViewBuilder
    private func driftingContent(size: CGSize) -> some View {
        if settings.burnInShift {
            TimelineView(.periodic(from: startedAt, by: 15)) { context in
                content(size: size)
                    .offset(burnOffset(at: context.date))
            }
        } else {
            content(size: size)
        }
    }

    private func burnOffset(at date: Date) -> CGSize {
        let elapsed = date.timeIntervalSince(startedAt)
        // Whole-point offsets keep glyphs on the pixel grid; fractional drift softens text.
        return CGSize(width: (sin(elapsed / 37) * 7).rounded(),
                      height: (cos(elapsed / 53) * 5).rounded())
    }

    @ViewBuilder
    private func content(size: CGSize) -> some View {
        switch settings.layout {
        case .twoColumn, .oneColumn: columnsContent(size: size)
        case .hero: heroContent(size: size)
        case .stacked: stackedContent(size: size)
        case .minimal: minimalContent(size: size)
        }
    }

    private func columnsContent(size: CGSize) -> some View {
        StandbyColumnsView(settings: settings, frozenDate: frozenDate)
    }

    private func heroContent(size: CGSize) -> some View {
        let horizontalPadding = max(44, size.width * 0.038)
        let verticalPadding = max(38, size.height * 0.05)
        let panelWidth = min(470, size.width * 0.34)
        let clockWidth = size.width - horizontalPadding * 2 - (hasPanels ? panelWidth + 44 : 0)
        let ratio: CGFloat = settings.showSeconds ? 3.2 : 2.65
        let fontFactor: CGFloat = hasWidgets ? 0.31 : 0.36
        let dialFactor: CGFloat = hasWidgets ? 0.50 : 0.56
        let fontSize = min(size.height * fontFactor, clockWidth / ratio) * settings.clockScale
        let dialSize = min(clockWidth, size.height * dialFactor) * settings.clockScale

        return HStack(alignment: .center, spacing: 44) {
            VStack(alignment: .leading, spacing: 26) {
                ClockBlock(settings: settings,
                           fontSize: fontSize,
                           dialSize: dialSize,
                           frozenDate: frozenDate)
                if hasWidgets {
                    WidgetStrip(settings: settings)
                }
            }
            .frame(width: max(120, clockWidth), alignment: .leading)

            if hasPanels {
                panelColumn
                    .frame(width: panelWidth)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
    }

    private func stackedContent(size: CGSize) -> some View {
        let horizontalPadding = max(40, size.width * 0.05)
        let contentWidth = min(size.width - horizontalPadding * 2, 1500)
        let ratio: CGFloat = settings.showSeconds ? 3.2 : 2.65
        let fontFactor: CGFloat = hasWidgets ? 0.26 : 0.3
        let dialFactor: CGFloat = hasWidgets ? 0.34 : 0.4
        let fontSize = min(size.height * fontFactor, contentWidth / ratio) * settings.clockScale
        let dialSize = min(size.height * dialFactor, size.width * 0.34) * settings.clockScale

        return VStack(spacing: 30) {
            ClockBlock(settings: settings,
                       fontSize: fontSize,
                       dialSize: dialSize,
                       alignment: .center,
                       frozenDate: frozenDate)
                .frame(maxWidth: .infinity)

            if hasWidgets {
                WidgetStrip(settings: settings, alignment: .center)
            }

            if hasPanels {
                compactPanels(size: size)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, max(36, size.height * 0.05))
    }

    private func minimalContent(size: CGSize) -> some View {
        let ratio: CGFloat = settings.showSeconds ? 3.2 : 2.65
        let fontSize = min(size.height * 0.38, (size.width * 0.86) / ratio) * settings.clockScale
        let dialSize = min(size.height * 0.62, size.width * 0.5) * settings.clockScale

        return ClockBlock(settings: settings,
                          fontSize: fontSize,
                          dialSize: dialSize,
                          alignment: .center,
                          frozenDate: frozenDate)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, max(40, size.width * 0.05))
    }

    // MARK: Panels

    private var showsBatteryPanel: Bool {
        settings.showBattery && !settings.showBatteriesWidget
    }

    private var hasSmallPanels: Bool {
        showsBatteryPanel || settings.showStorage || settings.showYear || settings.showMachine
    }

    private var hasPanels: Bool {
        settings.showCalendar || hasSmallPanels
    }

    private var hasWidgets: Bool {
        settings.showBatteriesWidget || settings.showWeatherWidget
    }

    private var panelColumn: some View {
        VStack(alignment: .leading, spacing: 18) {
            if settings.showCalendar {
                CalendarCard(settings: settings, frozenDate: frozenDate)
            }
            if hasSmallPanels {
                smallPanelRows
            }
        }
    }

    private var smallPanelRows: some View {
        VStack(spacing: 18) {
            if showsBatteryPanel {
                HStack(spacing: 18) {
                    BatteryCard(settings: settings)
                    if settings.showStorage {
                        StorageCard(settings: settings)
                    }
                }
                if settings.showYear || settings.showMachine {
                    HStack(spacing: 18) {
                        if settings.showYear {
                            YearCard(settings: settings)
                        }
                        if settings.showMachine {
                            MachineCard(settings: settings)
                        }
                    }
                }
            } else {
                if settings.showStorage && settings.showYear {
                    HStack(spacing: 18) {
                        StorageCard(settings: settings)
                        YearCard(settings: settings)
                    }
                } else if settings.showStorage {
                    StorageCard(settings: settings)
                        .frame(maxWidth: .infinity)
                } else if settings.showYear {
                    YearCard(settings: settings)
                        .frame(maxWidth: .infinity)
                }
                if settings.showMachine {
                    MachineCard(settings: settings)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func compactPanels(size: CGSize) -> some View {
        HStack(alignment: .top, spacing: 18) {
            if settings.showCalendar {
                CalendarCard(settings: settings, frozenDate: frozenDate)
                    .frame(width: min(430, size.width * 0.32))
            }
            if hasSmallPanels {
                smallPanelRows
            }
        }
        .frame(maxWidth: 940)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Hint

struct StandbyHint: View {
    let settings: AppSettings

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(settings.accentPrimary)
                .frame(width: 5, height: 5)
                .opacity(0.8)
            Text("Move the mouse or press any key to wake")
            Text("·")
                .opacity(0.35)
            Text(settings.shortcutDescription)
            Text("toggles")
                .opacity(0.55)
        }
        .font(.system(size: 12, weight: .medium, design: .rounded))
        .foregroundStyle(Color.white.opacity(0.4))
        .lineLimit(1)
    }
}

// MARK: - Background

struct StandbyBackground: View {
    var colors: [Color]
    var glow: [Color]
    var isFlat: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black
                if !isFlat {
                    LinearGradient(colors: colors,
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                    blobs(in: geometry.size)
                    RadialGradient(colors: [Color.white.opacity(0.055), Color.clear],
                                   center: .top,
                                   startRadius: 0,
                                   endRadius: geometry.size.height * 0.75)
                    RadialGradient(colors: [Color.clear, Color.black.opacity(0.5)],
                                   center: .center,
                                   startRadius: geometry.size.height * 0.28,
                                   endRadius: geometry.size.height * 0.9)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func blobs(in size: CGSize) -> some View {
        let colors = glow
        if !colors.isEmpty {
            ZStack {
                ForEach(Array(colors.enumerated()), id: \.offset) { index, color in
                    Circle()
                        .fill(color)
                        .frame(width: size.height * 0.85, height: size.height * 0.85)
                        .blur(radius: size.height * 0.17)
                        .opacity(0.34)
                        .offset(x: blobX(index, size), y: blobY(index, size))
                }
            }
            .opacity(0.9)
        }
    }

    private func blobX(_ index: Int, _ size: CGSize) -> CGFloat {
        let positions: [CGFloat] = [-0.28, 0.34, -0.02]
        let x = positions[index % positions.count]
        return size.width * x
    }

    private func blobY(_ index: Int, _ size: CGSize) -> CGFloat {
        let positions: [CGFloat] = [-0.3, 0.24, 0.4]
        let y = positions[index % positions.count]
        return size.height * y
    }
}

// MARK: - Dim

struct DimOverlay: View {
    let startedAt: Date
    let afterMinutes: Double

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: 5)) { context in
            let elapsedMinutes = context.date.timeIntervalSince(startedAt) / 60
            let ramp = max(0, min(1, (elapsedMinutes - afterMinutes) / 4))
            Color.black
                .opacity(ramp * 0.55)
                .allowsHitTesting(false)
        }
    }
}
