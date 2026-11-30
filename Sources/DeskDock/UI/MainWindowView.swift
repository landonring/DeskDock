import SwiftUI
import AppKit

struct MainWindowView: View {
    @ObservedObject var settings: AppSettings
    var onShow: () -> Void
    var onClose: () -> Void
    var onMinimize: () -> Void
    var onZoom: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            SettingsView(settings: settings, onShow: onShow, topInset: 56)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.09), lineWidth: 1)
                )

            WindowDragStrip(onDoubleClick: onZoom)
                .padding(.leading, 96)
                .frame(height: 56)

            HStack(spacing: 9) {
                TrafficLight(color: Color(hex: "FF5F57"), symbol: "xmark", help: "Close", action: onClose)
                TrafficLight(color: Color(hex: "FEBC2E"), symbol: "minus", help: "Minimize", action: onMinimize)
                TrafficLight(color: Color(hex: "28C840"), symbol: "plus", help: "Fill the desktop", action: onZoom)
            }
            .padding(.leading, 22)
            .padding(.top, 20)

            Text("DeskDock")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 20)
                .allowsHitTesting(false)
        }
        .frame(minWidth: 720, minHeight: 640)
    }
}

// MARK: - Traffic lights

struct TrafficLight: View {
    let color: Color
    let symbol: String
    let help: String
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(color)
                Image(systemName: symbol)
                    .font(.system(size: 7.5, weight: .heavy))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .opacity(hovering ? 1 : 0)
            }
            .frame(width: 13, height: 13)
            .contentShape(Circle())
        }
        .buttonStyle(SpringPressStyle(scale: 0.88))
        .onHover { hovering = $0 }
        .help(help)
    }
}

// MARK: - Draggable title strip

struct WindowDragStrip: NSViewRepresentable {
    var onDoubleClick: () -> Void

    func makeNSView(context: Context) -> DragView {
        let view = DragView()
        view.onDoubleClick = onDoubleClick
        return view
    }

    func updateNSView(_ nsView: DragView, context: Context) {
        nsView.onDoubleClick = onDoubleClick
    }

    final class DragView: NSView {
        var onDoubleClick: (() -> Void)?

        override var mouseDownCanMoveWindow: Bool { false }

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func resetCursorRects() {
            addCursorRect(bounds, cursor: .openHand)
        }

        override func mouseDown(with event: NSEvent) {
            if event.clickCount >= 2 {
                onDoubleClick?()
            } else {
                window?.performDrag(with: event)
            }
        }
    }
}
