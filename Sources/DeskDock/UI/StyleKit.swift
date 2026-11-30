import SwiftUI
import AppKit

// MARK: - Frosted window backing

/// The real blur behind the settings window. Material + behind-window blending
/// gives the window its depth; the tint on top keeps text legible.
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blending
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blending
    }
}

// MARK: - Springs

/// Buttons that settle like they have a little weight.
struct SpringPressStyle: ButtonStyle {
    var scale: CGFloat = 0.965

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

extension Animation {
    static var standBySpring: Animation { .spring(response: 0.34, dampingFraction: 0.82) }
}

// MARK: - Card chrome (standby face)

struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(21)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color.white.opacity(0.055))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.white.opacity(0.085), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.22), radius: 18, y: 10)
    }
}

struct PanelLabel: View {
    let text: String
    var color: Color = Color.white.opacity(0.42)
    var scale: CGFloat = 1

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10.5 * scale, weight: .bold, design: .rounded))
            .kerning(1.7 * scale)
            .foregroundStyle(color)
            .lineLimit(1)
    }
}

struct RingGauge: View {
    var progress: Double
    var colors: [Color]
    var lineWidth: CGFloat = 7

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.1), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.004, min(1, progress)))
                .stroke(
                    LinearGradient(colors: colors.count > 1 ? colors : [colors[0], colors[0]],
                                   startPoint: .top,
                                   endPoint: .bottom),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - Settings chrome

/// A grouped surface with no hard border: space and a frosted fill do the
/// separating, so the window reads as layers rather than a grid.
struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 8)

            VStack(alignment: .leading, spacing: 18) {
                content
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.primary.opacity(0.02))
                    }
            }
        }
    }
}

struct SettingsRow<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13.5))
                    .foregroundStyle(.primary)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
    }
}

struct SwitchRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool
    var tint: Color

    var body: some View {
        SettingsRow(title: title, subtitle: subtitle) {
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(tint)
        }
    }
}

struct SettingsValue: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(width: 58, alignment: .trailing)
            .monospacedDigit()
    }
}

// MARK: - Liquid glass slider

/// A slider drawn as a pane of glass: a recessed translucent track, a tinted
/// liquid fill and a glossy knob with a rim light. Tracks the accent colour.
struct GlassSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 0
    var tint: Color

    @State private var dragging = false
    @State private var hovering = false

    private var span: Double { max(0.0001, range.upperBound - range.lowerBound) }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let knob: CGFloat = dragging ? 24 : 21
            let usable = max(1, width - knob)
            let fraction = CGFloat(min(1, max(0, (value - range.lowerBound) / span)))

            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                    .overlay {
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(colors: [Color.primary.opacity(hovering ? 0.08 : 0.05),
                                                        Color.primary.opacity(0.01)],
                                               startPoint: .top,
                                               endPoint: .bottom)
                            )
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .frame(height: 9)
                    .padding(.horizontal, knob / 2)
                    .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)

                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(colors: [tint.opacity(0.72), tint],
                                       startPoint: .leading,
                                       endPoint: .trailing)
                    )
                    .frame(width: max(9, usable * fraction), height: 9)
                    .padding(.leading, knob / 2)
                    .shadow(color: tint.opacity(0.42), radius: dragging ? 8 : 5, y: 1)

                knobView(size: knob, glowing: dragging || hovering)
                    .offset(x: usable * fraction)
            }
            .frame(height: 26)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        dragging = true
                        update(x: gesture.location.x, width: width, knob: knob)
                    }
                    .onEnded { _ in dragging = false }
            )
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.16), value: hovering)
            .animation(.spring(response: 0.3, dampingFraction: 0.72), value: dragging)
        }
        .frame(height: 26)
    }

    private func knobView(size: CGFloat, glowing: Bool) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(colors: [Color.white, Color.white.opacity(0.82)],
                                   startPoint: .top,
                                   endPoint: .bottom)
                )
            Circle()
                .fill(
                    RadialGradient(colors: [Color.white.opacity(0.95), Color.clear],
                                   center: UnitPoint(x: 0.32, y: 0.2),
                                   startRadius: 0,
                                   endRadius: size * 0.55)
                )
            Circle()
                .strokeBorder(Color.white.opacity(0.9), lineWidth: 0.8)
            Circle()
                .strokeBorder(tint.opacity(0.35), lineWidth: 1.4)
                .padding(2)
        }
        .frame(width: size, height: size)
        .shadow(color: Color.black.opacity(0.32), radius: 4, y: 2)
        .shadow(color: tint.opacity(glowing ? 0.55 : 0.28), radius: glowing ? 10 : 5)
    }

    private func update(x: CGFloat, width: CGFloat, knob: CGFloat) {
        let usable = max(1, width - knob)
        let fraction = min(1, max(0, (x - knob / 2) / usable))
        var newValue = range.lowerBound + Double(fraction) * span
        if step > 0 {
            newValue = (newValue / step).rounded() * step
        }
        value = min(range.upperBound, max(range.lowerBound, newValue))
    }
}
