import SwiftUI

// MARK: - Power

struct BatteryCard: View {
    let settings: AppSettings

    var body: some View {
        TimelineView(.periodic(from: .now, by: 10)) { _ in
            let power = PowerReader.read()
            let scale = CGFloat(settings.panelTextScale)
            GlassCard {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        PanelLabel(text: "Battery", scale: scale)
                        Spacer(minLength: 4)
                        Image(systemName: headerSymbol(for: power))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(settings.accentPrimary.opacity(0.9))
                    }

                    if power.hasBattery {
                        HStack(alignment: .center, spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(power.percentage)%")
                                    .font(.system(size: 30 * scale, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.94))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                Text(subtitle(for: power))
                                    .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                    .lineLimit(1)
                                if let health = power.healthPercent {
                                    Text("Health \(health)%")
                                        .font(.system(size: 9.5 * scale, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.34))
                                        .lineLimit(1)
                                }
                            }
                            Spacer(minLength: 2)
                            RingGauge(progress: Double(power.percentage) / 100,
                                      colors: settings.accentColors,
                                      lineWidth: 6)
                                .frame(width: 44, height: 44)
                        }
                    } else if power.accessories.count == 1, let accessory = power.accessories.first {
                        HStack(alignment: .center, spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(accessory.percent)%")
                                    .font(.system(size: 30 * scale, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.94))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                Text(accessory.name)
                                    .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 2)
                            RingGauge(progress: Double(accessory.percent) / 100,
                                      colors: settings.accentColors,
                                      lineWidth: 6)
                                .frame(width: 44, height: 44)
                        }
                    } else if !power.accessories.isEmpty {
                        accessoryList(power.accessories, scale: scale)
                    } else {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Desktop")
                                .font(.system(size: 21 * scale, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.94))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text("On AC power")
                                .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.45))
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
    }

    private func headerSymbol(for power: PowerState) -> String {
        if power.hasBattery {
            return power.isCharging ? "bolt.fill" : "battery.75"
        }
        return power.accessories.first?.symbol ?? "powerplug.fill"
    }

    private func accessoryList(_ accessories: [AccessoryBattery], scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(accessories.prefix(3)) { accessory in
                HStack(spacing: 6) {
                    Image(systemName: accessory.symbol)
                        .font(.system(size: 10 * scale, weight: .semibold))
                        .foregroundStyle(settings.accentPrimary.opacity(0.85))
                        .frame(width: 15, alignment: .leading)
                    Text(accessory.name)
                        .font(.system(size: 11.5 * scale, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.8))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("\(accessory.percent)%")
                        .font(.system(size: 11.5 * scale, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accessory.percent <= 20 ? Color(hex: "FF9F0A") : Color.white.opacity(0.92))
                }
            }
        }
    }

    private func subtitle(for power: PowerState) -> String {
        if !power.hasBattery { return "Connected to power" }
        if power.isCharging { return "Charging" }
        if let minutes = power.minutesRemaining {
            return "\(minutes / 60)h \(minutes % 60)m left"
        }
        return power.pluggedIn ? "Plugged in" : "On battery"
    }
}

// MARK: - Storage

struct StorageCard: View {
    let settings: AppSettings

    var body: some View {
        TimelineView(.periodic(from: .now, by: 20)) { _ in
            let storage = StorageReader.read()
            let scale = CGFloat(settings.panelTextScale)
            GlassCard {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        PanelLabel(text: "Storage", scale: scale)
                        Spacer(minLength: 4)
                        Image(systemName: "internaldrive.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(settings.accentPrimary.opacity(0.9))
                    }
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(Formatters.bytes(storage.freeBytes))
                                .font(.system(size: 21 * scale, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.94))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                            Text("free of \(Formatters.bytes(storage.totalBytes))")
                                .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.45))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 2)
                        RingGauge(progress: storage.usedFraction,
                                  colors: settings.accentColors,
                                  lineWidth: 6)
                            .frame(width: 44, height: 44)
                    }
                }
            }
        }
    }
}

// MARK: - Year progress

struct YearCard: View {
    let settings: AppSettings

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let calendar = Calendar.current
            let dayOfYear = calendar.ordinality(of: .day, in: .year, for: context.date) ?? 1
            let total = calendar.range(of: .day, in: .year, for: context.date)?.count ?? 365
            let remaining = max(0, total - dayOfYear)

            let progress = Double(dayOfYear) / Double(max(1, total))
            let scale = CGFloat(settings.panelTextScale)

            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        PanelLabel(text: "This Year", scale: scale)
                        Spacer(minLength: 4)
                        Text(Formatters.string("yyyy", from: context.date))
                            .font(.system(size: 10.5 * scale, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.35))
                    }
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(remaining)")
                                .font(.system(size: 30 * scale, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.94))
                                .lineLimit(1)
                            Text("days left")
                                .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.45))
                        }
                        Spacer(minLength: 2)
                        RingGauge(progress: progress,
                                  colors: settings.accentColors,
                                  lineWidth: 6)
                            .frame(width: 44, height: 44)
                    }
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.1))
                            Capsule()
                                .fill(LinearGradient(colors: settings.accentColors,
                                                     startPoint: .leading,
                                                     endPoint: .trailing))
                                .frame(width: max(3, proxy.size.width * progress))
                        }
                    }
                    .frame(height: 4)
                }
            }
        }
    }
}

// MARK: - Machine

struct MachineCard: View {
    let settings: AppSettings

    var body: some View {
        let scale = CGFloat(settings.panelTextScale)
        GlassCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    PanelLabel(text: "System", scale: scale)
                    Spacer(minLength: 4)
                    Image(systemName: "cpu")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(settings.accentPrimary.opacity(0.9))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(Machine.chip)
                        .font(.system(size: 15 * scale, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.94))
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    Text("\(Machine.cores) cores · \(Machine.memoryGB) GB")
                        .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.45))
                        .lineLimit(1)
                    Text(Machine.model)
                        .font(.system(size: 10.5 * scale, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.3))
                        .lineLimit(1)
                }
            }
        }
    }
}

// MARK: - Calendar

struct CalendarCard: View {
    let settings: AppSettings
    var frozenDate: Date? = nil

    var body: some View {
        if let frozenDate {
            content(date: frozenDate)
        } else {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                content(date: context.date)
            }
        }
    }

    @ViewBuilder
    private func content(date: Date) -> some View {
        let calendar = Calendar.current
        let monthComponents = calendar.dateComponents([.year, .month], from: date)
        let firstOfMonth = calendar.date(from: monthComponents) ?? date
        let daysInMonth = calendar.range(of: .day, in: .month, for: firstOfMonth)?.count ?? 30
        let weekdayOfFirst = calendar.component(.weekday, from: firstOfMonth)
        let leadingBlanks = (weekdayOfFirst - calendar.firstWeekday + 7) % 7
        let today = calendar.component(.day, from: date)
        let rowCount = Int(ceil(Double(leadingBlanks + daysInMonth) / 7.0))
        let symbols = weekdaySymbols(calendar)
        let scale = CGFloat(settings.panelTextScale)

        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Formatters.string("MMMM", from: date).uppercased())
                        .font(.system(size: 18 * scale, weight: .bold, design: .rounded))
                        .kerning(2.4 * scale)
                        .foregroundStyle(settings.accentPrimary)
                    Spacer(minLength: 4)
                    Text(Formatters.string("yyyy", from: date))
                        .font(.system(size: 11.5 * scale, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.32))
                        .lineLimit(1)
                }

                HStack(spacing: 0) {
                    ForEach(Array(symbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .font(.system(size: 10.5 * scale, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.3))
                            .frame(maxWidth: .infinity)
                    }
                }

                VStack(spacing: 6) {
                    ForEach(0..<rowCount, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<7, id: \.self) { column in
                                dayCell(index: row * 7 + column,
                                        leading: leadingBlanks,
                                        days: daysInMonth,
                                        today: today,
                                        scale: scale)
                            }
                        }
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func dayCell(index: Int, leading: Int, days: Int, today: Int, scale: CGFloat) -> some View {
        let day = index - leading + 1
        ZStack {
            if day >= 1 && day <= days {
                if day == today {
                    Circle()
                        .fill(LinearGradient(colors: settings.accentColors,
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 27 * scale, height: 27 * scale)
                    Text("\(day)")
                        .font(.system(size: 13 * scale, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .shadow(color: .black.opacity(0.28), radius: 2)
                } else {
                    Text("\(day)")
                        .font(.system(size: 13 * scale, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.72))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 27 * scale)
    }

    private func weekdaySymbols(_ calendar: Calendar) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = max(0, calendar.firstWeekday - 1)
        return (0..<7).map { symbols[(shift + $0) % symbols.count] }
    }
}
