import Foundation

enum BuildVariant {
    static var isDev: Bool {
        Bundle.main.bundleIdentifier?.hasSuffix(".dev") == true
    }

    static var titleSuffix: String {
        isDev ? " Dev" : ""
    }
}
