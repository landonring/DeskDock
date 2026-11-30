import Foundation
import CoreGraphics
import IOKit
import IOKit.ps
import ServiceManagement

// MARK: - Activity

enum Activity {
    /// Seconds since the last keyboard, mouse, trackpad or tablet input in this login session.
    static func secondsSinceLastInput() -> TimeInterval {
        let anyInput = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    static var displayIsAsleep: Bool {
        CGDisplayIsAsleep(CGMainDisplayID()) != 0
    }
}

// MARK: - Power

struct AccessoryBattery: Identifiable, Equatable {
    var id: String { name }
    var name: String
    var percent: Int
    var symbol: String
}

struct PowerState {
    var hasBattery = false
    var percentage = 100
    var isCharging = false
    var pluggedIn = false
    var minutesRemaining: Int?
    var healthPercent: Int?
    var cycleCount: Int?
    var accessories: [AccessoryBattery] = []
}

enum PowerReader {
    static func read() -> PowerState {
        var state = PowerState()

        if let infoRef = IOPSCopyPowerSourcesInfo(),
           let listRef = IOPSCopyPowerSourcesList(infoRef.takeRetainedValue()) {
            let blob = infoRef.takeRetainedValue()
            let sources = listRef.takeRetainedValue() as [CFTypeRef]

            for source in sources {
                guard let descriptionRef = IOPSGetPowerSourceDescription(blob, source) else { continue }
                let description = descriptionRef.takeUnretainedValue() as NSDictionary
                guard let values = description as? [String: Any] else { continue }
                if let present = values[kIOPSIsPresentKey] as? Bool, !present { continue }

                guard let current = values[kIOPSCurrentCapacityKey] as? Int,
                      let maximum = values[kIOPSMaxCapacityKey] as? Int, maximum > 0 else { continue }

                state.hasBattery = true
                state.percentage = min(100, max(0, Int((Double(current) / Double(maximum) * 100).rounded())))
                state.isCharging = values[kIOPSIsChargingKey] as? Bool ?? false
                state.pluggedIn = (values[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
                if let minutes = values[kIOPSTimeToEmptyKey] as? Int, minutes > 0 {
                    state.minutesRemaining = minutes
                }
                break
            }
        }

        if !state.hasBattery {
            state.pluggedIn = true
            state.percentage = 100
        }

        if state.hasBattery, let health = batteryHealth() {
            state.healthPercent = health.percent
            state.cycleCount = health.cycles
        }
        state.accessories = accessoryBatteries()
        return state
    }

    // MARK: Internal battery health

    /// Reads the pack's maximum capacity against its design capacity.
    private static func batteryHealth() -> (percent: Int, cycles: Int?)? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        let raw = (property(service, "AppleRawMaxCapacity") as? NSNumber)?.doubleValue
        let maximum = (property(service, "MaxCapacity") as? NSNumber)?.doubleValue
        let design = (property(service, "DesignCapacity") as? NSNumber)?.doubleValue
        let cycles = (property(service, "CycleCount") as? NSNumber)?.intValue

        guard let design, design > 0, let capacity = raw ?? maximum, capacity > 0 else { return nil }
        // Some machines report a percentage here instead of milliamp hours.
        guard capacity <= design * 1.2 else { return nil }
        let percent = Int((capacity / design * 100).rounded())
        return (min(100, max(0, percent)), cycles)
    }

    // MARK: Accessories

    /// Magic Mouse, Magic Keyboard, Magic Trackpad and similar Bluetooth accessories
    /// expose their charge through `AppleDeviceManagementHIDEventService`.
    private static func accessoryBatteries() -> [AccessoryBattery] {
        var found: [AccessoryBattery] = []
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault,
                                           IOServiceMatching("AppleDeviceManagementHIDEventService"),
                                           &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }

            if let builtIn = property(service, "Built-In") as? Bool, builtIn { continue }
            guard let percent = (property(service, "BatteryPercent") as? NSNumber)?.intValue else { continue }

            let product = ((property(service, "Product") as? String) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let usage = (property(service, "PrimaryUsage") as? NSNumber)?.intValue ?? 0
            let name = product.isEmpty ? genericName(for: usage) : displayName(product)
            guard !name.isEmpty else { continue }
            guard !found.contains(where: { $0.name == name }) else { continue }

            found.append(AccessoryBattery(name: name,
                                          percent: min(100, max(0, percent)),
                                          symbol: symbol(for: name, usage: usage)))
        }

        return found.sorted { rank($0) < rank($1) }
    }

    private static func property(_ entry: io_registry_entry_t, _ key: String) -> Any? {
        guard let value = IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0) else {
            return nil
        }
        return value.takeRetainedValue()
    }

    /// "Jonathan's Magic Keyboard" becomes "Magic Keyboard" so the row fits the card.
    private static func displayName(_ product: String) -> String {
        if let range = product.range(of: "'s ") { return String(product[range.upperBound...]) }
        if let range = product.range(of: "’s ") { return String(product[range.upperBound...]) }
        return product
    }

    private static func genericName(for usage: Int) -> String {
        switch usage {
        case 11: return "Keyboard"
        case 2: return "Mouse"
        case 3, 4: return "Trackpad"
        default: return "Accessory"
        }
    }

    private static func symbol(for name: String, usage: Int) -> String {
        let lower = name.lowercased()
        if lower.contains("trackpad") { return "rectangle.and.hand.point.up.left" }
        if lower.contains("mouse") || usage == 2 { return "computermouse" }
        if lower.contains("keyboard") || usage == 11 { return "keyboard" }
        return "dot.radiowaves.left.and.right"
    }

    private static func rank(_ accessory: AccessoryBattery) -> Int {
        switch accessory.symbol {
        case "keyboard": return 0
        case "computermouse": return 1
        case "rectangle.and.hand.point.up.left": return 2
        default: return 3
        }
    }
}

// MARK: - Storage

struct StorageState {
    var totalBytes: Int64 = 0
    var freeBytes: Int64 = 0

    var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return 1 - Double(freeBytes) / Double(totalBytes)
    }
}

enum StorageReader {
    static func read() -> StorageState {
        var state = StorageState()
        let url = URL(fileURLWithPath: NSHomeDirectory())
        if let values = try? url.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]) {
            state.totalBytes = Int64(values.volumeTotalCapacity ?? 0)
            if let available = values.volumeAvailableCapacityForImportantUsage {
                state.freeBytes = Int64(available)
            } else if let available = values.volumeAvailableCapacity {
                state.freeBytes = Int64(available)
            }
        }
        return state
    }
}

// MARK: - Machine

enum Machine {
    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    static var model: String {
        sysctlString("hw.model") ?? "Mac"
    }

    static var chip: String {
        let raw = sysctlString("machdep.cpu.brand_string") ?? sysctlString("hw.chip") ?? "Apple Silicon"
        var name = raw
        for token in ["(R)", "(TM)", "(tm)", "CPU", "Processor", "@"] {
            name = name.replacingOccurrences(of: token, with: "")
        }
        name = name.trimmingCharacters(in: .whitespaces)
        name = name.replacingOccurrences(of: "  ", with: " ")
        return name.isEmpty ? "Apple Silicon" : name
    }

    static var cores: Int {
        ProcessInfo.processInfo.processorCount
    }

    static var memoryGB: Int {
        Int((Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0).rounded())
    }

    static var macOSVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(version.majorVersion).\(version.minorVersion)"
    }
}

// MARK: - Launch at login

enum LaunchAtLogin {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static var available: Bool {
        Bundle.main.bundleIdentifier != nil
    }

    @discardableResult
    static func set(_ enabled: Bool) -> Bool {
        guard available else { return false }
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            NSLog("DeskDock: launch at login change failed: \(error.localizedDescription)")
            return false
        }
    }
}

// MARK: - Formatting

enum Formatters {
    private static var cache: [String: DateFormatter] = [:]

    static func string(_ format: String, from date: Date) -> String {
        let formatter: DateFormatter
        if let cached = cache[format] {
            formatter = cached
        } else {
            let created = DateFormatter()
            created.locale = Locale.current
            created.dateFormat = format
            cache[format] = created
            formatter = created
        }
        return formatter.string(from: date)
    }

    static func clockParts(_ date: Date, use24Hour: Bool) -> (hour: String, minute: String, second: String) {
        let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        let hour24 = components.hour ?? 0
        let hour = use24Hour ? hour24 : (hour24 % 12 == 0 ? 12 : hour24 % 12)
        let hourText = use24Hour ? String(format: "%02d", hour) : String(hour)
        return (hourText,
                String(format: "%02d", components.minute ?? 0),
                String(format: "%02d", components.second ?? 0))
    }

    static func bytes(_ value: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        return formatter.string(fromByteCount: value)
    }
}
