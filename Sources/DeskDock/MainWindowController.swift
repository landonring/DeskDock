import AppKit
import SwiftUI
import QuartzCore

/// A borderless window that can still take focus and keyboard shortcuts.
final class DeskDockWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class MainWindowController: NSWindowController, NSWindowDelegate {
    private var restoreFrame: NSRect?
    private var isAnimating = false
    private(set) var isExpanded = false

    convenience init(settings: AppSettings, onShow: @escaping () -> Void) {
        let available = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let initialWidth = max(720, min(900, available.width - 60))
        let initialHeight = max(640, min(940, available.height - 40))

        let window = DeskDockWindow(contentRect: NSRect(x: 0, y: 0, width: initialWidth, height: initialHeight),
                                   styleMask: [.borderless, .resizable, .miniaturizable, .closable],
                                   backing: .buffered,
                                   defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 720, height: 640)
        window.isMovableByWindowBackground = false
        window.collectionBehavior = [.fullScreenAuxiliary]
        window.appearance = nil

        let autosaveName = "DeskDockMainWindow"
        window.setFrameAutosaveName(autosaveName)
        let restored = window.setFrameUsingName(autosaveName)
        let onScreen = NSScreen.screens.contains { $0.visibleFrame.intersects(window.frame) }
        if !restored || !onScreen {
            window.center()
        }

        self.init(window: window)

        let view = MainWindowView(settings: settings,
                                  onShow: onShow,
                                  onClose: { [weak window] in window?.close() },
                                  onMinimize: { [weak window] in window?.miniaturize(nil) },
                                  onZoom: { [weak self] in self?.toggleExpanded() })
        window.contentView = NSHostingView(rootView: view)
        window.delegate = self
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        guard let window else { return }
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        showWindow(nil)
        window.makeKeyAndOrderFront(nil)
    }

    /// Closes the settings window but leaves DeskDock running in the menu bar.
    func closeWindow() {
        window?.close()
    }

    /// Fills the desktop with the window, or returns it to the size it had before.
    func toggleExpanded() {
        guard let window else { return }
        guard let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame

        isAnimating = true
        if isExpanded {
            isExpanded = false
            let target = restoreFrame ?? window.frame
            animate(window, to: target)
        } else {
            restoreFrame = window.frame
            isExpanded = true
            animate(window, to: visible)
        }
    }

    private func animate(_ window: NSWindow, to frame: NSRect) {
        guard window.isVisible else {
            window.setFrame(frame, display: false)
            isAnimating = false
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.34
            // A slightly overshooting curve so the window settles with a little weight.
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.16, 0.36, 1.0)
            window.animator().setFrame(frame, display: true)
        } completionHandler: { [weak self] in
            self?.isAnimating = false
        }
    }

    // MARK: NSWindowDelegate

    func windowDidResize(_ notification: Notification) {
        syncExpandedState()
    }

    func windowDidMove(_ notification: Notification) {
        syncExpandedState()
    }

    private func syncExpandedState() {
        guard !isAnimating, isExpanded else { return }
        guard let window, let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let frame = window.frame
        let matches = abs(frame.width - visible.width) < 2
            && abs(frame.height - visible.height) < 2
            && abs(frame.minX - visible.minX) < 2
            && abs(frame.minY - visible.minY) < 2
        if !matches {
            isExpanded = false
        }
    }
}
