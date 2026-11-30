import SwiftUI

struct MenuContent: View {
    private var colima: Colima { .shared }
    private var loginItem: LoginItem { .shared }

    var body: some View {
        Group(content: items)
            .labelStyle(.titleAndIcon)
    }

    @ViewBuilder
    private func items() -> some View {
        Label {
            Text(colima.phase.title)
        } icon: {
            Image(nsImage: .statusDot(colima.phase.color))
        }
        if colima.isWorking, !colima.progress.isEmpty {
            Text(MenuWidth.fitting(colima.progress))
        } else if colima.phase == .running, let profile = colima.profile {
            Text(profile.summary)
            if profile.hasKubernetes {
                Text("Kubernetes is on")
            }
        }

        if colima.phase == .running {
            containers
        }

        Divider()
        controls
        Divider()

        Button("Edit Configuration…") { openInTextEditor(colima.configURL) }
        Button {
            loginItem.toggle()
        } label: {
            if loginItem.isEnabled {
                Label("Launch at Login", systemImage: "checkmark")
            } else {
                Text("Launch at Login")
            }
        }

        Divider()

        Button("About Colimate\(BuildVariant.titleSuffix)") { showAbout() }

        Divider()

        Button("Quit Colimate\(BuildVariant.titleSuffix)", systemImage: "power") { colima.stopAndQuit() }
    }

    private func showAbout() {
        NSApp.activate()
        let commit = Bundle.main.object(forInfoDictionaryKey: "ColimateCommit") as? String
        NSApp.orderFrontStandardAboutPanel(options: commit.map { [.version: $0] } ?? [:])
    }

    private func openInTextEditor(_ file: URL) {
        guard let editor = NSWorkspace.shared.urlForApplication(toOpen: .plainText) else {
            NSWorkspace.shared.open(file)
            return
        }
        NSWorkspace.shared.open([file], withApplicationAt: editor, configuration: NSWorkspace.OpenConfiguration())
    }

    @ViewBuilder
    private var controls: some View {
        let isRunning = colima.phase == .running
        Button("Start", systemImage: "play.fill") { colima.start() }
            .disabled(colima.phase != .stopped && colima.phase != .broken)
        Button("Stop", systemImage: "stop.fill") { colima.stop() }
            .disabled(!isRunning)
        Button("Restart", systemImage: "arrow.clockwise") { colima.restart() }
            .disabled(!isRunning)
    }

    private var containers: some View {
        Section("Containers") {
            if colima.containers.isEmpty {
                Text("None running")
            }
            ForEach(colima.containers) { container in
                Menu(container.name) {
                    Text(container.image)
                    Text(container.status)
                    ForEach(container.publishedPorts, id: \.self) { port in
                        Button("Open localhost:\(port)") {
                            NSWorkspace.shared.open(URL(string: "http://localhost:\(port)")!)
                        }
                    }
                    Divider()
                    Button("Restart") { colima.restart(container) }
                    Button("Stop") { colima.stop(container) }
                }
            }
            if !colima.containers.isEmpty {
                Button("Stop All Containers") { colima.stopAllContainers() }
            }
        }
    }
}
