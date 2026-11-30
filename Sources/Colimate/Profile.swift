import Foundation

struct Profile: Decodable, Sendable, Equatable {
    let name: String
    let status: String
    let arch: String
    let cpus: Int
    let memory: Int64
    let disk: Int64
    let runtime: String?

    var hasKubernetes: Bool { runtime?.contains("k3s") == true }

    var summary: String {
        let size = { ByteCountFormatter.string(fromByteCount: $0, countStyle: .memory) }
        return "\(cpus) CPUs · \(size(memory)) memory · \(size(disk)) disk · \(arch)"
    }
}

struct Container: Decodable, Sendable, Identifiable, Equatable {
    let id: String
    let name: String
    let image: String
    let status: String
    let ports: String

    private enum CodingKeys: String, CodingKey {
        case id = "ID", name = "Names", image = "Image", status = "Status", ports = "Ports"
    }

    var publishedPorts: [Int] {
        ports.matches(of: /:(\d+)->/)
            .compactMap { Int($0.1) }
            .reduce(into: []) { unique, port in
                if !unique.contains(port) { unique.append(port) }
            }
    }
}

extension Array where Element: Decodable {
    init(jsonLines output: String) {
        self = output.split(separator: "\n").compactMap {
            try? JSONDecoder().decode(Element.self, from: Data($0.utf8))
        }
    }
}
