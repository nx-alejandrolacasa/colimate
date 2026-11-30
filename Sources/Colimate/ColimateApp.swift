import SwiftUI

@main
struct ColimateApp: App {
    var body: some Scene {
        MenuBarExtra {
            MenuContent()
        } label: {
            MenuBarIcon()
        }
        .menuBarExtraStyle(.menu)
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
