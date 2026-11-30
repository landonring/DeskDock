import AppKit

let cliArguments = Array(CommandLine.arguments.dropFirst())
let toolModes = ["--render", "--render-settings", "--make-icon", "--self-test", "--weather", "--help", "--version"]

if let first = cliArguments.first, toolModes.contains(first) {
    _ = NSApplication.shared
    NSApp.setActivationPolicy(.accessory)
    MainActor.assumeIsolated {
        DeskDockTool.run(cliArguments)
    }
    exit(EXIT_SUCCESS)
}

MainActor.assumeIsolated {
    StandbyApp.main()
}
