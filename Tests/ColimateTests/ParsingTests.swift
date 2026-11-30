import Testing
@testable import Colimate

@Test func summarisesTheColimaProfile() {
    let profiles = [Profile](jsonLines: """
        {"name":"default","status":"Running","arch":"aarch64","cpus":2,"memory":2147483648,"disk":107374182400,"runtime":"docker"}
        """)
    #expect(profiles.first?.summary == "2 CPUs · 2 GB memory · 100 GB disk · aarch64")
}

@Test func listsEachPublishedPortOnce() {
    let containers = [Container](jsonLines: """
        not json
        {"ID":"abc","Names":"web","Image":"nginx","Status":"Up 2 minutes","Ports":"0.0.0.0:8080->80/tcp, [::]:8080->80/tcp, 0.0.0.0:5432->5432/tcp, 9000/tcp"}
        """)
    #expect(containers.map(\.publishedPorts) == [[8080, 5432]])
}

@Test func extractsTheMessageFromColimaLogLines() {
    #expect(ColimaLog.message(#"time="2026-11-30T10:24:00+01:00" level=fatal msg="error: \"vz\" failed" context=vm"#) == #"error: "vz" failed"#)
    #expect(ColimaLog.message("plain output") == "plain output")
}

@Test func turnsColimaLogLinesIntoProgressSteps() {
    #expect(ColimaLog.step(#"time="2026-11-30T10:24:00+01:00" level=info msg="starting ..." context=vm"#) == "Starting vm…")
    #expect(ColimaLog.step(#"time="2026-11-30T10:24:00+01:00" level=info msg="[hostagent] Time sync: guest clock adjusted (was 196ms off)""#) == nil)
    #expect(ColimaLog.step(#"msg="Waiting for the essential requirement 1 of 2: \"ssh\"""#) == #"Waiting for the essential requirement 1 of 2: "ssh""#)
}

@Test func cutsTextThatIsWiderThanTheMenu() {
    let step = #"Waiting for the essential requirement 1 of 2: "ssh""#
    let cut = step.truncated(toMenuTextWidth: 150)
    #expect(cut.hasSuffix("…") && step.hasPrefix(cut.dropLast()) && cut.menuTextWidth <= 150)
    #expect("Starting vm…".truncated(toMenuTextWidth: 150) == "Starting vm…")
}

@Test func readsKubernetesFromTheRuntime() {
    let profiles = [Profile](jsonLines: """
        {"name":"default","status":"Running","arch":"aarch64","cpus":2,"memory":2147483648,"disk":107374182400,"runtime":"docker+k3s"}
        {"name":"plain","status":"Stopped","arch":"aarch64","cpus":2,"memory":2147483648,"disk":107374182400}
        """)
    #expect(profiles.map(\.hasKubernetes) == [true, false])
}
