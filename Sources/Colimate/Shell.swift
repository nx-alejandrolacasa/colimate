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
        await run(tool, arguments, onLine: onLine)
    }

    static func run(
        _ tool: String,
        _ arguments: [String],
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
        let output = pipe.fileHandleForReading
        output.neverBlockOnRead()
        output.readabilityHandler = { collector.readAvailable(from: $0) }

        return await withCheckedContinuation { continuation in
            process.terminationHandler = { process in
                // Not waiting for end-of-file: a VM helper that inherits the pipe keeps it open.
                output.readabilityHandler = nil
                collector.readAvailable(from: output)
                continuation.resume(returning: ShellResult(status: process.terminationStatus, lines: collector.finish()))
            }
            do {
                try process.run()
            } catch {
                output.readabilityHandler = nil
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

private extension FileHandle {
    func neverBlockOnRead() {
        _ = fcntl(fileDescriptor, F_SETFL, fcntl(fileDescriptor, F_GETFL) | O_NONBLOCK)
    }

    func availableBytes() -> Data {
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 65536)
        while case let count = Darwin.read(fileDescriptor, &buffer, buffer.count), count > 0 {
            data.append(buffer, count: count)
        }
        return data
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

    func readAvailable(from handle: FileHandle) {
        let completed = lock.withLock {
            pending.append(handle.availableBytes())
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
