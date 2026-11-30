import AppKit
import SwiftUI
import Combine

enum StandbyTiming {
    /// Dismiss only for input that arrived after the face appeared. The click or shortcut
    /// that opened it must not dismiss it again.
    static func shouldDismiss(idle: TimeInterval, sincePresentation elapsed: TimeInterval) -> Bool {
        guard elapsed > 0.3 else { return false }
        return idle < elapsed - 0.25
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = AppSettings()

    private var standby: StandbyController!
    private var hotKey: HotKey!
    private var statusItem: NSStatusItem!
    private var mainWindow: MainWindowController?
    private var monitorTimer: Timer?
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)

        standby = StandbyController(settings: settings)
        hotKey = HotKey { [weak self] in
            Task { @MainActor in self?.toggleStandby() }
        }
        registerShortcut()
        setUpMainMenu()
        setUpStatusItem()
        observeShortcut()

        // A login item starts quietly in the menu bar; a normal launch opens the window.
        if !launchedAtLogin {
            openMainWindow()
        }

        let timer = Timer(timeInterval: 0.25, target: self, selector: #selector(monitorTick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        monitorTimer = timer
    }

    func applicationWillTerminate(_ notification: Notification) {
        standby?.dismiss()
        monitorTimer?.invalidate()
        monitorTimer = nil
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openMainWindow()
        return true
    }

    // MARK: Idle loop

    @objc private func monitorTick() {
        let idle = Activity.secondsSinceLastInput()
        let media = settings.pauseForMedia ? MediaActivity.current() : .idle

        if standby.isPresenting {
            // Playback wins over the clock: hand the screen back to whatever started.
            if media.isPlaying {
                standby.dismiss()
                return
            }
            let elapsed = Date().timeIntervalSince(standby.presentedAt)
            if StandbyTiming.shouldDismiss(idle: idle, sincePresentation: elapsed) {
                standby.dismiss()
            }
            return
        }

        guard settings.autoStandby else { return }
        guard !media.isPlaying else { return }
        guard idle >= settings.idleDelay else { return }
        guard !Activity.displayIsAsleep else { return }

        standby.present()
    }

    // MARK: Window

    private var launchedAtLogin: Bool {
        LaunchAtLogin.isEnabled && ProcessInfo.processInfo.systemUptime < 180
    }

    private func openMainWindow() {
        if mainWindow == nil {
            mainWindow = MainWindowController(settings: settings) { [weak self] in
                self?.standby.present()
            }
        }
        mainWindow?.show()
    }

    private func toggleStandby() {
        standby.toggle()
    }

    // MARK: Menu actions

    @objc private func menuToggle() {
        toggleStandby()
    }

    @objc private func menuOpenWindow() {
        openMainWindow()
    }

    @objc private func menuZoom() {
        openMainWindow()
        mainWindow?.toggleExpanded()
    }

    @objc private func menuLaunchAtLogin() {
        LaunchAtLogin.set(!LaunchAtLogin.isEnabled)
    }

    @objc private func menuAutoStandby() {
        settings.autoStandby.toggle()
    }

    @objc private func menuPauseForMedia() {
        settings.pauseForMedia.toggle()
    }

    @objc private func menuCloseWindow() {
        mainWindow?.closeWindow()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    // MARK: Main menu

    private func setUpMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "DeskDock")
        appMenu.addItem(withTitle: "About DeskDock",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: "")
        appMenu.addItem(.separator())
        let open = NSMenuItem(title: "Open DeskDock", action: #selector(menuOpenWindow), keyEquivalent: ",")
        open.target = self
        appMenu.addItem(open)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide DeskDock", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit DeskDock", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize",
                           action: #selector(NSWindow.performMiniaturize(_:)),
                           keyEquivalent: "m")
        let close = NSMenuItem(title: "Close", action: #selector(menuCloseWindow), keyEquivalent: "w")
        close.target = self
        windowMenu.addItem(close)
        windowMenu.addItem(.separator())
        let fill = NSMenuItem(title: "Fill the Desktop", action: #selector(menuZoom), keyEquivalent: "")
        fill.target = self
        windowMenu.addItem(fill)
        windowItem.submenu = windowMenu
        mainMenu.addItem(windowItem)
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }

    // MARK: Status item

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "moon.stars.fill", accessibilityDescription: "DeskDock")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "DeskDock"
        }
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let toggle = NSMenuItem(title: standby.isPresenting ? "Leave DeskDock" : "Enter DeskDock",
                                action: #selector(menuToggle),
                                keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)

        let shortcut = NSMenuItem(title: "Shortcut: \(settings.shortcutDescription)", action: nil, keyEquivalent: "")
        shortcut.isEnabled = false
        menu.addItem(shortcut)

        menu.addItem(.separator())

        let open = NSMenuItem(title: "Open DeskDock", action: #selector(menuOpenWindow), keyEquivalent: ",")
        open.target = self
        menu.addItem(open)

        let automatic = NSMenuItem(title: "Automatic DeskDock", action: #selector(menuAutoStandby), keyEquivalent: "")
        automatic.target = self
        automatic.state = settings.autoStandby ? .on : .off
        menu.addItem(automatic)

        let media = NSMenuItem(title: "Wait for Media", action: #selector(menuPauseForMedia), keyEquivalent: "")
        media.target = self
        media.state = settings.pauseForMedia ? .on : .off
        menu.addItem(media)

        if settings.pauseForMedia {
            let playback = MediaActivity.current()
            if playback.isPlaying {
                let playing = NSMenuItem(title: "Playing: \(playback.sources.joined(separator: ", "))",
                                         action: nil,
                                         keyEquivalent: "")
                playing.isEnabled = false
                menu.addItem(playing)
            }
        }

        let login = NSMenuItem(title: "Launch at Login", action: #selector(menuLaunchAtLogin), keyEquivalent: "")
        login.target = self
        login.state = LaunchAtLogin.isEnabled ? .on : .off
        login.isEnabled = LaunchAtLogin.available
        menu.addItem(login)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit DeskDock", action: #selector(menuQuit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
    }

    // MARK: Shortcut

    private func registerShortcut() {
        hotKey.register(keyCode: settings.hotKeyCode, modifiers: settings.hotKeyModifiers)
    }

    private func observeShortcut() {
        Publishers.CombineLatest(settings.$hotKeyCode, settings.$hotKeyModifiers)
            .dropFirst()
            .sink { [weak self] _, _ in
                Task { @MainActor in self?.registerShortcut() }
            }
            .store(in: &cancellables)
    }
}
