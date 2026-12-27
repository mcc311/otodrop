import ServiceManagement

/// Open at login
@MainActor
final class LoginItem: ObservableObject {
    @Published var enabled = false
    @Published var note: String?

    init() { refresh() }

    func refresh() {
        let status = SMAppService.mainApp.status
        enabled = status == .enabled || status == .requiresApproval
        note = status == .requiresApproval ? L("Allow OtoDrop in System Settings → General → Login Items.") : nil
    }

    func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            refresh()
        } catch {
            refresh()
            note = L("Couldn’t change this setting: %@", error.localizedDescription)
        }
    }
}
