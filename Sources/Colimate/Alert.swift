import AppKit

@MainActor
func showFailure(_ title: String, details: String) {
    NSApp.activate()
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = title
    alert.informativeText = details
    alert.runModal()
}
