import SwiftUI
import AppKit

// MARK: - Models

struct WeatherReading: Equatable {
    var temperature: Int
    var high: Int
    var low: Int
    var code: Int
    var isDay: Bool
}

enum WeatherUnit: String, CaseIterable, Identifiable, Codable {
    case celsius
    case fahrenheit

    var id: String { rawValue }
    var title: String { self == .celsius ? "Celsius" : "Fahrenheit" }
    var short: String { self == .celsius ? "°C" : "°F" }
    var parameter: String { rawValue }

    static var deviceDefault: WeatherUnit {
        Locale.current.measurementSystem == .us ? .fahrenheit : .celsius
    }
}

enum WeatherSource: Equatable {
    case city(String)
    case coordinate(latitude: Double, longitude: Double, label: String)

    var cacheKey: String {
        switch self {
        case .city(let name):
            return "city:\(name.lowercased())"
        case .coordinate(let latitude, let longitude, _):
            return String(format: "loc:%.2f,%.2f", latitude, longitude)
        }
    }
}

// MARK: - Data

@MainActor
final class WidgetService: ObservableObject {
    static let shared = WidgetService()

    @Published private(set) var weather: WeatherReading?
    @Published private(set) var weatherMessage: String?
    @Published private(set) var placeName: String?
    /// Key of the source the current reading came from, so a stale city reading is not shown for a location request.
    @Published private(set) var sourceKey: String?

    private var weatherKey = ""
    private var weatherAt = Date.distantPast
    private var weatherTask: Task<Void, Never>?

    // MARK: Weather

    func refreshWeather(source: WeatherSource, unit: WeatherUnit, maxAge: TimeInterval = 1800, force: Bool = false) {
        if case .city(let name) = source, name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            weatherMessage = "Add a city or use your location"
            return
        }

        let key = "\(source.cacheKey)|\(unit.rawValue)"
        if !force, key == weatherKey, Date().timeIntervalSince(weatherAt) < maxAge { return }
        weatherKey = key
        weatherTask?.cancel()
        weatherTask = Task { [weak self] in
            await self?.loadWeather(source, unit: unit, key: key)
        }
    }

    private func loadWeather(_ source: WeatherSource, unit: WeatherUnit, key: String) async {
        do {
            let place: Place
            let label: String
            switch source {
            case .city(let name):
                place = try await Self.place(for: name)
                label = name
            case .coordinate(let latitude, let longitude, let name):
                place = Place(latitude: latitude, longitude: longitude)
                label = name
            }

            let reading = try await Self.forecast(place: place, unit: unit)
            weather = reading
            placeName = label
            sourceKey = key
            weatherMessage = nil
            weatherAt = Date()
        } catch {
            weatherAt = Date().addingTimeInterval(-1500)
            if weather == nil {
                weatherMessage = "Weather unavailable · check the city or location"
            }
        }
    }

    /// Accepts "London", "London, UK" and similar, trying each part in turn.
    private static func place(for city: String) async throws -> Place {
        var candidates = [city.trimmingCharacters(in: .whitespacesAndNewlines)]
        if let comma = city.firstIndex(of: ",") {
            let head = String(city[..<comma]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !head.isEmpty, head != candidates[0] { candidates.append(head) }
        }

        var lastError: Error = URLError(.badURL)
        for candidate in candidates where !candidate.isEmpty {
            do {
                return try await geocode(candidate)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private struct Place {
        let latitude: Double
        let longitude: Double
    }

    private struct GeocodeResponse: Decodable {
        struct Result: Decodable {
            let latitude: Double
            let longitude: Double
        }
        let results: [Result]?
    }

    private struct ForecastResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
            let is_day: Int
        }
        struct Daily: Decodable {
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
        }
        let current: Current
        let daily: Daily
    }

    private static func geocode(_ city: String) async throws -> Place {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = components?.url else { throw URLError(.badURL) }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let decoded = try JSONDecoder().decode(GeocodeResponse.self, from: data)
        guard let first = decoded.results?.first else { throw URLError(.cannotFindHost) }
        return Place(latitude: first.latitude, longitude: first.longitude)
    }

    private static func forecast(place: Place, unit: WeatherUnit) async throws -> WeatherReading {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(place.latitude)),
            URLQueryItem(name: "longitude", value: String(place.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,is_day"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "forecast_days", value: "1"),
            URLQueryItem(name: "temperature_unit", value: unit.parameter),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        guard let url = components?.url else { throw URLError(.badURL) }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let decoded = try JSONDecoder().decode(ForecastResponse.self, from: data)
        let current = decoded.current
        let high = Int((decoded.daily.temperature_2m_max.first ?? current.temperature_2m).rounded())
        let low = Int((decoded.daily.temperature_2m_min.first ?? current.temperature_2m).rounded())
        return WeatherReading(temperature: Int(current.temperature_2m.rounded()),
                              high: high,
                              low: low,
                              code: current.weather_code,
                              isDay: current.is_day == 1)
    }

    // MARK: Demo (render tool)

    func loadDemo(unit: WeatherUnit = .celsius) {
        if unit == .fahrenheit {
            weather = WeatherReading(temperature: 66, high: 70, low: 54, code: 2, isDay: true)
        } else {
            weather = WeatherReading(temperature: 18, high: 21, low: 12, code: 2, isDay: true)
        }
        weatherMessage = nil
    }
}

// MARK: - Widget strip

struct WidgetStrip: View {
    @ObservedObject var settings: AppSettings
    var alignment: HorizontalAlignment = .leading

    private var isEnabled: Bool {
        settings.showBatteriesWidget || settings.showWeatherWidget
    }

    var body: some View {
        if isEnabled {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 152, maximum: 208), spacing: 12, alignment: .leading)],
                      alignment: alignment,
                      spacing: 12) {
                if settings.showBatteriesWidget {
                    BatteriesWidget()
                }
                if settings.showWeatherWidget {
                    WeatherWidget(city: settings.weatherCity, unit: settings.weatherUnit)
                }
            }
            .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
        }
    }
}

// MARK: - Tiles

struct WidgetCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(height: 168)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.26), radius: 16, y: 10)
    }
}

struct WeatherWidget: View {
    let city: String
    let unit: WeatherUnit
    @ObservedObject private var service = WidgetService.shared

    var body: some View {
        WidgetCard {
            ZStack {
                LinearGradient(colors: skyColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top, spacing: 6) {
                        Text(cityName)
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                            .opacity(0.92)
                        Spacer(minLength: 0)
                        Image(systemName: symbol)
                            .font(.system(size: 19, weight: .medium))
                            .symbolRenderingMode(.hierarchical)
                    }

                    Spacer(minLength: 0)

                    if let weather = service.weather {
                        Text("\(weather.temperature)°")
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .contentTransition(.numericText())
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(WeatherStyle.condition(weather.code))
                                .font(.system(size: 10.5, weight: .medium))
                                .opacity(0.85)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Text("H \(weather.high)°  L \(weather.low)°")
                                .font(.system(size: 10, weight: .medium))
                                .opacity(0.62)
                                .lineLimit(1)
                        }
                    } else {
                        Text("—°")
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                        Text(service.weatherMessage ?? "Loading…")
                            .font(.system(size: 10, weight: .medium))
                            .opacity(0.72)
                            .lineLimit(2)
                    }
                }
                .foregroundStyle(Color.white)
                .padding(14)
            }
        }
        .task(id: city + unit.rawValue) {
            while !Task.isCancelled {
                service.refreshWeather(source: .city(city), unit: unit)
                try? await Task.sleep(nanoseconds: 60 * 1_000_000_000)
            }
        }
    }

    private var cityName: String {
        let trimmed = city.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Weather" : trimmed
    }

    private var symbol: String {
        guard let weather = service.weather else { return "cloud.sun.fill" }
        return WeatherStyle.symbol(code: weather.code, isDay: weather.isDay)
    }

    private var skyColors: [Color] {
        guard let weather = service.weather else {
            return [Color(hex: "2C4C74"), Color(hex: "5B8CBF")]
        }
        if !weather.isDay {
            return [Color(hex: "0B1B3A"), Color(hex: "26365F")]
        }
        switch weather.code {
        case 0, 1: return [Color(hex: "1F6FE0"), Color(hex: "74C0FF")]
        case 2, 3: return [Color(hex: "2D5A86"), Color(hex: "7898B4")]
        case 45, 48: return [Color(hex: "3E4C59"), Color(hex: "7A8794")]
        case 51...67, 80...82: return [Color(hex: "22374D"), Color(hex: "4C6A82")]
        case 71...77, 85, 86: return [Color(hex: "46596C"), Color(hex: "94A9BC")]
        case 95...99: return [Color(hex: "1D2733"), Color(hex: "485A6E")]
        default: return [Color(hex: "2C4C74"), Color(hex: "5B8CBF")]
        }
    }
}

struct BatteriesWidget: View {
    var body: some View {
        WidgetCard {
            TimelineView(.periodic(from: .now, by: 15)) { _ in
                let devices = devices(from: PowerReader.read())
                ZStack {
                    LinearGradient(colors: [Color(hex: "2B2B2F"), Color(hex: "1A1A1D")],
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                    if devices.isEmpty {
                        VStack(spacing: 6) {
                            Image(systemName: "battery.0percent")
                                .font(.system(size: 22, weight: .light))
                                .foregroundStyle(Color.white.opacity(0.45))
                            Text("No accessories")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.4))
                        }
                    } else {
                        HStack(spacing: 2) {
                            ForEach(devices) { device in
                                ring(device, size: ringSize(for: devices.count))
                            }
                        }
                        .padding(.horizontal, 6)
                    }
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

    private func ringSize(for count: Int) -> CGFloat {
        switch count {
        case 0, 1, 2: return 46
        case 3: return 40
        default: return 34
        }
    }

    private func ring(_ device: Device, size: CGFloat) -> some View {
        VStack(spacing: 5) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: size * 0.08)
                Circle()
                    .trim(from: 0, to: max(0.004, device.fraction))
                    .stroke(Color(hex: "30D158"),
                            style: StrokeStyle(lineWidth: size * 0.08, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: device.symbol)
                    .font(.system(size: size * 0.28, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.92))
            }
            .frame(width: size, height: size)
            Text("\(device.percent)%")
                .font(.system(size: size > 40 ? 10.5 : 9.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .help("\(device.name) \(device.percent)%")
    }
}
