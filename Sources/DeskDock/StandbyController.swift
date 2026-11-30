import AppKit
import SwiftUI
import IOKit.pwr_mgt

/// Owns the borderless windows that cover every display while standby mode is showing.
@MainActor
final class StandbyController {
    private let settings: AppSettings
    private var windows: [NSWindow] = []
    private var assertionID: IOPMAssertionID = 0
    private var hasAssertion = false
    private var cursorHidden = false
    private var fadingWindows: [NSWindow] = []

    private(set) var isPresenting = false
    private(set) var presentedAt = Date()

    init(settings: AppSettings) {
        self.settings = settings
    }

    func toggle() {
        if isPresenting {
            dismiss()
        } else {
            present()
        }
    }

    func present() {
        guard !isPresenting else { return }
        if !fadingWindows.isEmpty { finishDismiss() }

        let screens: [NSScreen]
        if settings.showOnAllDisplays {
            screens = NSScreen.screens
        } else {
            screens = [NSScreen.main ?? NSScreen.screens.first].compactMap { $0 }
        }
        guard !screens.isEmpty else { return }

        presentedAt = Date()
        let root = StandbyRootView(settings: settings, startedAt: presentedAt)

        for screen in screens {
            let window = NSWindow(contentRect: screen.frame,
                                  styleMask: [.borderless],
                                  backing: .buffered,
                                  defer: false,
                                  screen: screen)
            window.isReleasedWhenClosed = false
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
            window.ignoresMouseEvents = false
            window.acceptsMouseMovedEvents = true

            let hosting = NSHostingView(rootView: root)
            hosting.frame = CGRect(origin: .zero, size: screen.frame.size)
            hosting.autoresizingMask = [.width, .height]
            hosting.wantsLayer = true
            hosting.layer?.contentsScale = screen.backingScaleFactor
            window.contentView = hosting
            window.setFrame(screen.frame, display: true)
            window.alphaValue = 0
            window.orderFrontRegardless()
            windows.append(window)
        }

        isPresenting = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.34
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            for window in windows {
                window.animator().alphaValue = 1
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        if !cursorHidden {
            NSCursor.hide()
            cursorHidden = true
        }
        holdDisplayAwake()
    }

    func dismiss() {
        guard isPresenting else { return }
        isPresenting = false

        fadingWindows = windows
        windows.removeAll()

        if cursorHidden {
            NSCursor.unhide()
            cursorHidden = false
        }
        releaseDisplayAssertion()

        guard !fadingWindows.isEmpty else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.26
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            for window in fadingWindows {
                window.animator().alphaValue = 0
            }
        } completionHandler: { [weak self] in
            self?.finishDismiss()
        }
    }

    private func finishDismiss() {
        for window in fadingWindows {
            window.contentView = nil
            window.orderOut(nil)
            window.close()
        }
        fadingWindows.removeAll()
    }

    private func holdDisplayAwake() {
        guard !hasAssertion else { return }
        let created = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                                                 IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                                 "DeskDock is showing" as CFString,
                                                 &assertionID)
        hasAssertion = created == kIOReturnSuccess
    }

    private func releaseDisplayAssertion() {
        guard hasAssertion else { return }
        IOPMAssertionRelease(assertionID)
        hasAssertion = false
    }
}
