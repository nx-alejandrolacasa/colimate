import Observation
import ServiceManagement

@MainActor
@Observable
final class LoginItem {
    static let shared = LoginItem()

    private(set) var isEnabled = SMAppService.mainApp.status == .enabled

    private init() {}

    func toggle() {
        do {
            if isEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            showFailure("Couldn't change Launch at Login", details: error.localizedDescription)
        }
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}
