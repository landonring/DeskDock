import SwiftUI
import AppKit

// MARK: - Column kinds

enum ColumnKind: String, CaseIterable, Identifiable, Codable {
    case time
    case date
    case weather
    case calendar
    case batteries
    case photos
    case storage
    case year
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .time: return "Time"
        case .date: return "Date"
        case .weather: return "Weather"
        case .calendar: return "Calendar"
        case .batteries: return "Batteries"
        case .photos: return "Photos"
        case .storage: return "Storage"
        case .year: return "Year progress"
        case .system: return "System"
        }
    }

    var symbol: String {
        switch self {
        case .time: return "clock"
        case .date: return "calendar"
        case .weather: return "cloud.sun"
        case .calendar: return "calendar.badge.clock"
        case .batteries: return "battery.75"
        case .photos: return "photo"
        case .storage: return "internaldrive"
        case .year: return "chart.pie"
        case .system: return "cpu"
        }
    }

    /// Older files may still name a removed column; fall back rather than losing every setting.
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = ColumnKind(rawValue: raw) ?? .time
    }
}

// MARK: - Layout

struct StandbyColumnsView: View {
    @ObservedObject var settings: AppSettings
    var frozenDate: Date?

    var body: some View {
        GeometryReader { geometry in
            let horizontal = max(48, geometry.size.width * 0.05)
            let vertical = max(40, geometry.size.height * 0.05)
            let gutter = max(32, geometry.size.width * 0.035)

            let showsTimeDate = !(settings.layout == .twoColumn
                && (settings.leftColumn == .date || settings.rightColumn == .date))

            if settings.layout == .oneColumn {
                ColumnSlot(kind: settings.leftColumn, settings: settings, frozenDate: frozenDate)
                    .frame(maxWidth: min(880, geometry.size.width - horizontal * 2),
                           maxHeight: geometry.size.height - vertical * 2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, vertical)
            } else {
                let available = geometry.size.width - horizontal * 2 - gutter
                let leftWidth = available * 0.57
                let rightWidth = available - leftWidth
                HStack(alignment: .center, spacing: gutter) {
                    ColumnSlot(kind: settings.leftColumn, settings: settings, frozenDate: frozenDate,
                               showsTimeDate: showsTimeDate)
                        .frame(width: leftWidth)
                    ColumnSlot(kind: settings.rightColumn, settings: settings, frozenDate: frozenDate,
                               showsTimeDate: showsTimeDate)
                        .frame(width: rightWidth)
                }
                .padding(EdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal))
            }
        }
    }
}

private struct ColumnSlot: View {
    let kind: ColumnKind
    @ObservedObject var settings: AppSettings
    var frozenDate: Date? = nil
    var showsTimeDate: Bool = true

    var body: some View {
        GeometryReader { geometry in
            content(size: geometry.size)
                .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func content(size: CGSize) -> some View {
        switch kind {
        case .time:
            TimeColumn(settings: settings, showsDate: showsTimeDate, frozenDate: frozenDate)
        case .date:
            DateColumn(settings: settings, frozenDate: frozenDate)
        case .weather:
            WeatherColumn(settings: settings)
        case .calendar:
            columnCard(CalendarCard(settings: settings, frozenDate: frozenDate), baseWidth: 400, baseHeight: 320, size: size)
        case .batteries:
            BatteryRingsColumn(settings: settings)
        case .photos:
            PhotosColumn(settings: settings)
        case .storage:
            columnCard(StorageCard(settings: settings), baseWidth: 360, baseHeight: 85, size: size)
        case .year:
            columnCard(YearCard(settings: settings), baseWidth: 360, baseHeight: 130, size: size)
        case .system:
            columnCard(MachineCard(settings: settings), baseWidth: 360, baseHeight: 115, size: size)
        }
    }

    private func columnCard<V: View>(_ view: V, baseWidth: CGFloat, baseHeight: CGFloat, size: CGSize) -> some View {
        let widthScale = size.width * 0.96 / baseWidth
        let heightScale = size.height * 0.88 / baseHeight
        let scale = max(0.35, min(widthScale, heightScale, 3.4) * settings.widgetScale)
        return view
            .frame(width: baseWidth)
            .fixedSize(horizontal: false, vertical: true)
            .scaleEffect(scale)
            .frame(width: size.width, height: size.height)
    }
}

// MARK: - Time

private struct TimeColumn: View {
    @ObservedObject var settings: AppSettings
    var showsDate: Bool = true
    var frozenDate: Date?

    var body: some View {
        GeometryReader { geometry in
            let ratio: CGFloat = settings.showSeconds ? 3.0 : 2.4
            let fontSize = min(geometry.size.height * 0.46, geometry.size.width / ratio) * settings.clockScale
            let dialSize = min(geometry.size.width * 0.9, geometry.size.height * 0.7) * settings.clockScale

            ClockBlock(settings: settings,
                       fontSize: fontSize,
                       dialSize: dialSize,
                       frozenDate: frozenDate,
                       showsDate: showsDate)
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
        }
    }
}

// MARK: - Date

private struct DateColumn: View {
    @ObservedObject var settings: AppSettings
    var frozenDate: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let date = frozenDate ?? context.date
            GeometryReader { geometry in
                let daySize = min(geometry.size.height * 0.24, geometry.size.width * 0.45)
                let labelSize = max(13, daySize * 0.17)

                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Text(Formatters.string("EEE", from: date))
                            .foregroundStyle(settings.accentPrimary)
                        Text(Formatters.string("MMM", from: date))
                            .foregroundStyle(Color.white.opacity(0.72))
                    }
                    .font(.system(size: labelSize, weight: .semibold, design: .rounded))

                    Text(Formatters.string("d", from: date))
                        .font(.system(size: daySize, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.96))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
            }
        }
    }
}

// MARK: - Weather

private struct WeatherColumn: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject private var service = WidgetService.shared
    @ObservedObject private var location = LocationProvider.shared

    var body: some View {
        GeometryReader { geometry in
            let unit = min(geometry.size.width, geometry.size.height * 1.4)
            let tempSize = unit * 0.34
            VStack(alignment: .leading, spacing: unit * 0.015) {
                HStack(spacing: 5) {
                    Image(systemName: "location.fill")
                        .font(.system(size: unit * 0.04, weight: .semibold))
                        .foregroundStyle(settings.accentPrimary)
                    Text(placeLabel)
                        .font(.system(size: unit * 0.055, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .lineLimit(1)
                }

                if let weather = service.weather, service.sourceKey == nil || service.sourceKey == activeKey {
                    Text("\(weather.temperature)°")
                        .font(.system(size: tempSize, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.97))
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    Image(systemName: WeatherStyle.symbol(code: weather.code, isDay: weather.isDay))
                        .font(.system(size: unit * 0.1, weight: .regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.white.opacity(0.9))
                        .padding(.top, unit * 0.01)

                    Text(WeatherStyle.condition(weather.code))
                        .font(.system(size: unit * 0.05, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.9))
                        .lineLimit(1)

                    Text("H:\(weather.high)° L:\(weather.low)° · \(settings.weatherUnit.short)")
                        .font(.system(size: unit * 0.045, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.6))
                } else {
                    Text("—°")
                        .font(.system(size: tempSize, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                    Text(loadMessage)
                        .font(.system(size: unit * 0.045, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.5))
                        .lineLimit(2)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
        }
        .task(id: requestKey) {
            while !Task.isCancelled {
                if settings.weatherUseLocation {
                    location.request()
                    if location.isAuthorized, let coordinate = location.coordinate {
                        let name = location.placeName ?? service.placeName ?? "My location"
                        service.refreshWeather(
                            source: .coordinate(latitude: coordinate.latitude,
                                                longitude: coordinate.longitude,
                                                label: name),
                            unit: settings.weatherUnit
                        )
                    }
                } else {
                    service.refreshWeather(source: .city(settings.weatherCity), unit: settings.weatherUnit)
                }
                let pause: UInt64 = service.weather == nil ? 15 : 60
                try? await Task.sleep(nanoseconds: pause * 1_000_000_000)
            }
        }
    }

    private var activeSource: WeatherSource {
        if settings.weatherUseLocation, let coordinate = location.coordinate {
            return .coordinate(latitude: coordinate.latitude,
                                longitude: coordinate.longitude,
                                label: location.placeName ?? "My location")
        }
        return .city(settings.weatherCity)
    }

    private var activeKey: String {
        "\(activeSource.cacheKey)|\(settings.weatherUnit.rawValue)"
    }

    private var requestKey: String {
        if settings.weatherUseLocation {
            return String(format: "loc:%.2f,%.2f|%@",
                          location.coordinate?.latitude ?? 0,
                          location.coordinate?.longitude ?? 0,
                          settings.weatherUnit.rawValue)
        }
        return "\(WeatherSource.city(settings.weatherCity).cacheKey)|\(settings.weatherUnit.rawValue)"
    }

    private var placeLabel: String {
        if settings.weatherUseLocation {
            return location.placeName ?? service.placeName ?? "My location"
        }
        let trimmed = settings.weatherCity.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Weather" : trimmed
    }

    private var loadMessage: String {
        if settings.weatherUseLocation {
            if location.status == .denied || location.status == .restricted {
                return "Allow location access in Widgets"
            }
            if location.coordinate == nil {
                return location.message ?? "Finding your location…"
            }
        }
        return service.weatherMessage ?? "Loading…"
    }
}

enum WeatherStyle {
    static func symbol(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...57: return "cloud.drizzle.fill"
        case 61...67: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 80...82: return "cloud.heavyrain.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }

    static func condition(_ code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1: return "Mostly Clear"
        case 2: return "Partly Cloudy"
        case 3: return "Cloudy"
        case 45, 48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67: return "Rain"
        case 71...77: return "Snow"
        case 80...82: return "Showers"
        case 85, 86: return "Snow Showers"
        case 95...99: return "Thunderstorm"
        default: return "Cloudy"
        }
    }
}

// MARK: - Batteries

private struct BatteryRingsColumn: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { _ in
            let devices = devices(from: PowerReader.read())
            GeometryReader { geometry in
                let ring = min(geometry.size.width / CGFloat(max(1, devices.count)) * 0.4,
                               geometry.size.height * 0.24,
                               280) * settings.widgetScale

                if devices.isEmpty {
                    Text("No accessories connected")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.45))
                        .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
                } else {
                    HStack(spacing: 18) {
                        ForEach(devices) { device in
                            VStack(spacing: ring * 0.12) {
                                ZStack {
                                    Circle()
                                        .stroke(Color.white.opacity(0.16), lineWidth: ring * 0.07)
                                    Circle()
                                        .trim(from: 0, to: max(0.004, device.fraction))
                                        .stroke(Color(hex: "30D158"),
                                                style: StrokeStyle(lineWidth: ring * 0.07, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                    Image(systemName: device.symbol)
                                        .font(.system(size: ring * 0.3, weight: .semibold))
                                        .foregroundStyle(Color.white.opacity(0.92))
                                }
                                .frame(width: ring, height: ring)

                                Text("\(device.percent)%")
                                    .font(.system(size: ring * 0.24, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.9))
                                    .monospacedDigit()
                            }
                        }
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
                }
            }
        }
    }

    private struct Device: Identifiable {
        var id: String { name }
        let name: String
        let percent: Int
        let symbol: String
        var fraction: Double { min(1, max(0, Double(percent) / 100)) }
    }

    private func devices(from power: PowerState) -> [Device] {
        var list: [Device] = []
        if power.hasBattery {
            list.append(Device(name: "Mac", percent: power.percentage, symbol: "laptopcomputer"))
        }
        list += power.accessories.map { Device(name: $0.name, percent: $0.percent, symbol: $0.symbol) }
        return Array(list.prefix(4))
    }
}

// MARK: - Photos

private struct PhotosColumn: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject private var library = PhotoLibraryService.shared
    @State private var image: NSImage?
    @State private var caption: String?

    private var selection: [String] { settings.photosSelection }

    var body: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.95, 1200) * settings.widgetScale
            let height = min(geometry.size.height * 0.75, width * 0.75)

            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(0.06))

                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                } else {
                    placeholder
                        .frame(width: width, height: height)
                }

                LinearGradient(colors: [Color.clear, Color.black.opacity(0.55)],
                               startPoint: .center,
                               endPoint: .bottom)

                HStack(spacing: 8) {
                    Text("Photos")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.16)))
                    if let caption {
                        Text(caption)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                    }
                }
                .padding(14)
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.3), radius: 18, y: 10)
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .task(id: selection) {
            guard !selection.isEmpty else {
                image = nil
                caption = nil
                return
            }
            await library.prepare()

            if selection.count == 1 {
                await show(selection[0])
                return
            }

            var index = 0
            while !Task.isCancelled {
                await show(selection[index % selection.count])
                index += 1
                try? await Task.sleep(nanoseconds: 20 * 1_000_000_000)
            }
        }
    }

    @ViewBuilder
    private var placeholder: some View {
        VStack(spacing: 8) {
            Image(systemName: selection.isEmpty ? "photo.stack" : "photo")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(Color.white.opacity(0.4))
            Text(message)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.45))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var message: String {
        if !selection.isEmpty { return "Loading…" }
        if library.status == .denied || library.status == .restricted {
            return "Allow Photos access in Widgets"
        }
        return "Choose photos in Widgets"
    }

    private func show(_ id: String) async {
        guard let loaded = await library.image(for: id) else { return }
        image = loaded
        caption = library.caption(for: id)
    }
}
