import Foundation

struct ShellResult: Sendable {
    let status: Int32
    let lines: [String]

    var succeeded: Bool { status == 0 }
    var output: String { lines.joined(separator: "\n") }
}

enum Shell {
    private static let toolDirectory = "/opt/homebrew/bin"

    static func run(
        _ tool: String,
        _ arguments: String...,
        onLine: @escaping @Sendable (String) -> Void = { _ in }
    ) async -> ShellResult {
        let process = Process()
        let pipe = Pipe()
        let collector = LineCollector(onLine: onLine)
        process.executableURL = URL(filePath: "\(toolDirectory)/\(tool)")
        process.arguments = arguments
        process.environment = environment
        process.standardOutput = pipe
        process.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { collector.append($0.availableData) }

        return await withCheckedContinuation { continuation in
            process.terminationHandler = { process in
                let status = process.terminationStatus
                // ponytail: waits a fixed 0.3 s for buffered output instead of EOF, because a VM helper that inherits the pipe keeps it open; drain non-blocking if lines go missing.
                DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) {
                    pipe.fileHandleForReading.readabilityHandler = nil
                    continuation.resume(returning: ShellResult(status: status, lines: collector.finish()))
                }
            }
            do {
                try process.run()
            } catch {
                pipe.fileHandleForReading.readabilityHandler = nil
                continuation.resume(returning: ShellResult(status: -1, lines: ["\(tool): \(error.localizedDescription)"]))
            }
        }
    }

    private static var environment: [String: String] {
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "\(toolDirectory):/usr/bin:/bin:/usr/sbin:/sbin"
        return environment
    }
}

private final class LineCollector: @unchecked Sendable {
    private let lock = NSLock()
    private let onLine: @Sendable (String) -> Void
    private var pending = Data()
    private var lines: [String] = []

    init(onLine: @escaping @Sendable (String) -> Void) {
        self.onLine = onLine
    }

    func append(_ data: Data) {
        let completed = lock.withLock {
            pending.append(data)
            var completed: [String] = []
            while let newline = pending.firstIndex(of: UInt8(ascii: "\n")) {
                completed.append(String(decoding: pending[pending.startIndex..<newline], as: UTF8.self))
                pending.removeSubrange(pending.startIndex...newline)
            }
            lines += completed
            return completed
        }
        completed.forEach(onLine)
    }

    func finish() -> [String] {
        lock.withLock {
            if !pending.isEmpty {
                lines.append(String(decoding: pending, as: UTF8.self))
                pending = Data()
            }
            return lines
        }
    }
}
