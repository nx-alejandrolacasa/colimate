import AppKit
import Observation

@MainActor
@Observable
final class Colima {
    static let shared = Colima()

    enum Phase: Equatable {
        case checking, running, stopped, broken
        case working(String)
    }

    private(set) var phase = Phase.checking
    private(set) var progress = ""
    private(set) var profile: Profile?
    private(set) var containers: [Container] = []

    var isWorking: Bool {
        if case .working = phase { true } else { false }
    }

    var configURL: URL {
        URL.homeDirectory.appending(path: ".colima/default/colima.yaml")
    }

    private init() {
        Task { await pollForever() }
    }

    func start() { run("start", progress: "Starting…", failure: "Colima couldn't start") }
    func stop() { Task { await stopVM() } }
    func restart() { run("restart", progress: "Restarting…", failure: "Colima couldn't restart") }

    func stopAndQuit() {
        Task {
            if phase != .stopped {
                await stopVM()
            }
            NSApplication.shared.terminate(nil)
        }
    }

    func stop(_ container: Container) { docker("stop", [container]) }
    func restart(_ container: Container) { docker("restart", [container]) }
    func stopAllContainers() { docker("stop", containers) }

    private func pollForever() async {
        while true {
            await refresh()
            try? await Task.sleep(for: .seconds(5))
        }
    }

    private func refresh() async {
        let listing = await Shell.run("colima", "list", "--json")
        let profile = [Profile](jsonLines: listing.output).first { $0.name == "default" }
        let phase = Self.phase(of: profile)
        var containers: [Container] = []
        if phase == .running {
            containers = [Container](jsonLines: await Shell.run("docker", "ps", "--format", "{{json .}}").output)
        }
        guard !isWorking else { return }
        self.profile = profile
        self.phase = phase
        self.containers = containers
    }

    private static func phase(of profile: Profile?) -> Phase {
        switch profile?.status {
        case "Running": .running
        case "Stopped", nil: .stopped
        default: .broken
        }
    }

    private func stopVM() async {
        await perform("stop", progress: "Stopping…", failure: "Colima couldn't stop")
    }

    private func run(_ command: String, progress title: String, failure: String) {
        Task { await perform(command, progress: title, failure: failure) }
    }

    private func perform(_ command: String, progress title: String, failure: String) async {
        phase = .working(title)
        progress = ""
        let result = await Shell.run("colima", command) { line in
            guard let step = ColimaLog.step(line) else { return }
            Task { @MainActor in self.progress = step }
        }
        phase = .checking
        await refresh()
        if !result.succeeded {
            showFailure(failure, details: result.lines.suffix(8).map(ColimaLog.message).joined(separator: "\n"))
        }
    }

    private func docker(_ verb: String, _ containers: [Container]) {
        Task {
            let result = await Shell.run("docker", [verb] + containers.map(\.id))
            await refresh()
            if !result.succeeded {
                showFailure("Couldn't \(verb) \(containers.map(\.name).formatted(.list(type: .and)))", details: result.output)
            }
        }
    }
}

extension Colima.Phase {
    var title: String {
        switch self {
        case .checking: "Checking Colima…"
        case .running: "Colima is running"
        case .stopped: "Colima is stopped"
        case .broken: "Colima is in a broken state"
        case .working(let title): title
        }
    }

    var color: NSColor {
        switch self {
        case .running: .systemGreen
        case .checking, .working: .systemYellow
        case .stopped, .broken: .systemRed
        }
    }
}

enum ColimaLog {
    static func message(_ line: String) -> String {
        guard let match = line.firstMatch(of: /msg="((?:[^"\\]|\\.)*)"/) else { return line }
        return String(match.1).replacing(#"\""#, with: #"""#)
    }

    static func step(_ line: String) -> String? {
        var step = message(line)
        guard !step.hasPrefix("[hostagent]") else { return nil }
        if step.hasSuffix(" ..."), let context = line.firstMatch(of: /context=(\w+)/)?.1 {
            step = "\(step.dropLast(4)) \(context)…"
        }
        return step.prefix(1).uppercased() + step.dropFirst()
    }
}
