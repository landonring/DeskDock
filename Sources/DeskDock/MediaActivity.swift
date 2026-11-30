import Foundation
import AppKit
import CoreAudio
import IOKit.pwr_mgt

// MARK: - Media playback

/// Something on the Mac that looks like playback: a video, a song, a call.
struct MediaPlayback: Equatable {
    var isPlaying = false
    /// The apps responsible, for the menu bar and the self test.
    var sources: [String] = []

    static let idle = MediaPlayback()
}

/// Reads the two signals macOS itself uses to decide that a Mac is being watched
/// rather than left alone: apps that block display sleep while they play, and audio
/// that is currently going to the output device.
enum MediaActivity {
    /// Assertion types media apps take while playing, modern and legacy spellings.
    /// `PreventUserIdleSystemSleep` is left out on purpose — backup, sync and download
    /// tools hold it for hours — and so is `PreventSystemSleep`, which `caffeinate -s`
    /// takes.
    static let playbackAssertions: Set<String> = [
        "PreventUserIdleDisplaySleep",
        "NoDisplaySleepAssertion"
    ]

    static func countsAsPlayback(_ assertionType: String) -> Bool {
        playbackAssertions.contains(assertionType)
    }

    // MARK: Cached reading

    private static var cached = MediaPlayback.idle
    private static var cachedAt = Date.distantPast

    /// The idle loop asks four times a second; a second of lag is invisible and keeps
    /// the power-assertion query off the hot path.
    static func current(maxAge: TimeInterval = 1.0) -> MediaPlayback {
        let now = Date()
        if now.timeIntervalSince(cachedAt) < maxAge { return cached }
        let reading = read()
        cached = reading
        cachedAt = now
        return reading
    }

    static func read() -> MediaPlayback {
        let sources = collapsed(displaySleepBlockers() + audioOutputApps())
        var state = MediaPlayback()
        state.sources = sources
        state.isPlaying = !sources.isEmpty
        return state
    }

    /// A browser's audio helper is the same session as the browser, so keep the one
    /// name a person recognises.
    private static func collapsed(_ names: [String]) -> [String] {
        var kept: [String] = []
        for name in names {
            let lower = name.lowercased()
            let covered = kept.contains { other in
                let candidate = other.lowercased()
                return candidate == lower || lower.hasPrefix(candidate + " ")
            }
            guard !covered else { continue }
            kept.removeAll { other in
                other.lowercased().hasPrefix(lower + " ")
            }
            kept.append(name)
        }
        return kept.sorted()
    }

    // MARK: Apps blocking display sleep

    private static func displaySleepBlockers() -> [String] {
        var raw: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
              let dictionary = raw?.takeRetainedValue() as NSDictionary? else { return [] }

        let ownPID = ProcessInfo.processInfo.processIdentifier
        var found: [String] = []

        for case let key as NSNumber in dictionary.allKeys {
            let pid = key.int32Value
            guard pid != ownPID else { continue }
            guard let entries = dictionary.object(forKey: key) as? [Any] else { continue }
            let blocking = entries.contains { entry in
                guard let record = entry as? [String: Any],
                      let type = record["AssertType"] as? String else { return false }
                return countsAsPlayback(type)
            }
            guard blocking else { continue }

            found.append(processName(pid_t(pid)) ?? "Process \(pid)")
        }

        return found.sorted()
    }

    // MARK: Audio output

    /// The apps currently sending audio to an output device, which is what music
    /// players, video sites and call apps do even when they block no sleep at all.
    /// Per process, not per device: a device that is merely switched on and held open
    /// by some other process would otherwise look like playback forever.
    private static func audioOutputApps() -> [String] {
        guard #available(macOS 14.2, *) else { return [] }
        var names: [String] = []
        for process in audioProcesses() {
            guard integer(process, kAudioProcessPropertyIsRunningOutput) == 1,
                  let pid = integer(process, kAudioProcessPropertyPID), pid > 0,
                  pid != ProcessInfo.processInfo.processIdentifier else { continue }
            let name = bundleID(process).flatMap(appName(forBundleID:))
                ?? processName(pid_t(pid))
                ?? "Audio"
            if !names.contains(name) { names.append(name) }
        }
        return names.sorted()
    }

    private static var systemObject: AudioObjectID {
        AudioObjectID(kAudioObjectSystemObject)
    }

    private static func audioProcesses() -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(systemObject, &address, 0, nil, &size) == noErr,
              size > 0 else { return [] }
        var list = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(systemObject, &address, 0, nil, &size, &list) == noErr,
              size > 0 else { return [] }
        return Array(list.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    // MARK: Names

    /// The process's own name, which covers app helpers and command-line players that
    /// have no running application record.
    private static func processName(_ pid: pid_t) -> String? {
        if let app = NSRunningApplication(processIdentifier: pid), let name = app.localizedName {
            return name
        }
        return processCommandName(pid)
    }

    /// Matches `com.google.Chrome.helper` back to Google Chrome, so a browser's audio
    /// helper is reported as the app the person is actually using.
    private static func appName(forBundleID id: String) -> String? {
        var parts = id.components(separatedBy: ".")
        while parts.count >= 2 {
            let candidate = parts.joined(separator: ".")
            if let app = NSRunningApplication.runningApplications(withBundleIdentifier: candidate).first,
               let name = app.localizedName {
                return name
            }
            parts.removeLast()
        }
        return nil
    }

    private static func bundleID(_ object: AudioObjectID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyBundleID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var value: CFString?
        var size = UInt32(MemoryLayout<CFString?>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(object, &address, 0, nil, &size, $0)
        }
        guard status == noErr, let id = value else { return nil }
        let text = id as String
        return text.isEmpty ? nil : text
    }

    private static func processCommandName(_ pid: pid_t) -> String? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.size
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&mib, 4, &info, &size, nil, 0) == 0, size > 0 else { return nil }
        let name = withUnsafeBytes(of: &info.kp_proc.p_comm) { bytes in
            String(cString: bytes.bindMemory(to: CChar.self).baseAddress!)
        }
        return name.isEmpty ? nil : name
    }

    private static func integer(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }
}
