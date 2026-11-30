import AppKit
import SwiftUI

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }
}

@MainActor
enum DeskDockTool {
    static let usage = """
    DeskDock — a full-screen clock face for an idle Mac

    Usage:
      DeskDock                                run in the menu bar
      DeskDock --render --out <file.png>      render the face to a PNG
          [--theme nebula] [--accent aqua] [--layout twoColumn|oneColumn]
          [--left time|date|weather|calendar|batteries|photos|storage|year|system]
          [--right time|date|weather|calendar|batteries|photos|storage|year|system]
          [--clock digital|analog] [--font rounded|standard|serif|monospaced]
          [--weight light|regular|medium|semibold|bold|heavy|black]
          [--spacing -0.04] [--tabular] [--date-size 1.2] [--panel-size 1.1]
          [--bg-top 1B1030 --bg-bottom 05030A --glow 7B2FFF]
          [--accent-top 6FE9FF --accent-bottom 0A84FF]
          [--time HH:mm] [--width 1920] [--height 1200]
          [--widget-demo] [--light]
          [--section general|appearance|clock|typography|widgets|about]
      DeskDock --make-icon --out <file.png>   draw the 1024 px app icon
      DeskDock --render-settings --out <f.png> render the settings window
      DeskDock --self-test                    check idle, power, display and rendering
      DeskDock --weather [city] [--unit celsius|fahrenheit]
                                             fetch the current conditions and print them
      DeskDock --version                      print the version
    """

    static func run(_ arguments: [String]) {
        guard let mode = arguments.first else { return }
        let options = parse(arguments)

        switch mode {
        case "--render":
            render(options)
        case "--make-icon":
            makeIcon(options)
        case "--render-settings":
            renderSettings(options)
        case "--self-test":
            selfTest()
        case "--weather":
            weatherTest(options)
        case "--version":
            print("DeskDock \(AppInfo.version)")
        default:
            print(usage)
        }
    }

    // MARK: - Weather check

    private static func weatherTest(_ options: [String: String]) {
        let city = (options["--weather"]?.isEmpty == false ? options["--weather"]! : "Cupertino")
        let unit = options["--unit"].flatMap(WeatherUnit.init(rawValue:)) ?? .celsius
        Task { @MainActor in
            WidgetService.shared.refreshWeather(source: .city(city), unit: unit, force: true)
            for _ in 0..<60 {
                try? await Task.sleep(nanoseconds: 250_000_000)
                if WidgetService.shared.weather != nil { break }
            }
            if let reading = WidgetService.shared.weather {
                print("weather: \(reading.temperature)\(unit.short) H:\(reading.high)° L:\(reading.low)° code:\(reading.code)")
            } else {
                print("weather: unavailable (\(WidgetService.shared.weatherMessage ?? "no message"))")
            }
            exit(0)
        }
        RunLoop.main.run()
    }

    // MARK: - Options

    private static func parse(_ arguments: [String]) -> [String: String] {
        var result: [String: String] = [:]
        var index = 0
        while index < arguments.count {
            let key = arguments[index]
            guard key.hasPrefix("--") else {
                index += 1
                continue
            }
            if index + 1 < arguments.count && !arguments[index + 1].hasPrefix("--") {
                result[key] = arguments[index + 1]
                index += 2
            } else {
                result[key] = ""
                index += 1
            }
        }
        return result
    }

    // MARK: - Render

    private static func render(_ options: [String: String]) {
        let width = Double(options["--width"] ?? "") ?? 1920
        let height = Double(options["--height"] ?? "") ?? 1200
        guard let output = options["--out"], !output.isEmpty else {
            print("DeskDock: --render needs --out <file.png>")
            return
        }

        let settings = AppSettings(load: false)
        settings.savesToDisk = false
        if let theme = options["--theme"].flatMap(Theme.init(rawValue:)) { settings.theme = theme }
        if let accent = options["--accent"].flatMap(Accent.init(rawValue:)) { settings.accent = accent }
        if let layout = options["--layout"].flatMap(StandbyLayout.init(rawValue:)) { settings.layout = layout }
        if let left = options["--left"].flatMap(ColumnKind.init(rawValue:)) { settings.leftColumn = left }
        if let right = options["--right"].flatMap(ColumnKind.init(rawValue:)) { settings.rightColumn = right }
        if let style = options["--clock"].flatMap(ClockStyle.init(rawValue:)) { settings.clockStyle = style }
        if let font = options["--font"].flatMap(ClockFont.init(rawValue:)) { settings.clockFont = font }
        if let weight = options["--weight"].flatMap(ClockWeight.init(rawValue:)) { settings.clockWeight = weight }
        if let spacing = options["--spacing"].flatMap(Double.init) { settings.letterSpacing = spacing }
        if let dateSize = options["--date-size"].flatMap(Double.init) { settings.dateTextScale = dateSize }
        if let panelSize = options["--panel-size"].flatMap(Double.init) { settings.panelTextScale = panelSize }
        if options["--tabular"] != nil { settings.tabularDigits = true }
        applyCustomColors(options, to: settings)
        if options["--widget-demo"] != nil { enableDemoWidgets(settings) }

        let date = options["--time"].flatMap(time(from:)) ?? Date()
        let content = StandbyRootView(settings: settings, startedAt: Date(), frozenDate: date)
            .frame(width: width, height: height)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        renderer.isOpaque = true

        guard let image = renderer.nsImage else {
            print("DeskDock: the face could not be rendered")
            return
        }
        write(image, to: output)
    }

    private static func renderSettings(_ options: [String: String]) {
        guard let output = options["--out"], !output.isEmpty else {
            print("DeskDock: --render-settings needs --out <file.png>")
            return
        }
        let width = Double(options["--width"] ?? "") ?? 820
        let height = Double(options["--height"] ?? "") ?? 1900
        let settings = AppSettings(load: false)
        settings.savesToDisk = false
        if let theme = options["--theme"].flatMap(Theme.init(rawValue:)) { settings.theme = theme }
        if let accent = options["--accent"].flatMap(Accent.init(rawValue:)) { settings.accent = accent }
        applyCustomColors(options, to: settings)
        if options["--widget-demo"] != nil { enableDemoWidgets(settings) }
        let scheme: ColorScheme = options["--light"] != nil ? .light : .dark

        let requestedSection = options["--section"].flatMap(SettingsSection.init(rawValue:))
        let content = SettingsContent(settings: settings, onShow: {}, scrollable: false, section: requestedSection)
            .padding(EdgeInsets(top: 36, leading: 36, bottom: 30, trailing: 36))
            .frame(width: width, alignment: .top)
            .frame(minHeight: height, alignment: .top)
            .background(SettingsBackdrop(accent: settings.accentPrimary, opaque: true))
            .environment(\.colorScheme, scheme)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        renderer.isOpaque = true
        guard let image = renderer.nsImage else {
            print("DeskDock: the settings window could not be rendered")
            return
        }
        write(image, to: output)
    }

    private static func enableDemoWidgets(_ settings: AppSettings) {
        settings.showBatteriesWidget = true
        settings.showWeatherWidget = true

        WidgetService.shared.loadDemo(unit: settings.weatherUnit)
    }

    private static func applyCustomColors(_ options: [String: String], to settings: AppSettings) {
        if let top = options["--bg-top"] { settings.theme = .custom; settings.customBackgroundTop = top }
        if let bottom = options["--bg-bottom"] { settings.theme = .custom; settings.customBackgroundBottom = bottom }
        if let glow = options["--glow"] { settings.theme = .custom; settings.customGlow = glow }
        if let top = options["--accent-top"] { settings.accent = .custom; settings.customAccentTop = top }
        if let bottom = options["--accent-bottom"] { settings.accent = .custom; settings.customAccentBottom = bottom }
    }

    private static func time(from text: String) -> Date? {
        let pieces = text.split(separator: ":")
        guard pieces.count == 2,
              let hour = Int(pieces[0]),
              let minute = Int(pieces[1]),
              (0..<24).contains(hour),
              (0..<60).contains(minute) else { return nil }
        return Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date())
    }

    private static func write(_ image: NSImage, to path: String) {
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            print("DeskDock: could not encode PNG")
            return
        }
        let url = URL(fileURLWithPath: path)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try png.write(to: url)
            print("DeskDock: wrote \(url.path)")
        } catch {
            print("DeskDock: could not write \(path): \(error.localizedDescription)")
        }
    }

    // MARK: - Icon

    private static func makeIcon(_ options: [String: String]) {
        let output = options["--out"] ?? options["--make-icon"] ?? "icon-1024.png"
        let side: CGFloat = 1024

        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil,
                                            pixelsWide: Int(side),
                                            pixelsHigh: Int(side),
                                            bitsPerSample: 8,
                                            samplesPerPixel: 4,
                                            hasAlpha: true,
                                            isPlanar: false,
                                            colorSpaceName: .deviceRGB,
                                            bytesPerRow: 0,
                                            bitsPerPixel: 0),
              let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else {
            print("DeskDock: could not create an icon canvas")
            return
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics

        let canvas = NSRect(x: 0, y: 0, width: side, height: side)
        NSColor.clear.setFill()
        canvas.fill()

        let body = canvas.insetBy(dx: 88, dy: 88)
        let squircle = NSBezierPath(roundedRect: body, xRadius: 210, yRadius: 210)

        NSGraphicsContext.saveGraphicsState()
        squircle.addClip()
        NSGradient(starting: NSColor(srgbRed: 0.045, green: 0.05, blue: 0.08, alpha: 1),
                   ending: NSColor(srgbRed: 0.105, green: 0.12, blue: 0.175, alpha: 1))?
            .draw(in: squircle, angle: -65)

        if let glow = NSGradient(colors: [
            NSColor(srgbRed: 0.12, green: 0.62, blue: 1.0, alpha: 0.5),
            NSColor(srgbRed: 0.32, green: 0.16, blue: 1.0, alpha: 0.22),
            NSColor.clear
        ]) {
            let glowRect = NSRect(x: body.minX - 240, y: body.minY - 300,
                                  width: body.width + 480, height: body.height + 600)
            glow.draw(in: NSBezierPath(ovalIn: glowRect),
                      relativeCenterPosition: NSPoint(x: -0.3, y: 0.32))
        }

        let center = NSPoint(x: body.midX, y: body.midY)
        let radius = body.width * 0.345

        let rim = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius,
                                             width: radius * 2, height: radius * 2))
        rim.lineWidth = 5
        NSColor(white: 1, alpha: 0.14).setStroke()
        rim.stroke()

        for index in 0..<60 {
            let degrees = CGFloat(index) * 6
            let isHourTick = index % 5 == 0
            let outer = iconPoint(center, radius - 8, degrees)
            let inner = iconPoint(center, radius - (isHourTick ? 46 : 26), degrees)
            let tick = NSBezierPath()
            tick.move(to: outer)
            tick.line(to: inner)
            tick.lineWidth = isHourTick ? 9 : 4
            tick.lineCapStyle = .round
            NSColor(white: 1, alpha: isHourTick ? 0.55 : 0.22).setStroke()
            tick.stroke()
        }

        iconHand(center: center, radius: radius * 0.44, degrees: 305, width: 30,
                 color: NSColor(white: 1, alpha: 0.95))
        iconHand(center: center, radius: radius * 0.66, degrees: 62, width: 22,
                 color: NSColor(white: 1, alpha: 0.95))
        iconHand(center: center, radius: radius * 0.74, degrees: 200, width: 6,
                 color: NSColor(srgbRed: 0.36, green: 0.85, blue: 1, alpha: 1))

        let hub = NSBezierPath(ovalIn: NSRect(x: center.x - 20, y: center.y - 20, width: 40, height: 40))
        NSColor(srgbRed: 0.36, green: 0.85, blue: 1, alpha: 1).setFill()
        hub.fill()

        let hubInner = NSBezierPath(ovalIn: NSRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
        NSColor(white: 1, alpha: 0.95).setFill()
        hubInner.fill()

        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.restoreGraphicsState()

        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            print("DeskDock: could not encode the icon")
            return
        }
        let url = URL(fileURLWithPath: output)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try png.write(to: url)
            print("DeskDock: wrote \(url.path)")
        } catch {
            print("DeskDock: could not write the icon: \(error.localizedDescription)")
        }
    }

    private static func iconPoint(_ center: NSPoint, _ radius: CGFloat, _ degrees: CGFloat) -> NSPoint {
        let radians = (degrees - 90) * .pi / 180
        return NSPoint(x: center.x + cos(radians) * radius,
                       y: center.y + sin(radians) * radius)
    }

    private static func iconHand(center: NSPoint, radius: CGFloat, degrees: CGFloat, width: CGFloat, color: NSColor) {
        let line = NSBezierPath()
        line.move(to: center)
        line.line(to: iconPoint(center, radius, degrees))
        line.lineWidth = width
        line.lineCapStyle = .round
        color.setStroke()
        line.stroke()
    }

    // MARK: - Self test

    private static func selfTest() {
        print("DeskDock \(AppInfo.version)")
        print("system: \(Machine.macOSVersion) · \(Machine.model) · \(Machine.chip) · \(Machine.cores) cores · \(Machine.memoryGB) GB")

        let idle = Activity.secondsSinceLastInput()
        print(String(format: "idle: %.1f s since last input", idle))

        let power = PowerReader.read()
        if power.hasBattery {
            print("power: \(power.percentage)% · charging: \(power.isCharging) · plugged in: \(power.pluggedIn)")
        } else {
            print("power: desktop, connected to power")
        }

        let storage = StorageReader.read()
        print("storage: \(Formatters.bytes(storage.freeBytes)) free of \(Formatters.bytes(storage.totalBytes))")

        let media = MediaActivity.current(maxAge: 0)
        if media.isPlaying {
            print("media: playing (\(media.sources.joined(separator: ", ")))")
        } else {
            print("media: idle")
        }
        let mediaChecks = [
            MediaActivity.countsAsPlayback("PreventUserIdleDisplaySleep") == true,
            MediaActivity.countsAsPlayback("PreventUserIdleSystemSleep") == false,
            MediaActivity.countsAsPlayback("UserIsActive") == false
        ]
        if mediaChecks.allSatisfy({ $0 }) {
            print("media logic: ok")
        } else {
            print("media logic: FAILED")
            exit(1)
        }

        let settings = AppSettings(load: false)
        settings.savesToDisk = false
        let content = StandbyRootView(settings: settings, frozenDate: Date())
            .frame(width: 1280, height: 800)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 0.5
        if let image = renderer.nsImage {
            print("face render: ok (\(Int(image.size.width))×\(Int(image.size.height)) px)")
        } else {
            print("face render: FAILED")
            exit(1)
        }

        let dismissChecks = [
            StandbyTiming.shouldDismiss(idle: 0.1, sincePresentation: 0.25) == false,
            StandbyTiming.shouldDismiss(idle: 0.05, sincePresentation: 1.0) == true,
            StandbyTiming.shouldDismiss(idle: 5.0, sincePresentation: 1.0) == false,
            StandbyTiming.shouldDismiss(idle: 0.35, sincePresentation: 0.5) == false,
            StandbyTiming.shouldDismiss(idle: 0.1, sincePresentation: 0.6) == true
        ]
        if dismissChecks.allSatisfy({ $0 }) {
            print("dismiss logic: ok")
        } else {
            print("dismiss logic: FAILED")
            exit(1)
        }

        let hotKey = HotKey {}
        hotKey.register(keyCode: settings.hotKeyCode, modifiers: settings.hotKeyModifiers)
        print("shortcut: \(settings.shortcutDescription)")
        hotKey.unregister()

        checkMainWindow(settings: settings)

        print("settings path: \(AppSettings.settingsURL.path)")
        print("self-test: ok")
    }

    private static func checkMainWindow(settings: AppSettings) {
        let controller = MainWindowController(settings: settings, onShow: {})
        guard let window = controller.window else {
            print("window: FAILED to create")
            exit(1)
        }

        let borderless = window.styleMask.contains(.borderless)
        let resizable = window.styleMask.contains(.resizable)
        print("window: borderless=\(borderless) resizable=\(resizable) canBecomeKey=\(window.canBecomeKey) size=\(Int(window.frame.width))×\(Int(window.frame.height))")

        guard let screen = window.screen ?? NSScreen.main else {
            print("window fill: FAILED, no screen")
            window.close()
            return
        }
        let visible = screen.visibleFrame
        let original = window.frame

        controller.toggleExpanded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let filled = abs(window.frame.width - visible.width) < 2
            && abs(window.frame.height - visible.height) < 2
            && abs(window.frame.minX - visible.minX) < 2
            && abs(window.frame.minY - visible.minY) < 2
        print("window fill desktop: \(filled && controller.isExpanded)")

        controller.toggleExpanded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let restored = abs(window.frame.width - original.width) < 2
            && abs(window.frame.height - original.height) < 2
        print("window restore: \(restored && !controller.isExpanded)")

        controller.closeWindow()
        print("window close: \(!window.isVisible)")
        controller.show()
        print("window reopen: \(window.isVisible)")
        window.close()
    }
}
