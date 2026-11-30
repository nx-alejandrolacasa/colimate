import AppKit

@MainActor
func showFailure(_ title: String, details: String) {
    NSApp.activate()
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = title
    alert.informativeText = details
    alert.addButton(withTitle: "OK")
    alert.addButton(withTitle: "Copy Details")
    if alert.runModal() == .alertSecondButtonReturn {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString("\(title)\n\(details)", forType: .string)
    }
}
