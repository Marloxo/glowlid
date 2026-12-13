import AppKit

@main enum Main {
    static func main() {
        let app = NSApplication.shared
        let helper = Helper()
        app.delegate = helper
        app.run()
    }
}
