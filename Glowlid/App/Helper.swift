import AppKit
import ServiceManagement
import UserNotifications
import WidgetKit
import os

// Holds Full Disk Access. Its only inputs are the six notification names below.
final class Helper: NSObject, NSApplicationDelegate {
    private let log = Logger(subsystem: "dev.glowlid", category: "helper")
    private var state: [String: Bool] = [:]  // "logoOn", "touchOn", "smoothOn": touched only on `queue`
    // Commands, reads and publishes all run here, so a stale read never overwrites a newer state.
    private let queue = DispatchQueue(label: "dev.glowlid.helper")
    private var timers: [DispatchSourceTimer] = []
    private let commands: [String: (key: String, on: Bool)] = [
        "dev.glowlid.logo.on": ("logoOn", true),
        "dev.glowlid.logo.off": ("logoOn", false),
        "dev.glowlid.touch.on": ("touchOn", true),
        "dev.glowlid.touch.off": ("touchOn", false),
        "dev.glowlid.smooth.on": ("smoothOn", true),
        "dev.glowlid.smooth.off": ("smoothOn", false),
    ]

    func applicationDidFinishLaunching(_ note: Notification) {
        for name in commands.keys {
            DistributedNotificationCenter.default().addObserver(
                self, selector: #selector(command(_:)), name: Notification.Name(name),
                object: nil, suspensionBehavior: .deliverImmediately)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(announceRequest), name: Notification.Name("dev.glowlid.state.request"),
            object: nil, suspensionBehavior: .deliverImmediately)
        do { try SMAppService.mainApp.register() } catch { log.error("login item: \(error, privacy: .public)") }
        every(5) { [unowned self] in publish("touchOn", readTouch()) }
        every(5) { [unowned self] in publish("smoothOn", readSmooth()) }
        every(60) { [unowned self] in publish("logoOn", logo("status")) }
        log.notice("started")
    }

    private func every(_ seconds: Int, _ work: @escaping () -> Void) {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: .seconds(seconds))
        timer.setEventHandler(handler: work)
        timer.resume()
        timers.append(timer)
    }

    @objc private func command(_ note: Notification) {
        guard let wanted = commands[note.name.rawValue] else { return }
        queue.async { [self] in
            log.notice("command \(note.name.rawValue, privacy: .public)")
            if wanted.key == "touchOn" {
                setTouch(on: wanted.on)
                publish("touchOn", readTouch())
            } else if wanted.key == "smoothOn" {
                setSmooth(on: wanted.on)
                publish("smoothOn", readSmooth())
            } else {
                publish("logoOn", logo(wanted.on ? "on" : "off"))
            }
            announce()
            ControlCenter.shared.reloadAllControls()
        }
    }

    @objc private func announceRequest(_ note: Notification) { queue.async { [self] in announce() } }

    // The sandboxed controls read the state from the notification name: dev.glowlid.state.<logo><touch><smooth>,
    // each 1 (on), 0 (off) or x (unknown). No app group, so the app needs no signing team.
    private func announce() {
        func digit(_ key: String) -> String { state[key].map { $0 ? "1" : "0" } ?? "x" }
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name("dev.glowlid.state.\(digit("logoOn"))\(digit("touchOn"))\(digit("smoothOn"))"),
            object: nil, userInfo: nil, deliverImmediately: true)
    }

    // nil means the read failed: keep the last known value.
    private func publish(_ key: String, _ value: Bool?) {
        guard let value, state[key] != value else { return }
        state[key] = value
        log.notice("\(key, privacy: .public) = \(value)")
        announce()
        ControlCenter.shared.reloadAllControls()
    }

    // On means the screen accepts touch. Read through a child process: after a refused write
    // this process's own preference cache still shows the new value.
    private func readTouch() -> Bool? {
        let r = run("/usr/bin/defaults", ["read", "com.apple.universalaccess", "SidecarTouchInputDisabled"])
        switch (r.status, r.out) {
        case (0, "0"): return true
        case (0, "1"): return false
        case (1, let out) where out.contains("does not exist"): return true  // never written: macOS default
        default:
            log.error("touch read failed: status \(r.status)")
            return nil
        }
    }

    // Global font smoothing: on is the macOS default (key absent), off is AppleFontSmoothing = 0.
    // Running apps pick the change up when they relaunch.
    private func readSmooth() -> Bool? {
        let r = run("/usr/bin/defaults", ["read", "-g", "AppleFontSmoothing"])
        switch (r.status, r.out) {
        case (0, "0"): return false
        case (0, _): return true
        case (1, let out) where out.contains("Could not find key") || out.contains("does not exist"): return true  // key absent: macOS default
        default:
            log.error("smooth read failed: status \(r.status)")
            return nil
        }
    }

    private func setSmooth(on: Bool) {
        let r = on ? run("/usr/bin/defaults", ["delete", "-g", "AppleFontSmoothing"])
                   : run("/usr/bin/defaults", ["write", "-g", "AppleFontSmoothing", "-int", "0"])
        // delete exits 1 when the key is already gone, which is the wanted state
        if r.status != 0, !(on && (r.out.contains("does not exist") || r.out.contains("Could not find"))) { log.error("smooth write failed: status \(r.status)") }
    }

    // Private API: a macOS update can break it.
    private func setTouch(on: Bool) {
        let selector = NSSelectorFromString("setSidecarTouchInputDisabled:")
        guard Bundle(path: "/System/Library/PrivateFrameworks/UniversalAccess.framework")?.load() == true,
              let type = NSClassFromString("UASidecarTouchDisableManager") as? NSObject.Type,
              type.instancesRespond(to: selector)
        else { return fail("This macOS version no longer has the touch setting API.") }
        type.init().setValue(!on, forKey: "sidecarTouchInputDisabled")
        Thread.sleep(forTimeInterval: 0.5)
        if let now = readTouch(), now != on {
            fail("Give Glowlid Full Disk Access in System Settings > Privacy & Security.")
        }
    }

    private func logo(_ verb: String) -> Bool? {
        let r = run("/usr/bin/sudo", ["-n", "/usr/local/sbin/glowlid-logo", verb])
        switch (r.status, r.out) {
        case (0, "on"): return true
        case (0, "off"): return false
        default:
            log.error("logo \(verb, privacy: .public) failed: status \(r.status)")
            return nil
        }
    }

    private func run(_ path: String, _ arguments: [String]) -> (status: Int32, out: String) {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, "") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .newlines))
    }

    private func fail(_ message: String) {
        log.error("\(message, privacy: .public)")
        let content = UNMutableNotificationContent()
        content.title = "Touchscreen toggle failed"
        content.body = message
        // Asked for on the first failure only, so a working install never shows a permission prompt.
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert]) { granted, _ in
            if granted { center.add(UNNotificationRequest(identifier: "touch", content: content, trigger: nil)) }
        }
    }
}
