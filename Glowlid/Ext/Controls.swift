import AppIntents
import SwiftUI
import WidgetKit

@main struct GlowlidBundle: WidgetBundle {
    var body: some Widget {
        LogoToggle()
        TouchToggle()
        SmoothToggle()
    }
}

struct LogoToggle: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "dev.glowlid.logo", provider: State(key: .logo)) { on in
            ControlWidgetToggle("Lid Logo", isOn: on, action: SetLogo()) { on in
                Label(on ? "On" : "Off", systemImage: "apple.logo")
            }
        }
        .displayName("Lid Logo")
    }
}

struct TouchToggle: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "dev.glowlid.touch", provider: State(key: .touch)) { on in
            ControlWidgetToggle("Touchscreen", isOn: on, action: SetTouch()) { on in
                Label(on ? "On" : "Off", systemImage: on ? "hand.tap" : "hand.raised.slash")
            }
        }
        .displayName("Touchscreen")
    }
}

struct SmoothToggle: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "dev.glowlid.smooth", provider: State(key: .smooth)) { on in
            ControlWidgetToggle("Font Smoothing", isOn: on, action: SetSmooth()) { on in
                Label(on ? "On" : "Off", systemImage: "textformat")
            }
        }
        .displayName("Font Smoothing")
    }
}

enum Key: Int { case logo = 0, touch = 1, smooth = 2 }

struct State: ControlValueProvider {
    let key: Key
    var previewValue: Bool { true }
    // Unknown (helper not running) shows on, the macOS default for both settings.
    func currentValue() async throws -> Bool {
        await askHelper(key, within: 1.5) ?? true
    }
}

struct SetLogo: SetValueIntent {
    static let title: LocalizedStringResource = "Set Lid Logo"
    @Parameter(title: "On") var value: Bool
    func perform() async throws -> some IntentResult {
        try await send("logo", key: .logo, value)
        return .result()
    }
}

struct SetTouch: SetValueIntent {
    static let title: LocalizedStringResource = "Set Touchscreen"
    @Parameter(title: "On") var value: Bool
    func perform() async throws -> some IntentResult {
        try await send("touch", key: .touch, value)
        return .result()
    }
}

struct SetSmooth: SetValueIntent {
    static let title: LocalizedStringResource = "Set Font Smoothing"
    @Parameter(title: "On") var value: Bool
    func perform() async throws -> some IntentResult {
        try await send("smooth", key: .smooth, value)
        return .result()
    }
}

struct HelperDidNotAnswer: Error {}

private let center = DistributedNotificationCenter.default()

// The helper answers every request and command with dev.glowlid.state.<logo><touch><smooth>, each 1, 0 or x.
// Waits for the first answer in which `key` is known and `accept` agrees.
private func waitForState(_ key: Key, within seconds: Double, accept: @escaping (Bool) -> Bool,
                          after post: () -> Void) async -> Bool? {
    await withCheckedContinuation { continuation in
        let lock = NSLock()
        var done = false
        var observers: [NSObjectProtocol] = []
        func finish(_ value: Bool?) {
            lock.lock(); defer { lock.unlock() }
            guard !done else { return }
            done = true
            observers.forEach { center.removeObserver($0) }
            continuation.resume(returning: value)
        }
        for l in ["0", "1", "x"] {
            for t in ["0", "1", "x"] {
                for f in ["0", "1", "x"] {
                    let digits = [l, t, f]
                    observers.append(center.addObserver(forName: Notification.Name("dev.glowlid.state.\(l)\(t)\(f)"), object: nil, queue: nil) { _ in
                        let d = digits[key.rawValue]
                        if d != "x", accept(d == "1") { finish(d == "1") }
                    })
                }
            }
        }
        post()
        DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { finish(nil) }
    }
}

private func askHelper(_ key: Key, within seconds: Double) async -> Bool? {
    await waitForState(key, within: seconds, accept: { _ in true }) {
        center.postNotificationName(Notification.Name("dev.glowlid.state.request"), object: nil, userInfo: nil, deliverImmediately: true)
    }
}

// Succeeds only when the helper reports the wanted value after this command. A dead helper or a refused write times out.
private func send(_ what: String, key: Key, _ wanted: Bool) async throws {
    let got = await waitForState(key, within: 3, accept: { $0 == wanted }) {
        center.postNotificationName(Notification.Name("dev.glowlid.\(what).\(wanted ? "on" : "off")"), object: nil, userInfo: nil, deliverImmediately: true)
    }
    if got == nil { throw HelperDidNotAnswer() }
}
