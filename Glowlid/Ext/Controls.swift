import AppIntents
import SwiftUI
import WidgetKit



@main struct TogglesBundle: WidgetBundle {
    var body: some Widget {
        LogoToggle()
        TouchToggle()
    }
}

struct LogoToggle: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "dev.glowlid.logo", provider: State(key: "logoOn")) { on in
            ControlWidgetToggle("Lid Logo", isOn: on, action: SetLogo()) { on in
                Label(on ? "On" : "Off", systemImage: "apple.logo")
            }
        }
        .displayName("Lid Logo")
    }
}

struct TouchToggle: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "dev.glowlid.touch", provider: State(key: "touchOn")) { on in
            ControlWidgetToggle("Touchscreen", isOn: on, action: SetTouch()) { on in
                Label(on ? "On" : "Off", systemImage: on ? "hand.tap" : "hand.raised.slash")
            }
        }
        .displayName("Touchscreen")
    }
}

struct State: ControlValueProvider {
    let key: String
    var previewValue: Bool { true }
    // A missing key means on, the macOS default.
    func currentValue() async throws -> Bool {
        UserDefaults(suiteName: group)?.object(forKey: key) as? Bool ?? true
    }
}

struct SetLogo: SetValueIntent {
    static let title: LocalizedStringResource = "Set Lid Logo"
    @Parameter(title: "On") var value: Bool
    func perform() async throws -> some IntentResult {
        try await send("logo", key: "logoOn", value)
        return .result()
    }
}

struct SetTouch: SetValueIntent {
    static let title: LocalizedStringResource = "Set Touchscreen"
    @Parameter(title: "On") var value: Bool
    func perform() async throws -> some IntentResult {
        try await send("touch", key: "touchOn", value)
        return .result()
    }
}

struct HelperDidNotAnswer: Error {}

// Succeeds only when the helper handled a command after this post and the state matches.
private func send(_ what: String, key: String, _ wanted: Bool) async throws {
    let store = UserDefaults(suiteName: group)!
    let before = store.integer(forKey: "gen")
    DistributedNotificationCenter.default().postNotificationName(
        Notification.Name("\(group).\(what).\(wanted ? "on" : "off")"),
        object: nil, userInfo: nil, deliverImmediately: true)
    for _ in 0..<30 {
        try await Task.sleep(for: .milliseconds(100))
        if store.integer(forKey: "gen") > before, store.object(forKey: key) as? Bool == wanted { return }
    }
    throw HelperDidNotAnswer()
}
