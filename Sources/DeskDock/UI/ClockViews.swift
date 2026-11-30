import SwiftUI

// MARK: - Clock block

struct ClockBlock: View {
    let settings: AppSettings
    let fontSize: CGFloat
    let dialSize: CGFloat
    var alignment: HorizontalAlignment = .leading
    var frozenDate: Date? = nil
    var showsDate: Bool? = nil

    var body: some View {
        if let frozenDate {
            content(date: frozenDate)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                content(date: context.date)
            }
        }
    }

    @ViewBuilder
    private func content(date: Date) -> some View {
        VStack(alignment: alignment, spacing: max(12, fontSize * 0.055)) {
            if settings.clockStyle == .digital {
                DigitalClock(date: date, settings: settings, fontSize: fontSize)
            } else {
                AnalogClock(date: date, settings: settings)
                    .frame(width: dialSize, height: dialSize)
            }
            if showsDate ?? settings.showDate {
                DateLine(date: date, settings: settings, size: max(14, fontSize * 0.068))
            }
        }
    }
}

// MARK: - Digital

struct DigitalClock: View {
    let date: Date
    let settings: AppSettings
    let fontSize: CGFloat

    private var gradient: LinearGradient {
        LinearGradient(colors: settings.accentColors,
                       startPoint: .topLeading,
                       endPoint: .bottomTrailing)
    }

    private var parts: (hour: String, minute: String, second: String) {
        Formatters.clockParts(date, use24Hour: settings.use24Hour)
    }

    private var colonLit: Bool {
        guard settings.showBlinkingColon else { return true }
        return Calendar.current.component(.second, from: date) % 2 == 0
    }

    private func digit(_ value: String, size: CGFloat) -> Text {
        let text = Text(value)
            .font(.system(size: size, weight: settings.clockWeight.weight, design: settings.clockFont.design))
            .kerning(size * CGFloat(settings.letterSpacing))
        return settings.tabularDigits ? text.monospacedDigit() : text
    }

    var body: some View {
        HStack(alignment: .center, spacing: fontSize * 0.018) {
            digit(parts.hour, size: fontSize)
            ColonDots(size: fontSize, colors: settings.accentColors, lit: colonLit)
            digit(parts.minute, size: fontSize)
            if settings.showSeconds {
                digit(parts.second, size: fontSize * 0.32)
                    .offset(y: -fontSize * 0.24)
                    .padding(.leading, fontSize * 0.03)
            }
        }
        .foregroundStyle(gradient)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .shadow(color: settings.accentPrimary.opacity(0.14), radius: fontSize * 0.02)
    }
}

struct ColonDots: View {
    let size: CGFloat
    let colors: [Color]
    let lit: Bool

    var body: some View {
        VStack(spacing: size * 0.17) {
            dot
            dot
        }
        .frame(width: size * 0.17, height: size * 0.62)
        .opacity(lit ? 1 : 0.3)
        .animation(.easeInOut(duration: 0.35), value: lit)
    }

    private var dot: some View {
        Circle()
            .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
            .frame(width: size * 0.135, height: size * 0.135)
    }
}

struct DateLine: View {
    let date: Date
    let settings: AppSettings
    let size: CGFloat

    var body: some View {
        let scaled = size * CGFloat(settings.dateTextScale)

        HStack(spacing: scaled * 0.5) {
            Text(Formatters.string("EEEE", from: date).uppercased())
                .font(.system(size: scaled, weight: .bold, design: settings.clockFont.design))
                .kerning(scaled * 0.12)
                .foregroundStyle(settings.accentPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(width: max(1, scaled * 0.05), height: scaled * 0.9)
            Text(Formatters.string("MMMM d, yyyy", from: date))
                .font(.system(size: scaled, weight: .medium, design: settings.clockFont.design))
                .foregroundStyle(Color.white.opacity(0.6))
                .lineLimit(1)
        }
    }
}

// MARK: - Analog

struct AnalogClock: View {
    let date: Date
    let settings: AppSettings

    var body: some View {
        Canvas { context, canvasSize in
            let radius = min(canvasSize.width, canvasSize.height) / 2 - 2
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            guard radius > 4 else { return }

            for index in 0..<60 {
                let angle = Double(index) / 60 * 2 * .pi - .pi / 2
                let isHourTick = index % 5 == 0
                let outerRadius = radius
                let innerRadius = radius - (isHourTick ? radius * 0.052 : radius * 0.024)
                var tick = Path()
                tick.move(to: point(center, outerRadius, angle))
                tick.addLine(to: point(center, innerRadius, angle))
                context.stroke(
                    tick,
                    with: .color(Color.white.opacity(isHourTick ? 0.72 : 0.2)),
                    style: StrokeStyle(
                        lineWidth: isHourTick ? max(2, radius * 0.012) : max(1, radius * 0.006),
                        lineCap: .round
                    )
                )
            }

            let numeralSize = radius * 0.113
            for hour in 1...12 {
                let angle = Double(hour) / 12 * 2 * .pi - .pi / 2
                let location = point(center, radius * 0.775, angle)
                let label = Text("\(hour)")
                    .font(.system(size: numeralSize,
                                  weight: settings.clockWeight.weight,
                                  design: settings.clockFont.design))
                    .foregroundStyle(Color.white.opacity(0.9))
                context.draw(context.resolve(label), at: location, anchor: .center)
            }

            let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
            let seconds = Double(components.second ?? 0)
            let minutes = Double(components.minute ?? 0) + seconds / 60
            let hours = Double((components.hour ?? 0) % 12) + minutes / 60

            drawHand(in: &context, center: center,
                     angle: hours / 12 * 2 * .pi - .pi / 2,
                     length: radius * 0.44, width: radius * 0.052,
                     color: Color.white.opacity(0.95))
            drawHand(in: &context, center: center,
                     angle: minutes / 60 * 2 * .pi - .pi / 2,
                     length: radius * 0.68, width: radius * 0.036,
                     color: Color.white.opacity(0.95))
            drawHand(in: &context, center: center,
                     angle: seconds / 60 * 2 * .pi - .pi / 2,
                     length: radius * 0.78, width: max(1.5, radius * 0.008),
                     color: settings.accentPrimary)

            let hub = CGRect(x: center.x - radius * 0.03, y: center.y - radius * 0.03,
                             width: radius * 0.06, height: radius * 0.06)
            context.fill(Path(ellipseIn: hub), with: .color(settings.accentPrimary))
            let inner = hub.insetBy(dx: radius * 0.019, dy: radius * 0.019)
            context.fill(Path(ellipseIn: inner), with: .color(Color.white.opacity(0.92)))
        }
    }

    private func point(_ center: CGPoint, _ radius: CGFloat, _ angle: Double) -> CGPoint {
        CGPoint(x: center.x + CGFloat(cos(angle)) * radius,
                y: center.y + CGFloat(sin(angle)) * radius)
    }

    private func drawHand(in context: inout GraphicsContext,
                          center: CGPoint,
                          angle: Double,
                          length: CGFloat,
                          width: CGFloat,
                          color: Color) {
        var path = Path()
        path.move(to: center)
        path.addLine(to: point(center, length, angle))
        context.stroke(path, with: .color(color),
                       style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}
