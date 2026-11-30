import SwiftUI

@main
struct ColimateApp: App {
    init() {
        NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { opened in
            nonisolated(unsafe) let menu = opened.object as? NSMenu
            MainActor.assumeIsolated {
                guard let menu else { return }
                menu.minimumWidth = max(menu.minimumWidth, MenuWidth.fittingSummary)
            }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent()
        } label: {
            MenuBarIcon()
        }
        .menuBarExtraStyle(.menu)
    }
}

/// The menu sizes itself once per opening, so text that arrives while it is open
/// has to fit the width the resources line already gave it.
@MainActor
enum MenuWidth {
    private static let itemInsets: CGFloat = 44
    private static let textWidthBeforeFirstPoll: CGFloat = 280

    private static var summaryTextWidth: CGFloat {
        Colima.shared.profile?.summary.menuTextWidth ?? textWidthBeforeFirstPoll
    }

    static var fittingSummary: CGFloat { summaryTextWidth + itemInsets }

    static func fitting(_ text: String) -> String {
        text.truncated(toMenuTextWidth: summaryTextWidth)
    }
}

extension String {
    var menuTextWidth: CGFloat {
        ceil((self as NSString).size(withAttributes: [.font: NSFont.menuFont(ofSize: 0)]).width)
    }

    func truncated(toMenuTextWidth limit: CGFloat) -> String {
        guard menuTextWidth > limit else { return self }
        var kept = self[...]
        while !kept.isEmpty, (kept + "…").menuTextWidth > limit { kept = kept.dropLast() }
        return kept + "…"
    }
}

private struct MenuBarIcon: View {
    private var colima: Colima { .shared }

    var body: some View {
        Image(nsImage: .llama(badge: colima.phase.color, devWarning: BuildVariant.isDev))
            .accessibilityLabel(colima.phase.title)
    }
}

extension NSImage {
    private static let llamaGlyph = NSImage(contentsOf: Bundle.main.url(forResource: "MenuBarIcon", withExtension: "svg")!)!

    static func statusDot(_ color: NSColor, diameter: CGFloat = 8) -> NSImage {
        NSImage(size: NSSize(width: diameter, height: diameter), flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect).fill()
            return true
        }
    }

    static func llama(badge color: NSColor, devWarning: Bool) -> NSImage {
        let height: CGFloat = 17
        let size = NSSize(width: height * llamaGlyph.size.width / llamaGlyph.size.height, height: height)
        let dotDiameter: CGFloat = 7
        let gap: CGFloat = 1.5
        return NSImage(size: size, flipped: false) { rect in
            llamaGlyph.draw(in: rect)
            if devWarning {
                let side: CGFloat = 10
                let corner = NSRect(x: rect.maxX - side, y: rect.maxY - side, width: side, height: side)
                NSGraphicsContext.current?.compositingOperation = .clear
                corner.insetBy(dx: -gap, dy: -gap).fill()
                NSGraphicsContext.current?.compositingOperation = .sourceOver
                NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)!.draw(in: corner)
            }
            NSColor.labelColor.set()
            rect.fill(using: .sourceAtop)

            let dot = NSRect(x: rect.maxX - dotDiameter, y: rect.minY, width: dotDiameter, height: dotDiameter)
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(ovalIn: dot.insetBy(dx: -gap, dy: -gap)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            statusDot(color, diameter: dotDiameter).draw(in: dot)
            return true
        }
    }
}
